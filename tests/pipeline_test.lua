-- Integration test: loads every file of the .toc with a stubbed 1.12 client and a
-- fake translation DLL, then sends chat events through the hooked chat windows.
-- Run from the addon folder with Lua 5.0:  lua tests/pipeline_test.lua
local now = 1000
function GetTime() return now end
function time() return 1700000000 end

-- ---------------------------------------------------------------- client stub
local onUpdate, onEvent = {}, {}
local function newFrame()
    local f = { scripts = {}, shown = true, checked = nil, text = nil }
    function f:SetScript(name, fn)
        self.scripts[name] = fn
        if name == "OnUpdate" then onUpdate[self] = fn end
        if name == "OnEvent" then onEvent[self] = fn end
    end
    function f:GetScript(name) return self.scripts[name] end
    function f:CreateFontString() return newFrame() end
    function f:CreateTexture() return newFrame() end
    function f:Show() self.shown = true end
    function f:Hide() self.shown = false end
    function f:IsVisible() return self.shown end
    function f:IsShown() return self.shown end
    function f:SetText(t) self.text = t end
    function f:GetText() return self.text end
    function f:SetChecked(v) self.checked = v end
    function f:GetHeight() return 768 end
    function f:SetScale(v) self.scale = v end
    function f:GetFrameLevel() return 1 end
    function f:NumLines() return 0 end
    setmetatable(f, { __index = function(_, k)
        if type(k) == "string" and string.find(k, "^%u") and not string.find(k, "^WoWTranslate") then return function() return nil end end
    end })
    return f
end
function CreateFrame(_, name)
    local f = newFrame()
    if name then _G[name] = f end
    return f
end
function getglobal(n) return _G[n] end
function setglobal(n, v) _G[n] = v end
tinsert = table.insert
UISpecialFrames, SlashCmdList, RAID_CLASS_COLORS = {}, {}, {}
UIParent, WorldFrame, GameTooltip, ItemRefTooltip = newFrame(), newFrame(), newFrame(), newFrame()
Minimap, ColorPickerFrame = newFrame(), newFrame()
function UnitName() return "Me" end
function UnitExists() return nil end
function UnitIsPlayer() return nil end
function GetNumRaidMembers() return 0 end
function GetNumPartyMembers() return 0 end
function GetNumFriends() return 0 end
function GetNumGuildMembers() return 0 end
function GetLocale() return "enUS" end
function GetItemInfo(id) if id == 2589 then return "Linen Cloth" end end
function GetChannelList() return 1, "General", 5, "World" end
function GetChannelName(n)
    if n == 1 then return 1, "General" elseif n == 5 then return 5, "World" end
    return 0, nil
end
function IsShiftKeyDown() return nil end
function GetAddOnMetadata() return "test" end
UNKNOWN = "Unknown"

NUM_CHAT_WINDOWS = 2
local shown, shown2 = {}, {}
local FORMAT = {
    CHAT_MSG_GUILD = "[Guild] |Hplayer:%s|h[%s]|h: ",
    CHAT_MSG_WHISPER = "|Hplayer:%s|h[%s]|h whispers: ",
    CHAT_MSG_WHISPER_INFORM = "To |Hplayer:%s|h[%s]|h: ",
    CHAT_MSG_CHANNEL = "[5. World] |Hplayer:%s|h[%s]|h: ",
}
local showsEvent = { [1] = true, [2] = false }     -- does the window show the line?
local function chatWindow(n, sink)
    local f = newFrame()
    f.count = 0
    f.AddMessage = function(self, text) self.count = self.count + 1 table.insert(sink, text) end
    f.GetNumMessages = function(self) return self.count end
    f.scripts.OnEvent = function()
        if not showsEvent[n] then return end
        local head = FORMAT[event]
        head = head and string.format(head, arg2, arg2) or ""
        this:AddMessage(head .. arg1, 1, 1, 1)
        arg1, arg2 = "clobbered", "clobbered"
    end
    return f
end
ChatFrame1, ChatFrame2 = chatWindow(1, shown), chatWindow(2, shown2)
DEFAULT_CHAT_FRAME = ChatFrame1
local sent = {}
function SendChatMessage(msg, chatType, _, channel) table.insert(sent, { msg, chatType, channel }) end
function ChatFrame_OnHyperlinkShow() end
for _, m in ipairs({ "SetHyperlink" }) do      -- the known 1.12 crash
    GameTooltip[m] = function() error("SetHyperlink must not be called by the addon") end
end

-- ------------------------------------------------------------------- fake DLL
local requests, answers, configured = {}, {}, {}
local responder, silent, refuse, httpStatus = nil, false, nil, 200
local dllLoaded = true
local modelAnswer, modelAsked = "T(#wt1?)", 0      -- what plain LibreTranslate says
local function json(s) return '"' .. string.gsub(string.gsub(s, "\\", "\\\\"), '"', '\\"') .. '"' end
function UnitXP(ns, cmd, a, b, c, d, e, f)
    if ns ~= "WoWTranslate" or not dllLoaded then error("no such function") end
    if cmd == "ping" then return "pong" end
    if string.find(cmd, "^configure") then
        table.insert(configured, { cmd, a, b, e, f })
        return refuse and "error|refused" or "ok"
    end
    if cmd == "provider_status" then
        return '{"provider":"custom","configured":true,"ready":true,"lastHttpStatus":' .. httpStatus .. '}'
    end
    if cmd == "last_error" then return "" end
    if cmd == "translate_async" and b == "#wt1?" then
        modelAsked = modelAsked + 1
        table.insert(answers, '{"id":' .. json(a) .. ',"translation":' .. json(modelAnswer) .. ',"error":""}')
        return "ok"
    end
    if cmd == "translate_async" then
        table.insert(requests, { id = a, text = b, from = c, to = d })
        local text, err = nil, nil
        if responder then text, err = responder(b, c, d) else text = "T(" .. b .. ")" end
        if not silent then
            table.insert(answers, '{"id":' .. json(a) .. ',"translation":' .. json(text or "") .. ',"error":' .. json(err or "") .. '}')
        end
        return "ok"
    end
    if cmd == "poll" then return table.remove(answers, 1) or "" end
    error("unknown command " .. tostring(cmd))
end

-- ----------------------------------------------------------- load like the game
for line in io.lines("WoWTranslate.toc") do
    line = string.gsub(line, "%s+$", "")
    if line ~= "" and not string.find(line, "^#") then
        local chunk, err = loadfile(line)
        if not chunk then print("LOAD ERROR " .. err) os.exit(1) end
        chunk()
    end
end

local failures, total = 0, 0
local function check(name, got, want)
    total = total + 1
    if got ~= want then
        failures = failures + 1
        print("FAIL " .. name .. "\n   got:  " .. tostring(got) .. "\n   want: " .. tostring(want))
    end
end
local function has(name, text, part)
    check(name .. " (" .. tostring(text) .. ")", text and string.find(text, part, 1, true) ~= nil, true)
end

local function tick(seconds)
    for i = 1, (seconds or 1) * 2 do
        now = now + 0.5
        arg1 = 0.5
        local list = {}
        for f, fn in pairs(onUpdate) do list[f] = fn end
        for f, fn in pairs(list) do this = f fn() end
    end
end
local function fire(ev, a1)
    local list = {}
    for f, fn in pairs(onEvent) do if f ~= ChatFrame1 and f ~= ChatFrame2 then list[f] = fn end end
    for f, fn in pairs(list) do event, arg1, this = ev, a1, f fn() end
end

-- settings as version 2.3 saved them
WoWTranslateDB = {
    enabled = true, incomingFromLang = "zh", incomingToLang = "en", cacheVersion = 3,
    incomingChannels = { SAY = true, YELL = true, WHISPER = true, PARTY = false, GUILD = true, RAID = false, BATTLEGROUND = false },
    incomingChannelNames = { World = true, Trade = false }, incomingPrefix = "[WT]",
    fixes = { ["zugzug"] = "work work" }, provider = "custom", disableWhileAfk = true,
}
WoWTranslateCache = { ["旧的"] = "old one", ["старое"] = "old one", ["\1wt_name:净化"] = { "Cleaning", 1, 19675 },
    ["\1wt_name:某人"] = { "Somebody", 1, 19675 }, ["\1wt_name:春"] = { "♪ Spring ♪", 1, 19675 }, ["旧|Hitem:1|h[x]|h"] = "broken" }
fire("ADDON_LOADED", "WoWTranslate")
fire("PLAYER_LOGIN")
tick(1)

check("server configured once", table.getn(configured), 1)
check("server is the fixed one", configured[1][1] .. " " .. configured[1][2], "configure_custom http://andrew.home.ro:5000/translate")
check("migration: Korean on", WoWTranslateDB.enabledSourceLangs.ko, true)
check("migration: replace mode as before", WoWTranslateDB.replaceMode, true)
check("migration: world channel kept", WoWTranslate_GetCustomChannel("World").incoming, true)
check("migration: other channels off", WoWTranslate_GetChannelDefaults("Trade"), false)
check("migration: own fixes kept", WoWTranslateDB.fixes.zugzug, "work work")
check("migration: cache kept", (WoWTranslate_CacheGet("старое")), "old one")
check("migration: Chinese lines looked up again", WoWTranslateCache["旧的"], nil)
check("migration: name from the shared dictionary", (WoWTranslate_CacheGet("\1wt_name:净化")), "Purify")
check("migration: other name kept", (WoWTranslate_CacheGet("\1wt_name:某人")), "Somebody")
check("migration: subtitle name dropped", WoWTranslateCache["\1wt_name:春"], nil)
check("migration: old link lines dropped", WoWTranslateCache["旧|Hitem:1|h[x]|h"], nil)

-- ---------------------------------------------------------------- driver
local function event_(ev, sender, text, channelString)
    for i = 1, NUM_CHAT_WINDOWS do
        event, arg1, arg2, arg4, this = ev, text, sender, channelString, getglobal("ChatFrame" .. i)
        this.scripts.OnEvent()
    end
end
local function reset()
    for _, t in ipairs({ shown, shown2, requests, sent }) do
        while table.getn(t) > 0 do table.remove(t) end
    end
end
local function chat(ev, sender, text, auto, keepCache)
    reset()
    WoWTranslate_API.ResetBackoff()
    if not keepCache then WoWTranslate_CacheClear() end
    WoWTranslate_InvalidateBurstMemo()
    WoWTranslateDB.autoDetect = auto and true or false
    event_(ev, sender, text, ev == "CHAT_MSG_CHANNEL" and "5. World" or nil)
    tick(2)
    return shown[1], table.getn(requests)
end
local function CJK(text) return (string.gsub(text, "[\128-\255]+", "X")) end
local WT, BOB = "|cFF00FFFF[WT]|r", "[Guild] |Hplayer:Bob|h[Bob]|h: "
responder = CJK

-- ---------------------------------------------------------------- incoming
local out, n = chat("CHAT_MSG_GUILD", "Bob", "今晚熔火之心开团")
check("zh: one request", n, 1)
has("zh: tokens sent, not English", requests[1].text, "gl.wt/1")
check("zh: sent as zh", requests[1].from .. ">" .. requests[1].to, "zh>en")
check("zh: glossary terms restored", out, WT .. BOB .. "X Molten Core Starting raid")
check("zh: line shown once", table.getn(shown), 1)

out, n = chat("CHAT_MSG_GUILD", "Bob", "熔火之心")
check("zh exact: no request", n, 0)
check("zh exact: translated", out, WT .. BOB .. "Molten Core")
out, n = chat("CHAT_MSG_GUILD", "Bob", "MC，黑翼之巢了吧")
check("zh terms only", n .. out, "0" .. WT .. BOB .. "Molten Core, Blackwing Lair")
out = chat("CHAT_MSG_GUILD", "Bob", "[由WoWTranslate翻译] 熔火之心")
check("tag stripped", out, WT .. BOB .. "Molten Core")
out = chat("CHAT_MSG_GUILD", "熔火之心", "熔火之心")
check("sender name equal to the message", out, WT .. "[Guild] |Hplayer:熔火之心|h[熔火之心]|h: Molten Core")

-- terms of the other fork, own terms first
check("extra term", (chat("CHAT_MSG_GUILD", "Bob", "黑龙锁甲")), WT .. BOB .. "Black Dragon Mail")
check("own term wins", (chat("CHAT_MSG_GUILD", "Bob", "4=1T")), BOB .. "4=1T")
check("own slot term", (chat("CHAT_MSG_GUILD", "Bob", "熔火之心 4=1T")), WT .. BOB .. "Molten Core, LF1M Tank")
check("raid slots", (chat("CHAT_MSG_GUILD", "Bob", "熔火之心 38=2")), WT .. BOB .. "Molten Core 38/40 (need 2)")
check("full width", (chat("CHAT_MSG_GUILD", "Bob", "熔火之心　３８＝２")), WT .. BOB .. "Molten Core 38/40 (need 2)")
check("raid size", (chat("CHAT_MSG_GUILD", "Bob", "熔火之心40人")), WT .. BOB .. "Molten Core 40-man")
check("88 is bye", (chat("CHAT_MSG_GUILD", "Bob", "熔火之心 88")), WT .. BOB .. "Molten Core, Bye")
out = chat("CHAT_MSG_GUILD", "Bob", "熔火之心 88金")
check("88 gold is not bye (" .. out .. ")", string.find(out, "Bye", 1, true), nil)
check("item name without a link", (chat("CHAT_MSG_GUILD", "Bob", "碧空之歌")) ~= BOB .. "碧空之歌", true)

-- a glossary token lost by the server -> piece by piece
responder = function(text) if string.find(text, "gl.wt", 1, true) then return "garbled" end return "bit" end
out, n = chat("CHAT_MSG_GUILD", "Bob", "今晚熔火之心开团")
check("lost token: 2 requests, terms kept", n .. out, "2" .. WT .. BOB .. "bit Molten Core Starting raid")
responder = CJK

-- links survive and get their English name; unknown items never touch the tooltip
local cloth = "|cffffffff|Hitem:2589:0:0:0|h[亚麻布]|h|r"
out, n = chat("CHAT_MSG_GUILD", "Bob", "今天 " .. cloth .. " 便宜")
has("link kept and named", out, "|cffffffff|Hitem:2589:0:0:0|h[Linen Cloth]|h|r")
check("link not sent", string.find(requests[1].text, "|H", 1, true), nil)
out = chat("CHAT_MSG_GUILD", "Bob", "今天 " .. cloth .. " 便宜", false, true)
has("link from cache", out, "[Linen Cloth]")
out, n = chat("CHAT_MSG_GUILD", "Bob", "|cffffffff|Hitem:99999:0:0:0|h[未知]|h|r")
check("only an unknown link: untouched", n .. out, "0" .. BOB .. "|cffffffff|Hitem:99999:0:0:0|h[未知]|h|r")

-- languages
chat("CHAT_MSG_GUILD", "Bob", "안녕하세요 여러분") check("Korean", requests[1].from, "ko")
chat("CHAT_MSG_GUILD", "Bob", "Привет всем") check("Russian", requests[1].from, "ru")
chat("CHAT_MSG_GUILD", "Bob", "こんにちは、元気ですか") check("Japanese", requests[1].from, "ja")
chat("CHAT_MSG_GUILD", "Bob", "今天天气不错の") check("Chinese with a decorative kana", requests[1].from, "zh")
WoWTranslateDB.enabledSourceLangs.ko = false
out, n = chat("CHAT_MSG_GUILD", "Bob", "안녕하세요 여러분", true)
check("unticked language stays off, also with auto", n, 0)
WoWTranslateDB.enabledSourceLangs.ko = true

-- one request, every window that shows the line gets it, others do not
out, n = chat("CHAT_MSG_GUILD", "Bob", "今天天气不错")
check("window that filters the line stays empty", table.getn(shown2), 0)
showsEvent[2] = true
out, n = chat("CHAT_MSG_GUILD", "Bob", "今天天气不错")
check("two windows: one request", n, 1)
check("two windows: both translated", (shown[1] or "") == (shown2[1] or "-") and shown[1] == WT .. BOB .. "X", true)
showsEvent[2] = false

-- two players, same text, while the first is still being translated
reset() WoWTranslate_CacheClear() WoWTranslate_InvalidateBurstMemo()
event_("CHAT_MSG_GUILD", "Bob", "今天天气不错") event_("CHAT_MSG_GUILD", "Ann", "今天天气不错") tick(2)
check("same text from two players: one request", table.getn(requests), 1)
has("same text: Bob", shown[1], "[Bob]") has("same text: Ann", shown[2], "[Ann]")

-- a burst is queued, not dropped
reset() WoWTranslate_CacheClear()
for i = 1, 12 do event_("CHAT_MSG_GUILD", "Bob", "今天天气不错" .. string.rep("好", i)) end
check("at most 4 at a time", table.getn(requests), 4)
tick(5)
check("burst: all requested", table.getn(requests), 12)
check("burst: all shown", table.getn(shown), 12)

-- append mode, colour
WoWTranslateDB.replaceMode = false
out = chat("CHAT_MSG_GUILD", "Bob", "熔火之心")
check("append: original first", out, BOB .. "熔火之心")
has("append: translation below", shown[2], "[WT-Guild]") has("append: text", shown[2], "Molten Core")
WoWTranslateDB.replaceMode = true
WoWTranslateDB.translationColor = "FFD700"
check("colour", (chat("CHAT_MSG_GUILD", "Bob", "熔火之心")), WT .. BOB .. "|cFFFFD700Molten Core|r")
WoWTranslateDB.translationColor = ""

-- channels
out, n = chat("CHAT_MSG_CHANNEL", "Bob", "熔火之心")
has("World is on (rule)", out, "Molten Core")
WoWTranslate_SetCustomChannel("World", false, nil)
check("World off", (chat("CHAT_MSG_CHANNEL", "Bob", "熔火之心")), "[5. World] |Hplayer:Bob|h[Bob]|h: 熔火之心")
out, n = chat("CHAT_MSG_PARTY", "Bob", "熔火之心") check("Party off by default", out, "熔火之心")
out, n = chat("CHAT_MSG_SYSTEM", nil, "今天天气不错") check("system lines untouched", n, 0)
out, n = chat("CHAT_MSG_SPELL_SELF_BUFF", nil, "今天天气不错") check("game log lines untouched", n, 0)
out, n = chat("CHAT_MSG_GUILD", "Bob", "Meeting:C:今天天气不错") check("addon traffic untouched", n, 0)

-- ---------------------------------------------------------------- auto-detect
out, n = chat("CHAT_MSG_GUILD", "Bob", "bonjour tout le monde", false)
check("auto off", n .. out, "0" .. BOB .. "bonjour tout le monde")
out, n = chat("CHAT_MSG_GUILD", "Bob", "hola chicos", true)
check("auto: phrase fix", n .. out, "0" .. WT .. BOB .. "hey guys")
for _, line in ipairs({ "gg wp", "If u need help in sunken temple inv", "Yayyy", "BoW-EPGP: (no bids, no DE)", ":sob::sob:" }) do
    out, n = chat("CHAT_MSG_GUILD", "Bob", line, true)
    check("auto: untouched: " .. line, n .. out, "0" .. BOB .. line)
end
out, n = chat("CHAT_MSG_GUILD", "Me", "bonjour tout le monde", true) check("auto: own message", n, 0)
responder = function() return "hello everyone" end
out, n = chat("CHAT_MSG_GUILD", "Bob", "bonjour tout le monde", true)
check("auto: request", requests[1].from .. out, "auto" .. WT .. BOB .. "hello everyone")
responder = function(t) return t end
out = chat("CHAT_MSG_GUILD", "Bob", "bonjour tout le monde", true)
check("auto: unchanged -> original", out, BOB .. "bonjour tout le monde")
out, n = chat("CHAT_MSG_GUILD", "Bob", "bonjour tout le monde", true)
check("auto: unchanged line is not asked again", n, 0)
responder = function(t) return "going to " .. t end
out = chat("CHAT_MSG_GUILD", "Bob", "vamos a Gilneas esta noche", true)
check("names: not sent", string.find(string.lower(requests[1].text), "gilneas", 1, true), nil)
check("names: restored", out, WT .. BOB .. "going to vamos a Gilneas esta noche")
responder = CJK

-- ---------------------------------------------------------------- failures
responder = function() return nil, "boom" end
out = chat("CHAT_MSG_GUILD", "Bob", "今天天气不错")
check("error: original shown", out, BOB .. "今天天气不错")
for i = 1, 3 do event_("CHAT_MSG_GUILD", "Bob", "今天天气不错" .. i) tick(1) end
check("pause after repeated failures", (WoWTranslate_API.GetRateLimitInfo()), true)
n = table.getn(requests) event_("CHAT_MSG_GUILD", "Bob", "今天很好")
check("paused: nothing sent", table.getn(requests), n)
has("paused: original at once", shown[table.getn(shown)], "今天很好")
httpStatus = 400
WoWTranslate_API.ResetBackoff()
for i = 1, 5 do event_("CHAT_MSG_GUILD", "Bob", "Привет " .. i) tick(1) end
check("unsupported language does not pause", (WoWTranslate_API.GetRateLimitInfo()), false)
httpStatus, responder = 200, CJK

silent = true
reset() WoWTranslate_CacheClear() WoWTranslate_API.ResetBackoff() WoWTranslate_InvalidateBurstMemo()
event_("CHAT_MSG_GUILD", "Bob", "今天天气不错")
check("slow server: held back", table.getn(shown), 0)
tick(14)
check("slow server: original after a while", shown[1], BOB .. "今天天气不错")
table.insert(answers, '{"id":"' .. requests[1].id .. '","translation":"nice\\u0020weather","error":""}')
tick(2)
has("slow server: late translation on its own line", shown[2], "nice weather")
event_("CHAT_MSG_GUILD", "Bob", "今天天气很好") tick(33)
check("no answer: request given up", WoWTranslate_API.GetPendingCount(), 0)
silent = false

-- ---------------------------------------------------------------- player's own corrections
local function wt(text) SlashCmdList["WOWTRANSLATE"](text) end
wt("fix 你好世界 = hello world")
check("/wt fix phrase", (chat("CHAT_MSG_GUILD", "Bob", "你好世界")), WT .. BOB .. "hello world")
chat("CHAT_MSG_GUILD", "Bob", "今天天气不错") wt("fix 1 lovely weather")
check("/wt fix number", (chat("CHAT_MSG_GUILD", "Bob", "今天天气不错")), WT .. BOB .. "lovely weather")
wt("skip 青云蔽月")
check("/wt skip", (chat("CHAT_MSG_GUILD", "Bob", "青云蔽月")), BOB .. "青云蔽月")
local before = table.getn(configured)
wt("provider google") wt("customendpoint http://example.com")
check("server cannot be changed", table.getn(configured), before)
for _, c in ipairs({ "", "status", "recent", "dict", "chan", "chan china in on", "inchannel", "inchannel World", "intag [X]", "intag [WT]",
    "tagcolor 00FFFF", "auto on", "auto off", "names", "replace", "replace on", "outchannel", "prefix", "log", "testlink",
    "testitem", "testquest", "hooktest", "test 今天天气不错", "testout hello", "show", "hide", "debug", "debug", "reset" }) do
    local ok, err = pcall(wt, c)
    check("/wt " .. c .. " " .. tostring(err), ok, true)
    tick(1)
end
check("/wt reset sets the fixed server again", configured[table.getn(configured)][2], "http://andrew.home.ro:5000/translate")

-- ---------------------------------------------------------------- outgoing
local function say(text, chatType, channel)
    reset() WoWTranslate_API.ResetBackoff()
    SendChatMessage(text, chatType or "WHISPER", nil, channel or "Bob")
    tick(3)
    return sent[1] and sent[1][1]
end
WoWTranslateDB.outgoingEnabled = false
check("outgoing off", say("hello my friend"), "hello my friend")
wt("outgoing on")
responder = function(t) return (string.gsub(t, "my friend", "朋友")) end
check("outgoing: prefix", say("hello my friend"), "[由WoWTranslate翻译] 你好，朋友")
wt("prefix off")
check("outgoing: no prefix", say("hello my friend"), "你好，朋友")
reset()
event_("CHAT_MSG_WHISPER_INFORM", "Bob", "你好，朋友") tick(1)
check("own echo shows what was typed", shown[1], WT .. "To |Hplayer:Bob|h[Bob]|h: hello my friend")
check("own echo: no request", table.getn(requests), 0)
responder = function(t) return t end
out = say("my friend wants Molten Core tonight")
has("outgoing glossary: token sent", requests[1].text, "gl.wt/1") has("outgoing glossary: Chinese term", out, "熔火之心")
check("outgoing glossary: whole message", say("Molten Core"), "熔火之心")
check("outgoing glossary: no request", table.getn(requests), 0)
responder = function(t) if string.find(t, "gl.wt", 1, true) then return "lost" end return "好" end
check("outgoing: lost token -> without glossary", say("my friend wants Molten Core tonight"), "好")
responder = function() return nil, "boom" end
check("outgoing: error sends the original", say("hello my friend"), "hello my friend")
responder = function() return string.rep("好", 120) end
out = say("something very long")
check("outgoing: cut at a character", string.len(out) <= 255 and math.mod(string.len(out) - 3, 3) == 0, true)
check("outgoing: only a link or numbers", say(cloth .. " 5"), cloth .. " 5")
check("outgoing: macro line", say("#showtooltip x"), "#showtooltip x")
check("outgoing: addon line", say("PWB:10610:data"), "PWB:10610:data")
check("outgoing: party off by default", say("hello my friend", "PARTY"), "hello my friend")
WoWTranslate_SetCustomChannel("World", nil, true)
responder = function() return "你好" end
check("outgoing: channel rule", say("hello my friend", "CHANNEL", 5), "你好，你好")
check("outgoing: other channel off", say("hello my friend", "CHANNEL", 1), "hello my friend")

-- ---------------------------------------------------------------- companion addons
responder = CJK
WoWTranslateDict = {}
WoWTranslate_CacheClear()
local got = {}
local text, status = WoWTranslate_ResolveOrQueue("今天天气不错", function(t) table.insert(got, t) end)
WoWTranslate_ResolveOrQueue("今天天气不错", function(t) table.insert(got, t) end)
check("hub: queued", tostring(text) .. status, "nilqueued") tick(1)
check("hub: both callbacks", table.concat(got, ","), "X,X")
check("hub: lookup", (WoWTranslate_LookupSync("今天天气不错")), "X")
WoWTranslateDB.incomingToLang = "ko"
WoWTranslate_LookupSync("今天天气不错")
check("cache is per target language", (WoWTranslate_LookupSync("今天天气不错")), nil)
WoWTranslateDB.incomingToLang = "en"

-- ---------------------------------------------------------------- names, group finder, windows
responder = function(t) if t == "小明" then return "xiao ming" end return CJK(t) end
WoWTranslateDB.translatePlayerNames = true
out = chat("CHAT_MSG_GUILD", "小明", "熔火之心")
has("sender name translated", out, "[Xiao Ming") has("name link keeps the real name", out, "|Hplayer:小明|h")
WoWTranslateDB.replaceMode = false
chat("CHAT_MSG_GUILD", "小明", "熔火之心")
has("sender name on an own line", shown[2], "Xiao Ming") has("own line keeps the real name", shown[2], "|Hplayer:小明|h")
WoWTranslateDB.replaceMode, WoWTranslateDB.translatePlayerNames = true, false

LFTFrameGroupEntry1, LFTFrameGroupEntry1Text, LFTFrameGroupEntry1SubText = newFrame(), newFrame(), newFrame()
LFTFrameGroupEntry1.data = { id = 7, title = "熔火之心", description = "今天天气不错" }
LFT_UpdateGroupsList = function() end
WoWTranslate_SetTranslateGroupFinder(true)
LFT_UpdateGroupsList() tick(1)
check("group finder title", LFTFrameGroupEntry1Text.text, "Molten Core")
check("group finder description", LFTFrameGroupEntry1SubText.text, "X")

WoWTranslate_ShowConfig()
local box = WoWTranslateConfigFrame.elements.autoDetect
box.GetChecked = function() return 1 end
this = box box.scripts.OnClick()
check("settings: auto-detect box", WoWTranslateDB.autoDetect, true)
WoWTranslateDB.autoDetect = false
WoWTranslate_ShowChannelRules()
WoWTranslate_SetOutgoingEnabled(false)
check("translate item text", WoWTranslate_TranslateItemLinks("[黑龙锁甲]"), "[Black Dragon Mail]")

-- ---------------------------------------------------------------- never another server
refuse = true
wt("reset") reset()
event_("CHAT_MSG_GUILD", "Bob", "今天很冷") tick(2)
check("server refused: nothing is sent", table.getn(requests), 0)
has("server refused: original shown", shown[1], "今天很冷")
refuse, dllLoaded = nil, false
wt("reset") reset() event_("CHAT_MSG_GUILD", "Bob", "今天很热") tick(2)
has("no DLL: original shown", shown[1], "今天很热")
dllLoaded = true tick(65)
check("DLL back: configured again", WoWTranslate_API.IsAvailable(), true)
check("only the fixed server was ever configured", (function()
    for _, c in ipairs(configured) do
        if c[1] ~= "configure_custom" or c[2] ~= "http://andrew.home.ro:5000/translate" then return c[2] end
    end
    return "ok"
end)(), "ok")
-- real lines from World chat, answered without the server
local function known(zh, en) check("real: " .. zh, (WoWTranslate_LookupSync(zh, "en")), en) end
known("H翡翠开组；来68+报天赋 许愿M;70+许龙头 饰品 橙图；来T 奶=3", "Emerald Sanctum forming group; LF 68+ whisper spec, whisper your SR; 70+ SR dragon head, trinket, legendary recipe; LF Tank, Healer (need 3)")
known("附魔大佬在不在", "enchanter around?")
known("有FM大佬在么", "any enchanter around?")
known("13收奥金CD 20收奥金锭 /胸甲4属性110G 手套15敏100/20火伤70/20自然伤110 手腕9力60 十字军50 武器25敏140 15敏110",
    "13 WTB Arcanite Transmute CD 20 WTB Arcanite bar/chest armor +4 All Stats 110g gloves +15 Agility 100/+20 Fire Damage 70/+20 Nature Damage 110 bracers +9 Strength 60 Crusader 50 weapon +25 Agility 140 +15 Agility 110")
known("暴风大树后, 免费代工附魔,武器30法伤,烈焰,冰寒;手套1速,20奥/暗伤,采药,采矿;鞋子吸血,+7敏耐;胸+3属性,100生命 等等",
    "Stormwind behind the big tree, free enchanting (your mats), weapon +30 Spell Power, Fiery, Icy Chill; gloves +1% haste, 20 Arcane/Shadow Damage, Herbalism, Mining; boots Vampirism, +7 Agility/Stamina; chest +3 All Stats, +100 Health, etc.")
known("《小克不是最后》工会收人，驻地：藏宝海湾，安琪拉一个半小时结束，收战士、法师、盗贼、萨满，来能稳定参加工会活动的朋友，周日MC+黑翼+翡翠三本连打，周一晚7点半安其拉。",
    "<C'Thun Is Not the End> guild recruiting, based in: Booty Bay, Ahn'Qiraj done in 1.5 hours, recruiting Warrior, Mage, Rogue, Shaman, looking for people who can raid with us regularly, Sunday Molten Core+Blackwing Lair+Emerald Sanctum 3 raids back to back, Monday 7:30 pm Ahn'Qiraj.")
known("今晚8点MC", "tonight 8 pm MC")
known("来T奶", "LF Tank Healer")
known("等等", "Wait")
known("拉橘子了，点门", "summoning the mage oranges, click the portal")
known("有会55治疗的么", "anyone who can do +55 Healing Power?")
known("有大佬开黑龙队？", "anyone starting an Onyxia group?")
known("代工 圣杯 微光白玉", "crafting service, Grail of Forgotten Memories, Shimmering Diamond Band")
known("有珠宝大师在吗", "any jewelcrafter around?")
known("武器 冰寒40G 灼热22G 屠魔10G 15力量80G 15敏捷90G 25敏捷120G 裂隙40G 十字军40G 30法伤220G 55治療160G",
    "weapon, Icy Chill (enchant) 40g Fiery Weapon (enchant) 22g Demonslaying 10g +15 Strength 80g +15 Agility 90g +25 Agility 120g Rift Tear 40g Crusader 40g +30 Spell Power 220g +55 Healing Power 160g")
known("护腕 7耐7G 5敏捷7G 7敏捷50G 9耐力18G 7力量10G 9力量50G 吸血8G 12法伤55G 24治疗70G 7智力15G",
    "bracers +7 Stamina 7g +5 Agility 7g +7 Agility 50g +9 Stamina 18g +7 Strength 10g +9 Strength 50g Vampirism 8g +12 Spell Power 55g +24 Healing Power 70g +7 Intellect 15g")
check("two healers are not healing power", string.find(tostring((WoWTranslate_LookupSync("缺2治疗", "en"))), "Power", 1, true), nil)
check("name with decoration", (WoWTranslate_CacheGet("\1wt_name:丨糖醋排骨丨")), "Sweet and Sour Ribs")
check("clean name", WoWTranslate_CleanName("占戈丶丶"), "占戈")
check("only decoration stays", WoWTranslate_CleanName("丶"), "丶")
do
    local text, err = "none", nil
    responder = function() return "Zenium" end
    WoWTranslate_API.Translate("某某某", function(t, e) text, err = t, e end, "zh")
    tick(2)
    check("stock answer rejected", tostring(text) .. " " .. tostring(err), "nil empty answer")
    responder = CJK
end
known("拉个橘子", "summon the mage oranges")
known("法师拉个橘子", "mage, please summon the oranges")
responder = function() return "♪ Spring wind ♪" end
local spring = chat("CHAT_MSG_GUILD", "Bob", "春风")
check("subtitle notes removed", string.find(tostring(spring), "Spring wind", 1, true) ~= nil and not string.find(spring, "♪", 1, true), true)
responder = CJK
-- what the new rules must leave alone
local function sentAs(zh)
    local segs = WoWTranslate_GlossarySplit(zh)
    local out = ""
    for _, s in ipairs(segs) do out = out .. (s.kind == "raw" and s.text or "<" .. s.text .. ">") end
    return out
end
check("milk tea is not a healer", sentAs("喝奶茶"), "喝<milk tea>")
check("grandma is not a healer", string.find(sentAs("我奶奶"), "Healer", 1, true), nil)
check("received is not WTB", string.find(sentAs("我20收到了"), "WTB", 1, true), nil)
check("strength of a word", sentAs("5力量"), "5<Strength>")
check("late at night stays", (WoWTranslate_LookupSync("晚3点", "en")), nil)

-- what Chinese players get to read
do
    local savedPrefix = WoWTranslateDB.outgoingPrefixEnabled
    WoWTranslateDB.outgoingPrefixEnabled = false
    local asked
    responder = function(t) asked = t return "服务器 " .. t end
    local function outgoing(en, want)
        local got
        asked = nil
        WoWTranslate_API.ResetBackoff()
        WoWTranslate_PrepareOutgoing(en, function(t) got = t end)
        tick(2)
        if want then check("out: " .. en, tostring(got) .. (asked and " (server)" or ""), want) end
        return got, asked
    end
    outgoing("inv me pls", "组我")
    outgoing("hi, can I join your guild?", "你好，我能加入你们公会吗？")
    outgoing("sorry, my mistake", "不好意思，我的错")
    outgoing("still lfm", "还缺人")
    outgoing("still lfm?", "还缺人吗？")
    outgoing("LF tank and healer for Molten Core", "缺坦克和奶妈 熔火之心")
    outgoing("lf1m healer then go", "缺1奶妈，走")
    outgoing("WTB black lotus, pst", "收黑莲花，私聊我")
    -- patterns and prices ("50g" became "fifty thousand" on the server)
    outgoing("I will pay 50g", "我出50金")
    outgoing("I am a resto druid", "我是奶德")
    local lotus = "|cff1eff00|Hitem:13468:0:0:0|h[Black Lotus]|h|r"
    local link = outgoing("how much for " .. lotus .. "?")
    check("item link in a pattern", (string.gsub(tostring(link), "^%s+", "")), lotus .. " 多少钱？")
    outgoing("meet me at Booty Bay", "在藏宝海湾见")
    outgoing("I'll be there in 10 minutes", "我10分钟后到")
    outgoing("lol", "哈哈")
    outgoing("WTS boost SM 5g per run", "出带刷血色修道院5金一次")
    local got = outgoing("he wanted 20-30g for the sword yesterday")
    check("price kept on the way", string.find(tostring(got), "20-30金", 1, true) ~= nil, true)
    got = outgoing("the ship leaves in 10s sharp")
    check("ten seconds are not silver", string.find(tostring(got), "银", 1, true), nil)
    -- terms are whole words only, everyday words are left to the translator
    local _, sent = outgoing("the enchanted reservation was reported")
    check("no term inside a word", sent, "the enchanted reservation was reported")
    _, sent = outgoing("are you free tonight?")
    check("free is not a price", sent, "are you free tonight?")
    _, sent = outgoing("back in 2 hr")
    check("hr is hours", sent, "back in 2 hr")
    _, sent = outgoing("u r good")
    check("short forms written out", sent, "you are good")
    check("plural", (WoWTranslate_CheckOutGlossaryPartial("two warriors")), "two 战士")
    WoWTranslateDB.outgoingPrefixEnabled = savedPrefix
    responder = CJK
end
-- only the unknown clause of a line goes to the server
do
    local savedPrefix = WoWTranslateDB.outgoingPrefixEnabled
    WoWTranslateDB.outgoingPrefixEnabled = false
    local asked, answer = {}, nil
    responder = function(t) table.insert(asked, t) return answer end
    local function outgoing(lang, en)
        local got
        asked = {}
        WoWTranslateDB.outgoingToLang = lang
        WoWTranslate_API.ResetBackoff()
        WoWTranslate_PrepareOutgoing(en, function(t) got = t end)
        tick(2)
        return got
    end
    answer = "我的鞋子丢了。"
    check("out split", outgoing("zh", "sorry, my shoes got lost, back in 10 min"), "不好意思，我的鞋子丢了，10分钟后回来")
    check("out split: what is asked", asked[1], "my shoes got lost")
    check("out split: one request", table.getn(asked), 1)
    check("decimal price", outgoing("zh", "I will pay 1.5g"), "我出1.5金")
    -- Russian and Korean
    check("ru phrase", outgoing("ru", "hi can I join your guild? I am a resto druid"), "привет, можно к вам в гильдию? я рестор друид")
    check("ru advert", outgoing("ru", "lf1m healer for molten core"), "ещё 1, ищем: хил (Огненные Недра)")
    check("ru selling is not buying", outgoing("ru", "WTS arcanite bar 20g each"), "продам: слиток арканита 20г/шт")
    check("ru unknown item", outgoing("ru", "WTB foo blade"), "куплю: foo blade")
    check("ko phrase", outgoing("ko", "oom, wait for mana"), "마나 없어요, 마나 채울게요")
    check("ko advert", outgoing("ko", "need 2 dps"), "2 딜러 구합니다")
    check("no request for known lines", table.getn(asked), 0)
    outgoing("ru", "my shoes cost 5g lol friend")
    check("chat English written out", asked[1], "my shoes cost 5 gold lol friend")
    outgoing("de", "hello my friend")
    check("other languages unchanged", asked[1], "hello my friend")
    WoWTranslateDB.outgoingToLang = "zh"
    WoWTranslateDB.outgoingPrefixEnabled = savedPrefix

    local function incoming(zh)
        local got
        asked = {}
        WoWTranslate_API.ResetBackoff()
        WoWTranslate_ResolveOrQueue(zh, function(t) got = t end, "HIGH")
        tick(2)
        return got
    end
    answer = "I bought it at http://gl.wt/1 ."
    check("stray at", incoming("昨天买的戒指"), "I bought it ring.")
    check("at stays with a place", string.find(incoming("我在奥格瑞玛的外面"), "it at Orgrimmar", 1, true) ~= nil, true)
    answer = "The cat is asleep."
    check("in split", incoming("谢谢，小猫睡着了，密我"), "Thanks, The cat is asleep, whisper me")
    check("in split: what is asked", asked[1], "小猫睡着了")
    incoming("我们缺人的时候小猫睡着了")
    check("everyday words stay Chinese", asked[1], "我们缺人的时候小猫睡着了")
    incoming("小猫才三十五级呢真的")
    check("English inside is protected", string.find(tostring(asked[1]), "level", 1, true), nil)
    responder = CJK
end
known("别抢矿，我先看到的", "don't steal the ore, I saw it first")
known("我被控了，快驱散", "I'm crowd-controlled, dispel quickly")
known("缺一个坦两个奶", "need 1 tank, 2 healers")
known("今晚八点半", "tonight 8:30 pm")
check("old provider settings removed", tostring(WoWTranslateDB.provider) .. tostring(WoWTranslateDB.googleApiKey), "nilnil")

-- --------------------------------------------- the server's better model
do
    local function ask(zh)
        local got, why = nil, nil
        WoWTranslate_API.ResetBackoff()
        while table.getn(requests) > 0 do table.remove(requests) end
        local now_, status = WoWTranslate_ResolveOrQueue(zh, function(t, e) got, why = t, e end, "HIGH")
        tick(3)
        return now_ or got, now_ and status or why
    end
    local old = responder
    local byModel = "#wt1 = The mage\226\128\153s cat sleeps\226\128\148in Orgrimmar."
    responder = function(t)
        if string.find(t, "^#wt1\n") then return byModel end
        return "The cat sleeps at http://gl.wt/1 http://gl.wt/2."
    end
    local line = "法师的小猫睡着了在奥格瑞玛"
    check("model: not there", WoWTranslate_API.HasModel(), false)
    ask(line)
    check("model: plain LibreTranslate is asked as before", string.find(requests[1].text, "#wt1", 1, true), nil)
    check("model: such a line is marked", WoWTranslate_CacheIsBasic(line), true)
    local before = modelAsked
    ask("法师的小狗睡着了在奥格瑞玛")
    check("model: not asked for every line", modelAsked, before)
    check("model: basic lines stay in use without it", ({ ask(line) })[2], "cache")

    modelAnswer = "#wt1 ok"
    tick(301)
    ask("法师的小鸟睡着了在奥格瑞玛")
    check("model: noticed later", WoWTranslate_API.HasModel(), true)
    check("model: basic line asked again", (ask(line)), "The mage's cat sleeps - in Orgrimmar.")
    check("model: one request", table.getn(requests), 1)
    local sentWords = requests[1].text
    check("model: whole sentence", string.find(sentWords, "#wt1\n" .. line .. "\n", 1, true), 1)
    has("model: with the words", sentWords .. "\n", "\n奥格瑞玛=Orgrimmar\n")
    check("model: no tokens", string.find(sentWords, "gl.wt", 1, true), nil)
    check("model: no longer basic", WoWTranslate_CacheIsBasic(line), false)
    check("model: remembered", ({ ask(line) })[2], "cache")

    byModel = "#wt1 = Too few people, see http://ph.wt/1 tomorrow"
    local link = "|cffa335ee|Hitem:19019:0:0:0|h[Thunderfury]|h|r"
    has("model: item link back in place", ask("小猫今晚睡着了明天看" .. link), "see |cffa335ee|Hitem:19019:0:0:0|h[Thunderfury")
    byModel = "#wt1 = whole answer"
    check("model: known clauses are not added twice", (ask("谢谢，小猫睡着了，密我")), "whole answer")
    ask("小猫才三十五级呢真的")
    has("model: Chinese numbers left alone", requests[1].text, "三十五级")

    byModel = "#wt1 no"
    has("model: a line it cannot do goes the old way", ask("法师的小鱼睡着了在奥格瑞玛"), "The cat sleeps")
    check("model: two requests for it", table.getn(requests), 2)
    check("model: still on", WoWTranslate_API.HasModel(), true)
    check("model: and not marked", WoWTranslate_CacheIsBasic("法师的小鱼睡着了在奥格瑞玛"), false)

    modelAnswer, byModel = "#wt1 off", "#wt1 off"
    has("model: switched off in between", ask("法师的小羊睡着了在奥格瑞玛"), "The cat sleeps")
    check("model: noticed", WoWTranslate_API.HasModel(), false)
    check("model: marked for later", WoWTranslate_CacheIsBasic("法师的小羊睡着了在奥格瑞玛"), true)
    responder = old
end

check("no error inside a callback", WoWTranslate_API.GetLastCallbackError(), nil)

print(string.format("%d checks, %d failed", total, failures))
if failures > 0 then os.exit(1) end
