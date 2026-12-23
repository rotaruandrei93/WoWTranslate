-- WoWTranslate_API.lua
-- Talks to WoWTranslate.dll through UnitXP: server setup, requests, polling.
--
-- This build only ever uses one server (LibreTranslate over plain HTTP, see
-- LOCKED_ENDPOINT). Nothing is sent until the DLL has accepted that server, so
-- a chat line can never go to another provider.
--
-- Requests:
--   * the same text asked for twice while the first is still running is sent once
--   * at most MAX_ACTIVE requests run at a time; the rest wait in line
--   * after repeated failures requests pause for a while (GetRateLimitInfo)
--   * the server may have a better model for Chinese (server/wt_server.py). It is
--     asked once; until it says yes, and whenever it is off, nothing changes

WoWTranslate_API = {}
local API = WoWTranslate_API

-- Fixed translation server. Not configurable.
local LOCKED_ENDPOINT = "http://andrew.home.ro:5000/translate"
local LOCKED_TEMPLATE = '{"q":"{text}","source":"{source}","target":"{target}","format":"text"}'
local LOCKED_PATH = "translatedText"
local LOCKED_MESSAGE = "locked: this build only uses andrew.home.ro"

local POLL_INTERVAL = 0.1
local REQUEST_TIMEOUT = 30           -- seconds, waiting time included
local MAX_ACTIVE = 4                 -- requests handed to the DLL at the same time
local MAX_WAITING = 40               -- requests waiting for a free slot
local HEALTH_CHECK_INTERVAL = 60     -- ping the DLL; also wakes it after alt-tab
local BACKOFF_TRIGGER = 3            -- failures in a row before pausing
local BACKOFF_START, BACKOFF_MAX = 15, 120

local dllAvailable = false           -- the DLL answers
local serverConfigured = false       -- ... and has accepted the fixed server
local lastError = nil
local lastCallbackError = nil

local active = {}                    -- requestId -> request (sent to the DLL)
local activeCount = 0
local waiting = {}                   -- array of requests, next one first
local byKey = {}                     -- "from\2to\2text" -> request (running or waiting)
local requestCounter = 0

local failuresInARow = 0
local pausedUntil = 0
local backoff = BACKOFF_START

local sessionCacheHits, sessionCacheChars = 0, 0

-- ============================================================================
-- JSON (only the fixed shapes the DLL answers with)
-- ============================================================================
local function Utf8Char(code)
    if code < 128 then return string.char(code) end
    if code < 2048 then
        return string.char(192 + math.floor(code / 64), 128 + math.mod(code, 64))
    end
    return string.char(224 + math.floor(code / 4096),
        128 + math.mod(math.floor(code / 64), 64), 128 + math.mod(code, 64))
end

local ESCAPES = { n = "\n", r = "\r", t = "\t", b = "", f = "" }

local function JsonUnescape(value)
    if not value then return "" end
    if not string.find(value, "\\", 1, true) then return value end
    local out = {}
    local i, len = 1, string.len(value)
    while i <= len do
        local ch = string.sub(value, i, i)
        if ch == "\\" and i < len then
            local nextCh = string.sub(value, i + 1, i + 1)
            local code = nextCh == "u" and tonumber(string.sub(value, i + 2, i + 5), 16)
            if code then
                -- half of a surrogate pair (emoji): the 1.12 font has no glyph for it
                if code >= 55296 and code <= 57343 then
                    table.insert(out, "")
                else
                    table.insert(out, Utf8Char(code))
                end
                i = i + 6
            else
                table.insert(out, ESCAPES[nextCh] or nextCh)
                i = i + 2
            end
        else
            table.insert(out, ch)
            i = i + 1
        end
    end
    return table.concat(out)
end

-- Raw value of a key; second result is true when it was a quoted string.
local function JsonGetRaw(json, key)
    if not json then return nil end
    local _, keyEnd = string.find(json, '"' .. key .. '"', 1, true)
    if not keyEnd then return nil end
    local _, start = string.find(json, "^%s*:%s*", keyEnd + 1)
    if not start then return nil end
    start = start + 1

    if string.sub(json, start, start) == '"' then
        local pos, len = start + 1, string.len(json)
        while pos <= len do
            local ch = string.sub(json, pos, pos)
            if ch == "\\" then
                pos = pos + 2
            elseif ch == '"' then
                return string.sub(json, start + 1, pos - 1), true
            else
                pos = pos + 1
            end
        end
        return nil
    end
    local _, _, raw = string.find(json, "^([^,}%s]*)", start)
    return raw, false
end

local function JsonGetString(json, key)
    local raw, quoted = JsonGetRaw(json, key)
    if raw == nil then return nil end
    if quoted then return JsonUnescape(raw) end
    if raw == "null" then return nil end
    return raw
end

-- The DLL answers commands with "ok" or "error|reason".
local function ParseBridgeResult(result)
    if type(result) == "string" and string.sub(result, 1, 6) == "error|" then
        return false, string.sub(result, 7)
    end
    return true, nil
end

-- ============================================================================
-- DLL STATUS AND SERVER SETUP
-- ============================================================================
local function ConfigureServer()
    local success, result = pcall(UnitXP, "WoWTranslate", "configure_custom",
        LOCKED_ENDPOINT, "", "", "", LOCKED_TEMPLATE, LOCKED_PATH)
    if not success then
        serverConfigured = false
        lastError = tostring(result)
        return false, lastError
    end
    local ok, err = ParseBridgeResult(result)
    serverConfigured = ok
    lastError = err
    return ok, err
end

-- Ping the DLL, and hand it the fixed server if it does not have it yet.
function API.CheckDLL()
    local answered = false
    if UnitXP then
        local success, result = pcall(UnitXP, "WoWTranslate", "ping")
        answered = success and result == "pong"
    end
    dllAvailable = answered
    if not answered then
        serverConfigured = false
        return false
    end
    if not serverConfigured then ConfigureServer() end
    return true
end

-- True when translations can be requested.
function API.IsAvailable()
    return dllAvailable and serverConfigured
end

function API.IsDLLLoaded()
    return dllAvailable
end

function API.ConfigureCustomHttp()
    if not dllAvailable then return false, "DLL not available" end
    return ConfigureServer()
end
API.ConfigureFromSaved = API.ConfigureCustomHttp

function API.HasSavedProviderConfig() return true end
function API.GetServer() return LOCKED_ENDPOINT end

-- Other providers do not exist in this build.
local function Locked() return false, LOCKED_MESSAGE end
API.ConfigureGoogle = Locked
API.ConfigureGoogleFree = Locked
API.ConfigureAzure = Locked
API.ConfigureOpenAICompatible = Locked

function API.GetProviderStatus()
    local status = { provider = "custom", configured = false, ready = false, endpoint = "", lastHttpStatus = 0 }
    if not dllAvailable then return status end
    local success, result = pcall(UnitXP, "WoWTranslate", "provider_status")
    if success and type(result) == "string" and result ~= "" then
        status.provider = JsonGetString(result, "provider") or status.provider
        status.configured = JsonGetRaw(result, "configured") == "true"
        status.ready = JsonGetRaw(result, "ready") == "true"
        status.endpoint = JsonGetString(result, "endpoint") or ""
        status.lastHttpStatus = tonumber(JsonGetRaw(result, "lastHttpStatus") or "") or 0
    end
    return status
end

function API.GetLastError()
    if dllAvailable then
        local success, result = pcall(UnitXP, "WoWTranslate", "last_error")
        if success and result and result ~= "" then lastError = result end
    end
    return lastError
end

function API.GetLastCallbackError()
    return lastCallbackError
end

-- ============================================================================
-- CACHE DIAGNOSTICS
-- ============================================================================
function API.TrackCacheHit(charCount)
    sessionCacheHits = sessionCacheHits + 1
    sessionCacheChars = sessionCacheChars + (charCount or 0)
end

function API.GetSessionCacheStats()
    return sessionCacheHits, sessionCacheChars
end

-- ============================================================================
-- FAILURE PAUSE
-- ============================================================================
local function Pause()
    pausedUntil = GetTime() + backoff
    backoff = math.min(backoff * 2, BACKOFF_MAX)
    failuresInARow = 0
end

local function NoteFailure(err)
    local httpStatus = API.GetProviderStatus().lastHttpStatus
    if httpStatus == 429 or string.find(tostring(err), "429", 1, true) then
        Pause()
        return
    end
    -- 400 = the server does not have that language. It works fine otherwise.
    if httpStatus == 400 then return end
    failuresInARow = failuresInARow + 1
    if failuresInARow >= BACKOFF_TRIGGER then Pause() end
end

local function NoteSuccess()
    failuresInARow = 0
    backoff = BACKOFF_START
end

-- Returns: paused (bool), seconds left
function API.GetRateLimitInfo()
    local left = pausedUntil - GetTime()
    if left > 0 then return true, math.ceil(left) end
    return false, 0
end

function API.ResetBackoff()
    failuresInARow, pausedUntil, backoff = 0, 0, BACKOFF_START
end

-- ============================================================================
-- REQUESTS
-- ============================================================================
local PRIORITY_RANK = { LOW = 1, NORMAL = 2, HIGH = 3 }
local scopeGenerations = {}

-- Drop all callbacks registered under a scopeId (a companion addon closing its
-- window). The request itself goes on for anyone else who wants the result.
function API.CancelScope(scopeId)
    if scopeId then scopeGenerations[scopeId] = (scopeGenerations[scopeId] or 0) + 1 end
end

local function ScopedCallback(callback, scopeId)
    if not callback or not scopeId then return callback end
    local generation = scopeGenerations[scopeId] or 0
    return function(translation, err)
        if (scopeGenerations[scopeId] or 0) == generation then callback(translation, err) end
    end
end

local function RunCallbacks(req, translation, err)
    for i = 1, table.getn(req.callbacks) do
        local ok, cbErr = pcall(req.callbacks[i], translation, err)
        if not ok then lastCallbackError = tostring(cbErr) end
    end
end

-- Take a request out of the books. Callbacks are run by the caller afterwards.
local function Forget(req)
    if active[req.id] == req then
        active[req.id] = nil
        activeCount = activeCount - 1
    else
        for i = 1, table.getn(waiting) do
            if waiting[i] == req then
                table.remove(waiting, i)
                break
            end
        end
    end
    if req.key and byKey[req.key] == req then byKey[req.key] = nil end
end

-- Hand a request to the DLL. Returns false and the reason when it refuses.
local function Send(req)
    local success, result = pcall(UnitXP, "WoWTranslate", "translate_async", req.id, req.text, req.from, req.to)
    if not success then return false, "DLL call failed: " .. tostring(result) end
    local ok, err = ParseBridgeResult(result)
    if not ok then
        lastError = err
        return false, err
    end
    active[req.id] = req
    activeCount = activeCount + 1
    return true
end

local function SendWaiting()
    while activeCount < MAX_ACTIVE and table.getn(waiting) > 0 do
        local req = table.remove(waiting, 1)
        local ok, err = Send(req)
        if not ok then
            Forget(req)
            NoteFailure(err)
            RunCallbacks(req, nil, err)
        end
    end
end

-- Returns true, requestId  or  false, reason. On failure the callback is not used.
local function Submit(req)
    if table.getn(waiting) == 0 and activeCount < MAX_ACTIVE then
        local ok, err = Send(req)
        if not ok then
            NoteFailure(err)
            return false, "dll_error", err
        end
    elseif table.getn(waiting) >= MAX_WAITING then
        return false, "queue_full"
    elseif req.priority == "HIGH" then
        table.insert(waiting, 1, req)
    else
        table.insert(waiting, req)
    end
    if req.key then byKey[req.key] = req end
    API.StartPolling()
    return true, req.id
end

-- Translate chat for the player. callback(translation, error) runs when done.
--   fromLang   source language code or "auto" (default "zh")
--   priority   "HIGH" | "NORMAL" (default) | "LOW"; LOW is for background work
--              and is refused while live chat needs the server
--   scopeId    see CancelScope
-- Returns true, requestId | "dedup_attached"   or   false, reason
function API.Translate(text, callback, fromLang, priority, scopeId)
    if not API.IsAvailable() then
        if callback then callback(nil, "DLL not available") end
        return false, "dll_unavailable"
    end
    if not text or text == "" then
        if callback then callback(nil, "Empty text") end
        return false, "empty"
    end

    fromLang = fromLang or "zh"
    priority = priority or "NORMAL"
    local toLang = WoWTranslateDB and WoWTranslateDB.incomingToLang or "en"
    local key = fromLang .. "\2" .. toLang .. "\2" .. text
    local wrapped = ScopedCallback(callback, scopeId)

    -- Same text already on its way: wait for that answer.
    local running = byKey[key]
    if running then
        if wrapped then table.insert(running.callbacks, wrapped) end
        if (PRIORITY_RANK[priority] or 2) > (PRIORITY_RANK[running.priority] or 2) then
            running.priority = priority
        end
        return true, "dedup_attached"
    end

    if API.GetRateLimitInfo() then return false, "rate_limited" end
    if priority == "LOW" and activeCount >= MAX_ACTIVE - 1 then return false, "queue_reserved" end

    requestCounter = requestCounter + 1
    local ok, reason, err = Submit({
        id = tostring(requestCounter), key = key, text = text, from = fromLang, to = toLang,
        priority = priority, callbacks = { wrapped }, timestamp = GetTime(),
    })
    if not ok and reason == "dll_error" and callback then callback(nil, err) end
    return ok, reason
end

-- Translate a message the player is sending. Goes to the front of the line.
-- The callback always runs, also on failure.
function API.TranslateOutgoing(text, callback)
    local function fail(reason)
        if callback then callback(nil, reason) end
        return false, reason
    end
    if not API.IsAvailable() then return fail("DLL not available") end
    if not text or text == "" then return fail("Empty text") end
    if API.GetRateLimitInfo() then return fail("server not answering, paused") end

    requestCounter = requestCounter + 1
    local ok, reason, err = Submit({
        id = "out_" .. tostring(requestCounter), text = text,
        from = WoWTranslateDB and WoWTranslateDB.outgoingFromLang or "en",
        to = WoWTranslateDB and WoWTranslateDB.outgoingToLang or "zh",
        priority = "HIGH", callbacks = { callback }, timestamp = GetTime(),
    })
    if not ok then return fail(err or reason) end
    return ok, reason
end

-- ============================================================================
-- THE BETTER MODEL (see server/wt_server.py for the format)
-- ============================================================================
local MARK = "#wt1"
local MODEL_CHECK_INTERVAL = 300     -- seconds until a server without it is asked again
local hasModel, modelAsking = false, false
local modelChecked = nil

-- Does the server have the model? Answers from what is known and, when that is
-- old, asks in the background. `now` asks in any case.
function API.HasModel(now)
    if hasModel and not now then return true end
    if modelAsking or not API.IsAvailable() or API.GetRateLimitInfo() then return hasModel end
    if not now and modelChecked and GetTime() - modelChecked < MODEL_CHECK_INTERVAL then return hasModel end
    modelAsking, modelChecked = true, GetTime()
    requestCounter = requestCounter + 1
    local ok = Submit({
        id = "model_" .. tostring(requestCounter), text = MARK .. "?", from = "zh", to = "en",
        priority = "NORMAL", timestamp = GetTime(),
        callbacks = { function(answer)
            modelAsking = false
            -- plain LibreTranslate "translates" the question, so only this counts
            hasModel = answer == MARK .. " ok"
        end },
    })
    if not ok then modelAsking = false end
    return hasModel
end

-- Chinese to English with the model: the whole sentence, and the addon's words
-- in it as { chinese, english }. callback(text, err, useOther): useOther is true
-- when the model cannot do this line and it should be sent the usual way.
function API.TranslateWithModel(sentence, words, callback, priority, scopeId)
    local lines = { MARK, (string.gsub(sentence, "[\r\n]+", " ")) }
    for i = 1, table.getn(words) do table.insert(lines, words[i][1] .. "=" .. words[i][2]) end
    return API.Translate(table.concat(lines, "\n"), function(answer, err)
        if not answer then callback(nil, err) return end
        local _, _, text = string.find(answer, "^" .. MARK .. " = (.+)$")
        if text then
            -- signs the game's font may lack
            text = string.gsub(text, "%s*\226\128\148%s*", " - ")
            text = string.gsub(text, "\226\128[\152\153]", "'")
            text = string.gsub(text, "\226\128[\156\157]", '"')
            text = string.gsub(text, "\226\128\166", "...")
            callback(text)
            return
        end
        -- "no" is about this line only; anything else: the model is gone
        if answer ~= MARK .. " no" then hasModel, modelChecked = false, GetTime() end
        callback(nil, nil, true)
    end, "zh", priority, scopeId)
end

-- ============================================================================
-- POLLING
-- ============================================================================
local CONTRACTIONS = { t = true, s = true, re = true, ve = true, ll = true, d = true, m = true }

local function CleanTranslation(text)
    text = string.gsub(text, "[\r\n]+", " ")
    -- "doesn' t" -> "doesn't"
    text = string.gsub(text, "(%a)'%s+(%a+)", function(a, b)
        if CONTRACTIONS[string.lower(b)] then return a .. "'" .. b end
        return a .. "' " .. b
    end)
    -- the server decorates short texts like a subtitle: "♪ Spring wind ♪"
    text = string.gsub(text, "%s*\226\153\170%s*", " ")
    text = string.gsub(string.gsub(text, "^ ", ""), " $", "")
    -- a single | would start a WoW color/link code
    text = string.gsub(text, "|+", "||")
    return text
end

local function FailAll(reason)
    local list = {}
    for _, req in pairs(active) do table.insert(list, req) end
    for i = 1, table.getn(waiting) do table.insert(list, waiting[i]) end
    active, activeCount, waiting, byKey = {}, 0, {}, {}
    for i = 1, table.getn(list) do RunCallbacks(list[i], nil, reason) end
end

local function PollResults()
    for _ = 1, MAX_ACTIVE do
        local success, result = pcall(UnitXP, "WoWTranslate", "poll")
        if not success then
            dllAvailable, serverConfigured = false, false
            FailAll("DLL not available")
            return
        end
        if not result or result == "" then break end

        local req = active[JsonGetString(result, "id") or ""]
        if req then
            local translation = JsonGetString(result, "translation")
            local err = JsonGetString(result, "error")
            Forget(req)
            if err == "" then err = nil end
            -- the server's stock answer for short names it does not know
            if translation == "Zenium" then translation = nil end
            if not err and (not translation or translation == "") then
                -- the server works, it just has no translation for this one
                NoteSuccess()
                RunCallbacks(req, nil, "empty answer")
            elseif err then
                lastError = err
                NoteFailure(err)
                RunCallbacks(req, nil, err)
            else
                NoteSuccess()
                RunCallbacks(req, CleanTranslation(translation), nil)
            end
        end
    end
end

local function DropTimedOut()
    local now = GetTime()
    local old = nil
    for _, req in pairs(active) do
        if now - req.timestamp > REQUEST_TIMEOUT then
            old = old or {}
            table.insert(old, req)
        end
    end
    for i = 1, table.getn(waiting) do
        if now - waiting[i].timestamp > REQUEST_TIMEOUT then
            old = old or {}
            table.insert(old, waiting[i])
        end
    end
    if not old then return end
    for i = 1, table.getn(old) do Forget(old[i]) end
    failuresInARow = failuresInARow + 1
    if failuresInARow >= BACKOFF_TRIGGER then Pause() end
    for i = 1, table.getn(old) do RunCallbacks(old[i], nil, "Request timed out") end
end

local pollFrame = nil
local pollActive = false
local pollElapsed = 0

local function PollOnUpdate()
    pollElapsed = pollElapsed + arg1
    if pollElapsed < POLL_INTERVAL then return end
    pollElapsed = 0
    PollResults()
    DropTimedOut()
    SendWaiting()
    if activeCount == 0 and table.getn(waiting) == 0 then API.StopPolling() end
end

function API.StartPolling()
    if pollActive then return end
    if not pollFrame then pollFrame = CreateFrame("Frame") end
    pollElapsed = 0
    pollActive = true
    pollFrame:SetScript("OnUpdate", PollOnUpdate)
end

function API.StopPolling()
    if pollFrame and pollActive then pollFrame:SetScript("OnUpdate", nil) end
    pollActive = false
end

local healthFrame = CreateFrame("Frame")
local healthElapsed = 0
healthFrame:SetScript("OnUpdate", function()
    healthElapsed = healthElapsed + arg1
    if healthElapsed >= HEALTH_CHECK_INTERVAL then
        healthElapsed = 0
        API.CheckDLL()
    end
end)

-- ============================================================================
-- RECOVERY / DEBUG
-- ============================================================================
function API.GetPendingCount()
    return activeCount + table.getn(waiting)
end

-- /wt reset: give up on everything that is running and set the server again.
function API.ClearPending()
    serverConfigured = false
    hasModel, modelAsking, modelChecked = false, false, nil
    FailAll("Cleared by reset")
    API.StopPolling()
end

function API.GetPendingRequests()
    local info = {}
    local now = GetTime()
    for id, req in pairs(active) do
        table.insert(info, { id = id, text = req.text, age = now - req.timestamp })
    end
    for i = 1, table.getn(waiting) do
        table.insert(info, { id = waiting[i].id, text = waiting[i].text, age = now - waiting[i].timestamp })
    end
    return info
end
