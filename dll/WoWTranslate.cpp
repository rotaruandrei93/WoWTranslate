// WoWTranslate.dll - lets the WoWTranslate addon (WoW 1.12.1, build 5875) ask a
// LibreTranslate server for translations.
//
// The game has no way to open a connection from Lua. This DLL adds commands to
// the game's own Lua function UnitXP; every other use of UnitXP is passed on:
//
//   UnitXP("WoWTranslate", "ping")                               "pong"
//   UnitXP("WoWTranslate", "version")
//   UnitXP("WoWTranslate", "configure_custom", url, ...)         "ok" | "error|why"
//   UnitXP("WoWTranslate", "translate_async", id, text, from, to) "ok" | "error|why"
//   UnitXP("WoWTranslate", "poll")     {"id":..,"translation":..,"error":..} | ""
//   UnitXP("WoWTranslate", "provider_status")                    JSON
//   UnitXP("WoWTranslate", "last_error")                         text | ""
//
// The server address comes from the addon. There is no other server, no API key,
// no settings file and no log file in here. Requests run on a thread of their own,
// so the game never waits.
//
// Based on the DLL of github.com/sanjaygbhat/wow-translate (MIT, see LICENSE).

#include <windows.h>
#include <winhttp.h>
#include <deque>
#include <string>

#include "minhook/MinHook.h"

using std::string;
using std::wstring;

// ---------------------------------------------------------------------------
// The game's Lua functions (addresses of WoW 1.12.1)
// ---------------------------------------------------------------------------
typedef int(__fastcall* LuaFunction)(void* L);
static const auto lua_gettop = reinterpret_cast<int(__fastcall*)(void*)>(0x006F3070);
static const auto lua_tostring = reinterpret_cast<const char*(__fastcall*)(void*, int)>(0x006F3690);
static const auto lua_pushstring = reinterpret_cast<void(__fastcall*)(void*, const char*)>(0x006F3890);
static void* const UNITXP = reinterpret_cast<void*>(0x00517350);
static LuaFunction originalUnitXP = nullptr;

static string Arg(void* L, int index) {
    if (lua_gettop(L) < index) return "";
    const char* value = lua_tostring(L, index);
    return value ? value : "";
}

static int Answer(void* L, const string& text) {
    lua_pushstring(L, text.c_str());
    return 1;
}

// ---------------------------------------------------------------------------
// Shared between the game's thread and the worker
// ---------------------------------------------------------------------------
struct Lock {
    CRITICAL_SECTION& section;
    explicit Lock(CRITICAL_SECTION& s) : section(s) { EnterCriticalSection(&section); }
    ~Lock() { LeaveCriticalSection(&section); }
};

struct Server {
    wstring host, path;
    INTERNET_PORT port = 0;
    bool secure = false;
};
struct Request { string id, text, from, to; };
struct Result { string id, translation, error; };

static const size_t MAX_QUEUE = 100;
static const size_t MAX_RESPONSE = 256 * 1024;

static CRITICAL_SECTION guard;
static HANDLE wake = nullptr;          // set when there is a request
static HANDLE worker = nullptr;
static Server server;
static string serverUrl;               // empty: not configured
static std::deque<Request> requests;
static std::deque<Result> results;
static string lastError;
static DWORD lastStatus = 0;           // HTTP status of the last request, 0 = no answer

// ---------------------------------------------------------------------------
// JSON: just what LibreTranslate and the addon need
// ---------------------------------------------------------------------------
static string Quote(const string& text) {
    static const char HEX[] = "0123456789abcdef";
    string out = "\"";
    for (unsigned char c : text) {
        if (c == '"' || c == '\\') { out += '\\'; out += char(c); }
        else if (c < 0x20) { out += "\\u00"; out += HEX[c >> 4]; out += HEX[c & 15]; }
        else out += char(c);
    }
    return out + "\"";
}

static void AppendUtf8(string& out, unsigned code) {
    if (code < 0x80) out += char(code);
    else if (code < 0x800) { out += char(0xC0 | code >> 6); out += char(0x80 | (code & 63)); }
    else if (code < 0x10000) {
        out += char(0xE0 | code >> 12); out += char(0x80 | (code >> 6 & 63)); out += char(0x80 | (code & 63));
    } else {
        out += char(0xF0 | code >> 18); out += char(0x80 | (code >> 12 & 63));
        out += char(0x80 | (code >> 6 & 63)); out += char(0x80 | (code & 63));
    }
}

static bool Hex4(const string& s, size_t at, unsigned& code) {
    if (at + 4 > s.size()) return false;
    code = 0;
    for (size_t i = at; i < at + 4; ++i) {
        char c = s[i];
        unsigned digit;
        if (c >= '0' && c <= '9') digit = c - '0';
        else if (c >= 'a' && c <= 'f') digit = c - 'a' + 10;
        else if (c >= 'A' && c <= 'F') digit = c - 'A' + 10;
        else return false;
        code = code * 16 + digit;
    }
    return true;
}

// Reads the string whose opening quote is at `at`; leaves `at` behind its end.
static bool ReadString(const string& s, size_t& at, string& out) {
    out.clear();
    for (++at; at < s.size(); ++at) {
        char c = s[at];
        if (c == '"') { ++at; return true; }
        if (c != '\\') { out += c; continue; }
        if (++at >= s.size()) return false;
        switch (s[at]) {
            case 'n': out += '\n'; break;
            case 'r': out += '\r'; break;
            case 't': out += '\t'; break;
            case 'b': case 'f': out += ' '; break;
            case 'u': {
                unsigned code, low;
                if (!Hex4(s, at + 1, code)) return false;
                at += 4;
                if (code >= 0xD800 && code < 0xDC00 && s.compare(at + 1, 2, "\\u") == 0
                    && Hex4(s, at + 3, low) && low >= 0xDC00 && low < 0xE000) {
                    code = 0x10000 + ((code - 0xD800) << 10) + (low - 0xDC00);
                    at += 6;
                }
                if (code >= 0xD800 && code < 0xE000) code = 0xFFFD;   // half a pair
                if (code != 0) AppendUtf8(out, code);
                break;
            }
            default: out += s[at];
        }
    }
    return false;
}

static size_t SkipSpace(const string& s, size_t at) {
    while (at < s.size() && (s[at] == ' ' || s[at] == '\t' || s[at] == '\r' || s[at] == '\n')) ++at;
    return at;
}

// The string value of a key of the outermost object. Text inside other strings
// or inside nested objects is not mistaken for the key.
static bool FindValue(const string& s, const char* key, string& value) {
    size_t at = SkipSpace(s, 0);
    if (at >= s.size() || s[at] != '{') return false;
    int depth = 0;
    while (at < s.size()) {
        char c = s[at];
        if (c == '{' || c == '[') { ++depth; ++at; }
        else if (c == '}' || c == ']') { --depth; ++at; }
        else if (c == '"') {
            string name;
            if (!ReadString(s, at, name)) return false;
            size_t colon = SkipSpace(s, at);
            if (depth == 1 && colon < s.size() && s[colon] == ':') {
                at = SkipSpace(s, colon + 1);
                if (name == key) return at < s.size() && s[at] == '"' && ReadString(s, at, value);
            }
        }
        else ++at;
    }
    return false;
}

// ---------------------------------------------------------------------------
// HTTP
// ---------------------------------------------------------------------------
static bool ParseUrl(const string& url, Server& out) {
    size_t start;
    if (url.compare(0, 7, "http://") == 0) { out.secure = false; start = 7; }
    else if (url.compare(0, 8, "https://") == 0) { out.secure = true; start = 8; }
    else return false;
    for (unsigned char c : url) if (c <= 0x20 || c >= 0x7F) return false;

    size_t slash = url.find('/', start);
    string host = url.substr(start, slash == string::npos ? string::npos : slash - start);
    string path = slash == string::npos ? "/" : url.substr(slash);
    unsigned port = out.secure ? 443 : 80;
    size_t colon = host.find(':');
    if (colon != string::npos) {
        string digits = host.substr(colon + 1);
        host.erase(colon);
        if (digits.empty() || digits.size() > 5) return false;
        port = 0;
        for (char c : digits) {
            if (c < '0' || c > '9') return false;
            port = port * 10 + unsigned(c - '0');
        }
        if (port == 0 || port > 65535) return false;
    }
    if (host.empty() || host.find('@') != string::npos) return false;
    out.host.assign(host.begin(), host.end());
    out.path.assign(path.begin(), path.end());
    out.port = INTERNET_PORT(port);
    return true;
}

struct Handle {
    HINTERNET h;
    explicit Handle(HINTERNET handle) : h(handle) {}
    ~Handle() { if (h) WinHttpCloseHandle(h); }
    Handle(const Handle&) = delete;
    Handle& operator=(const Handle&) = delete;
};

// Sends one request. Returns false with `error` set if there was no full answer.
static bool Post(HINTERNET session, const Server& to, const string& body,
                 DWORD& status, string& response, string& error) {
    static const wchar_t HEADERS[] = L"Content-Type: application/json\r\nAccept: application/json\r\n";
    status = 0;
    Handle connection(WinHttpConnect(session, to.host.c_str(), to.port, 0));
    Handle request(connection.h ? WinHttpOpenRequest(connection.h, L"POST", to.path.c_str(), nullptr,
        WINHTTP_NO_REFERER, WINHTTP_DEFAULT_ACCEPT_TYPES, to.secure ? WINHTTP_FLAG_SECURE : 0) : nullptr);
    bool ok = request.h != nullptr;
    if (ok) {
        // chat text goes to the configured server and nowhere else
        DWORD never = WINHTTP_OPTION_REDIRECT_POLICY_NEVER;
        WinHttpSetOption(request.h, WINHTTP_OPTION_REDIRECT_POLICY, &never, sizeof(never));
        ok = WinHttpSendRequest(request.h, HEADERS, DWORD(-1), const_cast<char*>(body.data()),
                                DWORD(body.size()), DWORD(body.size()), 0)
            && WinHttpReceiveResponse(request.h, nullptr);
    }
    if (ok) {
        DWORD size = sizeof(status);
        WinHttpQueryHeaders(request.h, WINHTTP_QUERY_STATUS_CODE | WINHTTP_QUERY_FLAG_NUMBER,
                            WINHTTP_HEADER_NAME_BY_INDEX, &status, &size, WINHTTP_NO_HEADER_INDEX);
        char buffer[4096];
        DWORD got = 0;
        while ((ok = WinHttpReadData(request.h, buffer, sizeof(buffer), &got)) && got > 0) {
            response.append(buffer, got);
            if (response.size() > MAX_RESPONSE) { error = "answer too long"; return false; }
        }
    }
    if (!ok) {
        DWORD code = GetLastError();
        status = 0;
        if (code == ERROR_WINHTTP_TIMEOUT) error = "server did not answer in time";
        else if (code == ERROR_WINHTTP_NAME_NOT_RESOLVED) error = "server name not found";
        else if (code == ERROR_WINHTTP_CANNOT_CONNECT) error = "cannot connect to the server";
        else error = "request failed (" + std::to_string(code) + ")";
    }
    return ok;
}

static Result Translate(HINTERNET session, const Server& to, const Request& r) {
    Result result;
    result.id = r.id;
    DWORD status = 0;
    if (!session) {
        result.error = "Windows HTTP service not available";
    } else {
        string response;
        string body = "{\"q\":" + Quote(r.text) + ",\"source\":" + Quote(r.from)
            + ",\"target\":" + Quote(r.to) + ",\"format\":\"text\"}";
        if (Post(session, to, body, status, response, result.error)) {
            if (status != 200) {
                if (!FindValue(response, "error", result.error) || result.error.empty())
                    result.error = "HTTP " + std::to_string(status);
            } else if (!FindValue(response, "translatedText", result.translation)) {
                result.translation.clear();
                result.error = "the server did not send a translation";
            }
        }
    }
    Lock lock(guard);
    lastStatus = status;
    lastError = result.error;
    return result;
}

static DWORD WINAPI Worker(void*) {
    HINTERNET session = WinHttpOpen(L"WoWTranslate/3.1", WINHTTP_ACCESS_TYPE_DEFAULT_PROXY,
                                    WINHTTP_NO_PROXY_NAME, WINHTTP_NO_PROXY_BYPASS, 0);
    // name, connect, send, receive; the addon gives up after 30 s
    if (session) WinHttpSetTimeouts(session, 5000, 5000, 10000, 20000);
    for (;;) {
        WaitForSingleObject(wake, INFINITE);
        for (;;) {
            try {
                Request request;
                Server to;
                {
                    Lock lock(guard);
                    if (requests.empty()) break;
                    request = requests.front();
                    requests.pop_front();
                    to = server;
                }
                Result result = Translate(session, to, request);
                Lock lock(guard);
                if (results.size() < MAX_QUEUE) results.push_back(result);
            } catch (...) {
                // out of memory: this one request is lost, the addon times it out
            }
        }
    }
}

// ---------------------------------------------------------------------------
// Commands
// ---------------------------------------------------------------------------
static string Configure(const string& url) {
    Server parsed;
    if (!ParseUrl(url, parsed)) return "error|not a valid server address";
    Lock lock(guard);
    server = parsed;
    serverUrl = url;
    lastError.clear();
    return "ok";
}

static string Enqueue(const Request& request) {
    if (request.id.empty() || request.text.empty()) return "error|empty text";
    if (request.from.empty() || request.to.empty()) return "error|language missing";
    Lock lock(guard);
    if (serverUrl.empty()) return "error|no server configured";
    if (requests.size() >= MAX_QUEUE) return "error|too many requests";
    if (!worker) {
        worker = CreateThread(nullptr, 0, Worker, nullptr, 0, nullptr);
        if (!worker) return "error|cannot start the worker";
    }
    requests.push_back(request);
    SetEvent(wake);
    return "ok";
}

static string Poll() {
    Lock lock(guard);
    if (results.empty()) return "";
    Result r = results.front();
    results.pop_front();
    return "{\"id\":" + Quote(r.id) + ",\"translation\":" + Quote(r.translation)
        + ",\"error\":" + Quote(r.error) + "}";
}

static string Status() {
    Lock lock(guard);
    const char* ready = serverUrl.empty() ? "false" : "true";
    return string("{\"provider\":\"custom\",\"configured\":") + ready + ",\"ready\":" + ready
        + ",\"endpoint\":" + Quote(serverUrl) + ",\"lastHttpStatus\":" + std::to_string(lastStatus) + "}";
}

static string Command(void* L) {
    string command = Arg(L, 2);
    if (command == "poll") return Poll();
    if (command == "translate_async") return Enqueue({ Arg(L, 3), Arg(L, 4), Arg(L, 5), Arg(L, 6) });
    if (command == "ping") return "pong";
    if (command == "configure_custom") return Configure(Arg(L, 3));
    if (command == "provider_status") return Status();
    if (command == "last_error") { Lock lock(guard); return lastError; }
    if (command == "version") return "WoWTranslate 3.1 (LibreTranslate only)";
    return "error|unknown command";
}

static int __fastcall HookedUnitXP(void* L) {
    try {
        if (Arg(L, 1) == "WoWTranslate") return Answer(L, Command(L));
    } catch (...) {
        lua_pushstring(L, "error|out of memory");
        return 1;
    }
    return originalUnitXP(L);
}

BOOL WINAPI DllMain(HINSTANCE module, DWORD reason, LPVOID) {
    if (reason != DLL_PROCESS_ATTACH) return TRUE;
    DisableThreadLibraryCalls(module);
    InitializeCriticalSection(&guard);
    wake = CreateEventW(nullptr, FALSE, FALSE, nullptr);
    if (!wake || MH_Initialize() != MH_OK) return FALSE;
    if (MH_CreateHook(UNITXP, reinterpret_cast<void*>(HookedUnitXP),
                      reinterpret_cast<void**>(&originalUnitXP)) != MH_OK
        || MH_EnableHook(UNITXP) != MH_OK) {
        MH_Uninitialize();
        return FALSE;
    }
    // The game now calls into this DLL: it must stay loaded until the game ends.
    HMODULE self;
    GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_PIN | GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS,
                       reinterpret_cast<LPCWSTR>(&HookedUnitXP), &self);
    return TRUE;
}
