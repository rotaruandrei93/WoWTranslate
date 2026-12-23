-- WoWTranslate.lua
-- Main addon file: chat hooks, display, and coordination (WoW 1.12, Lua 5.0)
--
-- Two code bases meet here: the fixed-server LibreTranslate build with the
-- wrynnpost glossary, names, phrase fixes and auto-detect, and the WoWTranslate
-- fork by belthazor / WoWTranslateTeam (multi-language detection, name/guild/
-- nameplate/group finder translation, per-channel rules, hub API). See README.

-- ============================================================================
-- SAVED VARIABLES (initialized on load)
-- ============================================================================
WoWTranslateDB = WoWTranslateDB or {}
WoWTranslateDebugLog = WoWTranslateDebugLog or {}

-- ============================================================================
-- LOCAL STATE
-- ============================================================================
local DEBUG_MODE = false
local addonLoaded = false
local originalAddMessage = nil
local playerIsAFK = false
local chatClassByName = {} -- session cache populated from ClassicAPI GetCurrentChatGUID() + GetPlayerInfoByGUID()
local function IsPlayerAFK()
    if type(IsChatAFK) == "function" then
        return IsChatAFK() and true or false
    end
    return playerIsAFK
end
-- Outgoing translation state
local outgoingQueue = {}
local outgoingCounter = 0
local originalSendChatMessage = SendChatMessage

-- Waiters for in-flight player/guild name translations (rawName -> { callbacks = {} })
local pendingNameTranslations = {}

-- Forward references
local wtNameplateScanStart = nil
local InitializeSettings = nil

-- Pre-translated prefixes for outgoing messages (zero API cost)
local TRANSLATED_PREFIXES = {
    zh = "[由WoWTranslate翻译]",
    en = "[Translated by WoWTranslate]",
    ko = "[WoWTranslate 번역]",
    ja = "[WoWTranslate翻訳]",
    ru = "[Переведено WoWTranslate]",
    de = "[Übersetzt von WoWTranslate]",
    fr = "[Traduit par WoWTranslate]",
    es = "[Traducido por WoWTranslate]",
    pt = "[Traduzido por WoWTranslate]",
}
local DEFAULT_PREFIX = "[Translated by WoWTranslate]"

local EVENT_TO_CHANNEL = {
    CHAT_MSG_SAY = "SAY",
    CHAT_MSG_YELL = "YELL",
    CHAT_MSG_WHISPER = "WHISPER",
    CHAT_MSG_PARTY = "PARTY",
    CHAT_MSG_GUILD = "GUILD",
    CHAT_MSG_OFFICER = "GUILD",
    CHAT_MSG_RAID = "RAID",
    CHAT_MSG_RAID_LEADER = "RAID",
    CHAT_MSG_RAID_WARNING = "RAID",
    CHAT_MSG_BATTLEGROUND = "BATTLEGROUND",
    CHAT_MSG_BATTLEGROUND_LEADER = "BATTLEGROUND",
    CHAT_MSG_CHANNEL = "CHANNEL",
    CHAT_MSG_HARDCORE = "HARDCORE",
}

-- Events to skip translation for (system msgs, emotes, NPC speech, notifications)
-- Only these specific events are skipped; unknown events (like WHISPER_INFORM) still translate
local SYSTEM_EVENTS = {
    CHAT_MSG_SYSTEM = true,
    CHAT_MSG_EMOTE = true,
    CHAT_MSG_TEXT_EMOTE = true,
    CHAT_MSG_MONSTER_SAY = true,
    CHAT_MSG_MONSTER_YELL = true,
    CHAT_MSG_MONSTER_EMOTE = true,
    CHAT_MSG_MONSTER_WHISPER = true,
    CHAT_MSG_CHANNEL_JOIN = true,
    CHAT_MSG_CHANNEL_LEAVE = true,
    CHAT_MSG_LOOT = true,
    CHAT_MSG_MONEY = true,
    CHAT_MSG_OPENING = true,
    CHAT_MSG_SKILL = true,
    CHAT_MSG_COMBAT_HONOR_GAIN = true,
    CHAT_MSG_COMBAT_XP_GAIN = true,
    CHAT_MSG_COMBAT_MISC_INFO = true,
}

local defaults = {
    enabled = true,
    debugMode = false,
    -- Outgoing: off by default. Say/Yell/Whisper are where you meet players of
    -- another language; group channels are usually your own people.
    outgoingEnabled = false,
    outgoingChannels = {
        WHISPER = true, SAY = true, YELL = true,
        PARTY = false, GUILD = false, RAID = false, BATTLEGROUND = false,
        CHANNEL = false, HARDCORE = false, ENGLISH = false,
    },
    incomingChannels = {
        WHISPER = true, SAY = true, YELL = true,
        PARTY = false, GUILD = false, RAID = false, BATTLEGROUND = false,
        CHANNEL = false, HARDCORE = false, ENGLISH = false,
    },
    customChannels = {},             -- per-channel rules, see WoWTranslate_SetCustomChannel
    outgoingPrefix = "[Translated by WoWTranslate]",
    outgoingPrefixEnabled = true,
    incomingPrefix = "[WT]",         -- only shown to you
    incomingTagColor = "00FFFF",
    disableWhileAfk = true,
    translateSystemMessages = false, -- system messages, emotes, NPC speech
    enabledSourceLangs = { zh = true, ja = true, ko = true, ru = true, en = false },
    incomingToLang = "en",
    outgoingFromLang = "en",
    outgoingToLang = "zh",
    autoDetect = false,              -- /wt auto: other foreign languages too
    fixes = {},                      -- /wt fix, /wt skip: phrase -> English or "!skip"
    translationColor = "",           -- RRGGBB of the translated text; empty = chat colour
    translationColorFollow = false,
    replaceMode = true,              -- true: translation replaces the line; false: extra line below
    translateGroupFinder = false,
    translatePlayerNames = false,
    translateGuildNames = false,
    translateNameplates = false,
    outgoingButtonPos = { x = 100, y = 100 },
    showOutgoingButton = false,      -- the minimap button does the same
    playerNameClassColor = true,
    nameplateGuildOOC = false,
    nameplateHideHealthOOC = false,
}

-- ============================================================================
-- LUA 5.0 COMPATIBILITY
-- ============================================================================
local function strsplit(delimiter, text, limit)
    if not text then return nil end
    if not delimiter or delimiter == "" then return text end

    local result = {}
    local count = 0
    local start = 1
    local delimStart, delimEnd = string.find(text, delimiter, start, true)

    while delimStart do
        count = count + 1
        if limit and count >= limit then
            break
        end
        table.insert(result, string.sub(text, start, delimStart - 1))
        start = delimEnd + 1
        delimStart, delimEnd = string.find(text, delimiter, start, true)
    end

    table.insert(result, string.sub(text, start))
    return unpack(result)
end

-- ============================================================================
-- DEBUG LOGGING
-- ============================================================================
local function DebugLog(a1, a2, a3, a4, a5)
    if not DEBUG_MODE then return end

    local msg = ""
    if a1 then msg = msg .. tostring(a1) .. " " end
    if a2 then msg = msg .. tostring(a2) .. " " end
    if a3 then msg = msg .. tostring(a3) .. " " end
    if a4 then msg = msg .. tostring(a4) .. " " end
    if a5 then msg = msg .. tostring(a5) .. " " end

    local timestamp = string.format("%.1f", GetTime())
    local logEntry = "[" .. timestamp .. "] " .. msg

    if originalAddMessage then
        originalAddMessage(DEFAULT_CHAT_FRAME, "|cFFFFFF00[WT-DEBUG] " .. msg .. "|r")
    end

    table.insert(WoWTranslateDebugLog, logEntry)

    while table.getn(WoWTranslateDebugLog) > 500 do
        table.remove(WoWTranslateDebugLog, 1)
    end
end

-- Let the other modules (cache, item names) write to the same debug log.
WoWTranslate_Trace = DebugLog

-- ============================================================================
-- SOURCE LANGUAGE CHARACTER DETECTION
-- ============================================================================
-- Detects if text contains characters from the configured source language
-- Supports: zh (Chinese), ja (Japanese), ko (Korean), ru (Russian)
-- For Latin-based languages (en, de, fr, es, pt): detects non-ASCII characters

local function ContainsLanguageChars(text, lang)
    if not text then return false end

    -- English: pure ASCII text with >= 4 alpha characters.
    -- Any non-ASCII byte (>= 128) means the text contains CJK/Russian/etc., so it is
    -- NOT purely English. Without this guard, Chinese messages that mix in WoW
    -- abbreviations like "MC DPS LFG" (4+ Latin chars) would falsely be detected
    -- as "already English" and skip outgoing translation.
    if lang == "en" then
        local count = 0
        for i = 1, string.len(text) do
            local b = string.byte(text, i)
            if b >= 128 then
                return false  -- non-ASCII character: not a pure English message
            elseif (b >= 65 and b <= 90) or (b >= 97 and b <= 122) then
                count = count + 1
            end
        end
        return count >= 4
    end

    for i = 1, string.len(text) do
        local byte = string.byte(text, i)

        if lang == "zh" then
            -- Chinese: CJK Unified Ideographs (U+4E00-U+9FFF)
            -- UTF-8: bytes 228-233 as first byte
            if byte >= 228 and byte <= 233 then
                return true
            end
        elseif lang == "ja" then
            -- Japanese: Hiragana, Katakana, and CJK
            -- Hiragana/Katakana: U+3040-U+30FF (UTF-8: 227 as first byte)
            -- CJK: same as Chinese
            if byte == 227 or (byte >= 228 and byte <= 233) then
                return true
            end
        elseif lang == "ko" then
            -- Korean: Hangul syllables U+AC00-U+D7AF
            -- UTF-8: bytes 234-237 as first byte (covers Hangul range)
            if byte >= 234 and byte <= 237 then
                return true
            end
        elseif lang == "ru" then
            -- Russian: Cyrillic U+0400-U+04FF
            -- UTF-8: bytes 208-209 as first byte
            if byte == 208 or byte == 209 then
                return true
            end
        else
            -- Latin-based languages (en, de, fr, es, pt)
            -- Detect extended ASCII / accented characters (UTF-8 multi-byte)
            -- Any byte >= 128 indicates non-ASCII (potential accented chars)
            if byte >= 192 and byte <= 223 then
                -- 2-byte UTF-8 sequence start (covers Latin Extended, etc.)
                return true
            end
        end
    end
    return false
end

-- Check if text contains outgoing target language (to prevent double-translation)
local function ContainsOutgoingTargetLanguage(text)
    if not text then return false end
    local targetLang = WoWTranslateDB and WoWTranslateDB.outgoingToLang or "zh"
    return ContainsLanguageChars(text, targetLang)
end

local SLANG_UNIT_SUFFIXES = {
    ["\231\186\167"] = true, -- 级 (level)
    ["\231\130\185"] = true, -- 点 (point / o'clock)
    ["\233\135\145"] = true, -- 金 (gold)
    ["\233\147\182"] = true, -- 银 (silver)
    ["\233\147\156"] = true, -- 铜 (copper)
    ["\228\184\170"] = true, -- 个 (count)
    ["\229\136\134"] = true, -- 分 (minute / DKP point)
    ["\231\160\129"] = true, -- 码 (yard)
    ["\229\143\183"] = true, -- 号 (number / boss #)
    ["\231\167\146"] = true, -- 秒 (second)
    ["\229\177\130"] = true, -- 层 (stack / floor)
    ["\231\187\132"] = true, -- 组 (stack of items)
    ["\229\143\145"] = true, -- 发 (arrows / bullets)
    ["\228\187\182"] = true, -- 件 (pieces of gear)
    ["\230\138\138"] = true, -- 把 (runs / weapons)
    ["\230\172\161"] = true, -- 次 (times / attempts)
    ["\228\186\186"] = true, -- 人 (players / people)
}

local function IsSlangBoundaryBlocked(b)
    if not b then return false end
    -- ASCII alphanumeric or URL/number/fraction/time punctuation (/, ., :)
    if (b >= 48 and b <= 57) or (b >= 65 and b <= 90) or (b >= 97 and b <= 122) then
        return true
    end
    return b == 47 or b == 46 or b == 58
end

-- Context-safe numeric slang replacement (protects http://ph.wt/N, coordinates, levels, times, rolls)
local function ReplaceSlangNumber(s, numStr, repl, strictCounterGuard, unitGuard)
    local nlen = string.len(numStr)
    local slen = string.len(s)
    if slen < nlen then return s end
    local parts = nil
    local lastEnd = 0
    local pos = 1
    while pos <= slen do
        local startPos, endPos = string.find(s, numStr, pos, true)
        if not startPos then break end
        local bBefore = startPos > 1 and string.byte(s, startPos - 1) or nil
        local bAfter  = endPos < slen and string.byte(s, endPos + 1) or nil
        local ok = true

        if IsSlangBoundaryBlocked(bBefore) or IsSlangBoundaryBlocked(bAfter) or bAfter == 37 then
            ok = false
        elseif strictCounterGuard then
            -- Block coordinates like (45,88) or (88,45) and any CJK ideograph counter right after (11点, 11级, 88点, 88银)
            if bBefore == 44 or bAfter == 44 or bAfter == 41 then
                ok = false
            elseif bAfter and bAfter >= 228 and bAfter <= 233 then
                ok = false
            end
        elseif unitGuard and bAfter and bAfter >= 228 and bAfter <= 233 then
            local nextChar = string.sub(s, endPos + 1, endPos + 3)
            if SLANG_UNIT_SUFFIXES[nextChar] then
                ok = false
            end
        end

        if ok then
            if not parts then parts = {} end
            if startPos > lastEnd + 1 then
                table.insert(parts, string.sub(s, lastEnd + 1, startPos - 1))
            end
            table.insert(parts, repl)
            lastEnd = endPos
        end
        pos = endPos + 1
    end
    if not parts then return s end
    if lastEnd < slen then
        table.insert(parts, string.sub(s, lastEnd + 1))
    end
    return table.concat(parts, "")
end

local ROLE_SLOT_EN = { T = " Tank", t = " Tank", H = " Healer", h = " Healer", N = " Healer", n = " Healer", D = " DPS", d = " DPS" }

local function ReplaceRoleSlotEN(a, b, tail)
    local na, nb = tonumber(a), tonumber(b)
    if na and nb and na >= 1 and nb >= 1 and (na + nb) <= 40 then
        if tail and tail ~= "" then
            if ROLE_SLOT_EN[tail] then
                return na .. "/" .. (na + nb) .. " (need " .. nb .. ROLE_SLOT_EN[tail] .. ")"
            end
            return na .. "/" .. (na + nb) .. " (need " .. nb .. ") " .. tail
        end
        return na .. "/" .. (na + nb) .. " (need " .. nb .. ")"
    end
    return a .. "=" .. b .. (tail or "")
end

local function ReplaceRaidSizeEN(numStr)
    local n = tonumber(numStr)
    if n and n >= 5 and n <= 40 then
        return numStr .. "-man"
    end
    return numStr .. "\228\186\186"
end

-- ----------------------------------------------------------------------------
-- WoW-CN shorthand the glossary cannot list entry by entry. Two steps, because
-- the glossary must see its own entries ("4=1T", "10人本", "666了") untouched:
--   PreprocessIncoming        whole message, before the glossary
--   WoWTranslate_PreprocessPiece   what is left between glossary terms
-- ----------------------------------------------------------------------------

-- Full-width letters, digits, + = and the wide space ("ＤＺ", "３＝２") to ASCII.
-- Full-width punctuation is left to the glossary.
local function NormalizeFullWidthASCII(text)
    if string.find(text, "\227\128\128", 1, true) then
        text = string.gsub(text, "\227\128\128", " ")
    end
    if string.find(text, "\239\188", 1, true) then
        text = string.gsub(text, "\239\188([\129-\191])", function(c)
            local ascii = string.char(string.byte(c) - 96)
            if string.find(ascii, "^[%w%+=]$") then return ascii end
            return "\239\188" .. c
        end)
    end
    if string.find(text, "\239\189", 1, true) then
        text = string.gsub(text, "\239\189([\129-\154])", function(c)
            return string.char(string.byte(c) - 32)
        end)
    end
    return text
end

-- A number in a trade line is a price or an amount, not slang.
local TRADE_MARKS = { "出", "收", "卖", "买", "金", "银", "http://ph.wt/", "WTS", "WTB", "wts", "wtb" }
local function LooksLikeTrade(text)
    for i = 1, table.getn(TRADE_MARKS) do
        if string.find(text, TRADE_MARKS[i], 1, true) then return true end
    end
    return false
end

-- Enchant price lists: "15敏捷90G" -> "+15 Agility 90G". Done before the
-- glossary, which would cut "15敏捷" into its entry "15敏" and a stray 捷.
local ENCHANT_STATS = {
    { "力量", "Strength" },
    { "敏捷", "Agility" },
    { "耐力", "Stamina" },
    { "智力", "Intellect" },
    { "精神", "Spirit" },
    { "法伤", "Spell Power" },
    { "火抗", "Fire Resist" },
    { "火炕", "Fire Resist" },
    { "冰抗", "Frost Resist" },
    { "暗抗", "Shadow Resist" },
    { "奥抗", "Arcane Resist" },
    { "自然抗", "Nature Resist" },
    { "火伤", "Fire Damage" },
    { "冰伤", "Frost Damage" },
    { "暗伤", "Shadow Damage" },
    { "奥伤", "Arcane Damage" },
    { "自然伤", "Nature Damage" },
    { "护甲", "Armor" },
    { "法力", "Mana" },
    { "生命", "Health" },
}
local function ReplaceEnchantStats(text)
    if not string.find(text, "%d") then return text end
    text = string.gsub(text, "治療", "治疗")
    for i = 1, table.getn(ENCHANT_STATS) do
        local cn, en = ENCHANT_STATS[i][1], ENCHANT_STATS[i][2]
        if string.find(text, cn, 1, true) then
            text = string.gsub(text, "%+?(%d+)" .. cn, "+%1 " .. en .. " ")
        end
    end
    -- "24治疗" is healing power, "2治疗" is two healers
    text = string.gsub(text, "%+?(%d%d+)治疗", function(n)
        if tonumber(n) >= 12 then return "+" .. n .. " Healing Power " end
        return n .. "治疗"      -- Lua 5.0 deletes the match when nil is returned
    end)
    -- only with a price behind it: "100血" can also be "at 100% health"
    text = string.gsub(text, "(%d+)血(%d+[Gg])", "+%1 Health %2")
    text = string.gsub(text, "(%d%d+)法(%d+[Gg])", "+%1 Mana %2")
    return text
end

-- keepNumbers: Chinese numbers stay as they are (the better model reads them)
local function PreprocessIncoming(text, keepNumbers)
    if not text then return text end
    text = NormalizeFullWidthASCII(text)
    -- decoration spam: "+++++", "~~~~", "===2"
    text = string.gsub(text, "%+%+%++", "++")
    text = string.gsub(text, "~~~+", "~")
    text = string.gsub(text, "==+([1-9])", "=%1")
    -- soft-reserve bonus: "XY+2", "XY加4" -> "SR+2"
    text = string.gsub(text, "[Xx][Yy]%+%s*(%d+)", "SR+%1")
    text = string.gsub(text, "[Xx][Yy]\229\138\160%s*(%d+)", "SR+%1")
    if not LooksLikeTrade(text) then
        text = ReplaceSlangNumber(text, "110", "patrol", false, true)
        text = ReplaceSlangNumber(text, "999", "res me", false, true)
        text = ReplaceSlangNumber(text, "11", "yes", true, false)
    end
    if not keepNumbers then text = WoWTranslate_ChineseNumbers(text) end
    text = ReplaceEnchantStats(text)
    -- 密 alone, or in front of a player name, is "whisper"
    if string.find(text, "^\229\175\134[%. !?]*$") then return "whisper" end
    local _, _, pname = string.find(text, "^\229\175\134%s*(%a[%a%d]+)$")
    if pname then return "whisper " .. pname end
    return text
end

-- "9力60" -> "+9 Strength 60": an enchant and its price
local STATS = { { "力", "Strength" }, { "敏", "Agility" }, { "耐", "Stamina" }, { "智", "Intellect" }, { "精", "Spirit" } }

function WoWTranslate_PreprocessPiece(text)
    if not string.find(text, "%d") and not string.find(text, "=", 1, true) then return text end
    for i = 1, table.getn(STATS) do
        local cn, en = STATS[i][1], " " .. STATS[i][2] .. " "
        text = string.gsub(text, "%+?(%d+)" .. cn .. "([%d%s/,])", "+%1" .. en .. "%2")
        text = string.gsub(text, "%+?(%d+)" .. cn .. "$", "+%1" .. en)
    end
    -- "来68+": gear or level asked for
    text = string.gsub(text, "来(%d+%+)", "LF %1 ")
    -- the count behind a role that was a glossary term: "奶=3"
    text = string.gsub(text, "^=([1-9])$", " (need %1)")
    text = string.gsub(text, "^=([1-9])([^%d%a])", " (need %1)%2")
    -- "10人" -> "10-man"
    text = string.gsub(text, "(%d+)\228\186\186", ReplaceRaidSizeEN)
    -- "许+4" -> "SR+4"
    text = string.gsub(text, "\232\174\184%+%s*(%d+)", "SR+%1")
    -- party slots: "4=T" -> "4/5 (need 1 Tank)", "38=2" -> "38/40 (need 2)"
    text = string.gsub(text, "(%d+)=([TtNnDdHh])([^%a])", function(a, r, tail)
        return ReplaceRoleSlotEN(a, "1", r) .. tail
    end)
    text = string.gsub(text, "(%d+)=([TtNnDdHh])$", function(a, r)
        return ReplaceRoleSlotEN(a, "1", r)
    end)
    text = string.gsub(text, "(%d+)=(%d+)([%a]*)", ReplaceRoleSlotEN)
    text = string.gsub(text, "(%d+)\231\173\137(%d+)([%a]*)", ReplaceRoleSlotEN)
    text = string.gsub(text, "([^%d=])=([1-9])([^%d%a])", "%1 (need %2)%3")
    text = string.gsub(text, "([^%d=])=([1-9])$", "%1 (need %2)")
    -- currency: 50G -> 50g, 30Y -> 30s
    text = string.gsub(text, "(%d+)G([^%a])", "%1g%2")
    text = string.gsub(text, "(%d+)G$", "%1g")
    text = string.gsub(text, "(%d+)Y([^%a])", "%1s%2")
    text = string.gsub(text, "(%d+)Y$", "%1s")
    return text
end

-- English currency notation -> CN server notation: "10g 50s" -> "10G 50Y".
-- Seconds alone ("3s cd") are left alone.
local function PreprocessOutgoing(text)
    if not text then return text end
    text = string.gsub(text, "(%d+g%s*)(%d+)s([^%a])", "%1%2Y%3")
    text = string.gsub(text, "(%d+g%s*)(%d+)s$", "%1%2Y")
    text = string.gsub(text, "(%d+)g([^%a])", "%1G%2")
    text = string.gsub(text, "(%d+)g$", "%1G")
    return text
end

-- Which supported language a text is written in, whether or not the player has
-- it ticked: "zh", "ja", "ko", "ru", "en" (4+ ASCII letters) or nil.
local function DetectScript(text)
    if not text then return nil end
    local kana, han, korean, russian, ascii, other = 0, 0, 0, false, 0, false
    for i = 1, string.len(text) do
        local b = string.byte(text, i)
        if b >= 234 and b <= 237 then korean = korean + 1
        elseif b == 227 then
            -- E3 80 is CJK punctuation and says nothing about the language
            local nb = string.byte(text, i + 1) or 0
            if nb >= 129 and nb <= 131 then kana = kana + 1
            elseif nb >= 144 then han = han + 1
            elseif nb == 133 then korean = korean + 1
            elseif nb == 132 and (string.byte(text, i + 2) or 0) >= 176 then korean = korean + 1
            end
        elseif b >= 228 and b <= 233 then han = han + 1
        elseif b == 208 or b == 209 then russian = true
        elseif (b >= 65 and b <= 90) or (b >= 97 and b <= 122) then ascii = ascii + 1
        elseif b >= 192 then other = true
        end
    end
    if korean > 0 and korean >= han then return "ko" end
    -- Chinese players write the odd "の" for decoration; Japanese has many kana
    if kana > 0 and (han == 0 or (kana >= 2 and kana * 2 >= han)) then return "ja" end
    if han > 0 then return "zh" end
    if russian then return "ru" end
    if ascii >= 4 and not other then return "en" end
    return nil
end

-- The same, but only for the languages ticked in the settings.
local function DetectSourceLanguage(text)
    local lang = DetectScript(text)
    if not lang then return nil end
    local enabled = WoWTranslateDB and WoWTranslateDB.enabledSourceLangs
    if enabled and not enabled[lang] then return nil end
    return lang
end

-- ============================================================================
-- AUTO-DETECT (optional, /wt auto on)
-- ============================================================================
-- Ported from the wrynnpost Discord bot. Also translates foreign messages that
-- have no script of their own ("hola chicos", "bonjour") and decides what NOT to
-- send: lines that are already English, chat slang ("gg wp"), a single unknown
-- word, emoji codes, and the lines our own EPGP addon posts. The source language
-- is sent to the server as "auto".

-- Links and our own placeholders are not words somebody typed.
local function TextForDetection(text)
    text = string.gsub(text or "", "|c%x%x%x%x%x%x%x%x", "")
    text = string.gsub(text, "|H.-|h%[.-%]|h", " ")
    text = string.gsub(text, "|r", "")
    text = string.gsub(text, "http://[%w%.]+/%d+", " ")
    return text
end

local function AutoDetectWants(t)
    if not string.find(t, "[%a\128-\255]") then return false end
    local F, S = WoWTranslate_Fixes, WoWTranslate_Slang
    if F.Lookup(t) then return true end       -- a known phrase: always handled
    if F.OnlyEmojiCodes(t) or F.IsLoneWord(t) then return false end
    if S.IsBareChatWord(t) or S.OnlyChatSlang(t) or S.LooksPlainEnglish(t) then return false end
    return true
end

-- ============================================================================
-- HYPERLINK LOCALIZATION
-- ============================================================================
-- Links get their English name from the client's own item cache, the names seen
-- in earlier sessions or the built-in item table (WoWTranslate_ItemNames.lua).

-- Never call GameTooltip:SetHyperlink() for an item the client does not know:
-- that is a known hard crash of the 1.12 client (worse with custom item IDs).
-- ClassicAPI has a safe way to ask the server; without it the item just keeps
-- its original link text.
local function TriggerItemCache(itemId)
    if C_Item and type(C_Item.RequestLoadItemDataByID) == "function" then
        pcall(C_Item.RequestLoadItemDataByID, itemId)
    end
end

-- Parse a hyperlink to extract its components
-- Returns: linkType, linkData, displayText, colorCode (or nils if parse fails)
local function ParseHyperlink(link)
    local colorCode = nil
    local linkType = nil
    local linkData = nil
    local displayText = nil

    -- Check for colored link: |cFFRRGGBB|H...
    local colorStart = string.find(link, "^|c........")
    if colorStart then
        colorCode = string.sub(link, 3, 10)  -- Extract FFRRGGBB
    end

    -- Find |H to start of link data
    local hStart, hEnd = string.find(link, "|H")
    if not hStart then return nil end

    -- Find |h[ to find end of link data and start of display text
    local displayStart, displayStartEnd = string.find(link, "|h%[", hEnd)
    if not displayStart then return nil end

    -- Extract type:data between |H and |h[
    local typeData = string.sub(link, hEnd + 1, displayStart - 1)

    -- Split type:data by first colon
    local colonPos = string.find(typeData, ":")
    if colonPos then
        linkType = string.sub(typeData, 1, colonPos - 1)
        linkData = string.sub(typeData, colonPos + 1)
    else
        linkType = typeData
        linkData = ""
    end

    -- Find ]|h to get display text
    local displayEnd = string.find(link, "%]|h", displayStartEnd)
    if not displayEnd then return nil end

    displayText = string.sub(link, displayStartEnd + 1, displayEnd - 1)

    return linkType, linkData, displayText, colorCode
end

-- Extract item ID from link data (format: itemId:enchantId:suffixId:uniqueId)
local function GetItemIdFromLinkData(linkData)
    local colonPos = string.find(linkData, ":")
    if colonPos then
        return tonumber(string.sub(linkData, 1, colonPos - 1))
    else
        return tonumber(linkData)
    end
end

-- Extract quest ID from link data (format: questId:questLevel)
local function GetQuestIdFromLinkData(linkData)
    local colonPos = string.find(linkData, ":")
    if colonPos then
        return tonumber(string.sub(linkData, 1, colonPos - 1))
    else
        return tonumber(linkData)
    end
end

-- Get English quest name from pfQuest database or ClassicAPI C_QuestLog.
-- Returns nil if not found (and queues a server fetch via RequestLoadQuestByID when available).
local function GetEnglishQuestName(questId)
    if pfDB and pfDB["quests"] then
        -- Try custom quests first (more specific)
        local customQuests = pfDB["quests"]["enUS-turtle"]
        if customQuests and customQuests[questId] then
            local entry = customQuests[questId]
            if type(entry) == "table" and entry["T"] then
                return entry["T"]
            end
            -- "_" means deleted, fall through to vanilla
        end

        -- Try vanilla quests
        local vanillaQuests = pfDB["quests"]["enUS"]
        if vanillaQuests and vanillaQuests[questId] then
            local entry = vanillaQuests[questId]
            if type(entry) == "table" and entry["T"] then
                return entry["T"]
            end
        end
    end

    if CLASSIC_API_VERSION and C_QuestLog and type(C_QuestLog.GetTitleForQuestID) == "function" then
        local title = C_QuestLog.GetTitleForQuestID(questId)
        if title and title ~= "" then
            return title
        end
        if type(C_QuestLog.RequestLoadQuestByID) == "function" then
            C_QuestLog.RequestLoadQuestByID(questId)
        end
    end

    return nil
end

-- Localize a hyperlink by replacing the display text with the English name
-- Currently supports: items (via GetItemInfo)
-- Falls back to original if localization not available
local function LocalizeHyperlink(link)
    DebugLog("LocalizeHyperlink called:", string.sub(link, 1, 40))

    local linkType, linkData, displayText, colorCode = ParseHyperlink(link)

    if not linkType then
        DebugLog("  Parse failed, returning original")
        return link  -- Couldn't parse, return original
    end

    DebugLog("  Parsed:", linkType, linkData and string.sub(linkData, 1, 20) or "nil")

    if linkType == "item" then
        local itemId = GetItemIdFromLinkData(linkData)
        DebugLog("  Item ID:", itemId)
        if itemId then
            -- GetItemInfo returns: name, link, quality, iLevel, ...
            local itemName = WoWTranslate_GetItemName(itemId)
            DebugLog("  GetItemInfo returned:", itemName or "nil")

            if itemName then
                -- Always rebuild the link manually to ensure correct structure
                -- Use original color code from the Chinese link, just replace the name
                local result
                if colorCode then
                    result = "|c" .. colorCode .. "|H" .. linkType .. ":" .. linkData .. "|h[" .. itemName .. "]|h|r"
                else
                    result = "|H" .. linkType .. ":" .. linkData .. "|h[" .. itemName .. "]|h"
                end
                DebugLog("  Rebuilt link with English name")
                return result
            else
                TriggerItemCache(itemId)
            end
        end
    elseif linkType == "quest" then
        local questId = GetQuestIdFromLinkData(linkData)
        DebugLog("  Quest ID:", questId)
        if questId then
            local questName = GetEnglishQuestName(questId)
            DebugLog("  GetEnglishQuestName returned:", questName or "nil")

            if questName then
                local result
                if colorCode then
                    result = "|c" .. colorCode .. "|H" .. linkType .. ":" .. linkData .. "|h[" .. questName .. "]|h|r"
                else
                    result = "|H" .. linkType .. ":" .. linkData .. "|h[" .. questName .. "]|h"
                end
                DebugLog("  Rebuilt quest link with English name")
                return result
            end
        end
    elseif linkType == "spell" or linkType == "enchant" then
        if CLASSIC_API_VERSION and C_Spell and type(C_Spell.GetSpellName) == "function" then
            local spellId = GetItemIdFromLinkData(linkData)
            if spellId then
                local spellName = C_Spell.GetSpellName(spellId)
                if spellName and spellName ~= "" then
                    local result
                    if colorCode then
                        result = "|c" .. colorCode .. "|H" .. linkType .. ":" .. linkData .. "|h[" .. spellName .. "]|h|r"
                    else
                        result = "|H" .. linkType .. ":" .. linkData .. "|h[" .. spellName .. "]|h"
                    end
                    DebugLog("  Rebuilt spell/enchant link:", spellName)
                    return result
                end
            end
        end
    else
        DebugLog("  Not an item, quest, or spell link, skipping localization")
    end

    DebugLog("  No localized name, returning original")
    return link  -- No localized name found, return original
end

-- ============================================================================
-- ROBUST HYPERLINK EXTRACTION
-- ============================================================================
-- WoW 1.12 hyperlink format: |cFFRRGGBB|Htype:data|h[DisplayText]|h|r
-- Key: Extract FULL hyperlinks including color codes as single units

-- Find all hyperlinks in text, returning their positions and content
local function FindAllHyperlinks(text)
    local hyperlinks = {}
    local pos = 1

    while pos <= string.len(text) do
        -- Look for hyperlink start - either |c (colored) or |H (plain)
        local colorStart = string.find(text, "|c........|H", pos)
        local plainStart = string.find(text, "|H", pos)

        local linkStart = nil
        local hasColor = false

        -- Determine which comes first
        if colorStart and (not plainStart or colorStart <= plainStart) then
            linkStart = colorStart
            hasColor = true
        elseif plainStart then
            -- Make sure this |H isn't part of a colored link we already found
            if not colorStart or plainStart < colorStart then
                linkStart = plainStart
                hasColor = false
            end
        end

        if not linkStart then
            break
        end

        -- Find the end of the hyperlink: |h[...]|h followed by optional |r
        -- Pattern: find |h[ then find ]|h
        local displayStart = string.find(text, "|h%[", linkStart)
        if not displayStart then
            pos = linkStart + 1
        else
            -- Find closing ]|h
            local displayEnd = string.find(text, "%]|h", displayStart)
            if not displayEnd then
                pos = linkStart + 1
            else
                local linkEnd = displayEnd + 2  -- Position after ]|h

                -- Check for |r after the link
                if string.sub(text, linkEnd + 1, linkEnd + 2) == "|r" then
                    linkEnd = linkEnd + 2
                end

                -- If we have color, make sure we started from |c
                local actualStart = linkStart
                if hasColor then
                    actualStart = colorStart
                end

                local fullLink = string.sub(text, actualStart, linkEnd)

                DebugLog("Found hyperlink:", string.sub(fullLink, 1, 80))

                table.insert(hyperlinks, {
                    startPos = actualStart,
                    endPos = linkEnd,
                    content = fullLink
                })

                pos = linkEnd + 1
            end
        end
    end

    return hyperlinks
end

-- Split message into segments: text and hyperlinks
-- Returns array of {type="text"|"link", content=string}
local function SplitIntoSegments(text)
    local segments = {}
    if not text or text == "" then return segments end
    -- Fast-path: ~95% of World chat messages contain no hyperlinks; skip regex scan
    if not string.find(text, "|H", 1, true) then
        segments[1] = {type = "text", content = text}
        return segments
    end
    local hyperlinks = FindAllHyperlinks(text)

    if table.getn(hyperlinks) == 0 then
        segments[1] = {type = "text", content = text}
        return segments
    end

    local lastEnd = 0
    for _, link in ipairs(hyperlinks) do
        -- Add text before this hyperlink
        if link.startPos > lastEnd + 1 then
            local textBefore = string.sub(text, lastEnd + 1, link.startPos - 1)
            if textBefore ~= "" then
                table.insert(segments, {type = "text", content = textBefore})
            end
        end

        -- Add the hyperlink (with localized display name if available)
        table.insert(segments, {type = "link", content = LocalizeHyperlink(link.content)})
        lastEnd = link.endPos
    end

    -- Add text after last hyperlink
    if lastEnd < string.len(text) then
        local textAfter = string.sub(text, lastEnd + 1)
        if textAfter ~= "" then
            table.insert(segments, {type = "text", content = textAfter})
        end
    end

    return segments
end

-- True when a short text is nothing but known kaomoji (plus spaces/ASCII symbols).
-- Such text is detected as ja/ru/zh because of the symbols inside the kaomoji, but there
-- is nothing to translate. Codes come from WoWTranslate_Emotes.lua (TwitchEmotes+ kaomoji).
local emoteMemo = {}
local emoteMemoCount = 0
local function IsEmoteOnly(text)
    local list = WoWTranslate_EmoteCodes
    if not list or not text or string.len(text) > 160 then return false end
    -- The same line passes through every chat frame; remember the answer.
    local memo = emoteMemo[text]
    if memo ~= nil then return memo end
    local rest = text
    for i = 1, table.getn(list) do
        local code = list[i]
        local s, e = string.find(rest, code, 1, true)
        while s do
            rest = string.sub(rest, 1, s - 1) .. " " .. string.sub(rest, e + 1)
            s, e = string.find(rest, code, 1, true)
        end
    end
    local result = (rest ~= text and DetectSourceLanguage(rest) == nil)
    if emoteMemoCount >= 200 then emoteMemo = {}; emoteMemoCount = 0 end
    emoteMemo[text] = result
    emoteMemoCount = emoteMemoCount + 1
    if result then DebugLog("Skipped emote-only text:", string.sub(text, 1, 40)) end
    return result
end

-- Strip WoW color codes from text before sending to translation API.
-- |cFFRRGGBB...text...|r sequences are not valid UTF-8 markup and confuse Google.
-- The pipe character in translations would also break the requestId|result|error wire format.
local function StripColorCodes(text)
    if not text then return text end
    -- Use "." (any char) instead of %x to avoid any pattern-class compatibility concerns.
    -- WoW color codes are always |c followed by exactly 8 hex characters.
    local result = string.gsub(text, "|c........", "")
    result = string.gsub(result, "|r", "")
    return result
end

-- Split a fully-formatted chat line into header and message body.
-- The header is everything up to and including the first ": " separator
-- (e.g. "|cFF...[PlayerName]|r says: ").  The body is what follows.
-- If no separator is found the header is empty and body is the full text.
local function SplitHeaderAndMessage(text)
    local pos1 = string.find(text, ": ", 1, true)
    local pos2 = string.find(text, "\239\188\154", 1, true) -- UTF-8 fullwidth colon
    local pos3 = string.find(text, "\163\186", 1, true)     -- GBK colon

    local bestPos = nil
    local bestLen = 0
    if pos1 then bestPos = pos1; bestLen = 2 end
    if pos2 and (not bestPos or pos2 < bestPos) then bestPos = pos2; bestLen = 3 end
    if pos3 and (not bestPos or pos3 < bestPos) then bestPos = pos3; bestLen = 2 end

    if not bestPos then
        return "", text
    end

    local header = string.sub(text, 1, bestPos + bestLen - 1)
    local msg    = string.sub(text, bestPos + bestLen)
    return header, msg
end

-- Build text to translate: only text segments, hyperlinks become URL placeholders
-- URLs are preserved by Google Translate because they're recognized as web addresses
local function BuildTranslatableText(segments)
    local parts = {}
    local linkIndex = 0

    for _, seg in ipairs(segments) do
        if seg.type == "text" then
            table.insert(parts, StripColorCodes(seg.content))
        else
            linkIndex = linkIndex + 1
            -- Space-pad the placeholder so Google never merges it with adjacent CJK bytes.
            -- Without spaces, "来人http://ph.wt/1" is treated as one URL and the Chinese
            -- is left untranslated.  The spaces are benign — ReconstructMessage uses a
            -- substring search so it finds "http://ph.wt/N" inside " http://ph.wt/N ".
            table.insert(parts, " http://ph.wt/" .. linkIndex .. " ")
        end
    end

    return table.concat(parts, "")
end

-- Reconstruct message from translated text and original segments
local function ReconstructMessage(segments, translatedText)
    local result = {}
    local workText = translatedText

    -- Count links
    local linkCount = 0
    local linkContents = {}
    for _, seg in ipairs(segments) do
        if seg.type == "link" then
            linkCount = linkCount + 1
            linkContents[linkCount] = seg.content
        end
    end

    if linkCount == 0 then
        return translatedText
    end

    -- Replace each URL placeholder with the original hyperlink.
    -- Uses greedy (%d+) capture + case/space-insensitive scheme matching so:
    -- 1. Reordered clauses (e.g. Korean SOV putting ph.wt/10 before ph.wt/1) never let ph.wt/1 eat ph.wt/10.
    -- 2. Google sentence-initial capitalization ("Http://ph.wt/1") or space insertion ("http://ph.wt/ 1") never leaks.
    local replaced = {}
    workText = string.gsub(workText, "[Hh][Tt][Tt][Pp][Ss]?%s*:%s*//%s*[Pp][Hh]%s*%.%s*[Ww][Tt]%s*/%s*(%d+)", function(idxStr)
        local idx = tonumber(idxStr)
        if idx and linkContents[idx] then
            replaced[idx] = true
            DebugLog("Replaced placeholder", idx)
            return linkContents[idx]
        end
        return "http://ph.wt/" .. idxStr
    end)
    workText = string.gsub(workText, "[Pp][Hh]%s*%.%s*[Ww][Tt]%s*/%s*(%d+)", function(idxStr)
        local idx = tonumber(idxStr)
        if idx and linkContents[idx] then
            replaced[idx] = true
            return linkContents[idx]
        end
        return "ph.wt/" .. idxStr
    end)

    for i = 1, linkCount do
        if not replaced[i] then
            DebugLog("Placeholder not found: http://ph.wt/" .. i)
            workText = workText .. " " .. linkContents[i]
        end
    end

    return workText
end

-- ============================================================================
-- CHAT FRAME HOOKING
-- ============================================================================

-- Maps event to ChatTypeInfo key so we can read the native channel color.
-- CHAT_MSG_CHANNEL requires special handling (channel slot number determines the key).
local EVENT_TO_CHATTYPE = {
    CHAT_MSG_SAY                 = "SAY",
    CHAT_MSG_YELL                = "YELL",
    CHAT_MSG_WHISPER             = "WHISPER",
    CHAT_MSG_WHISPER_INFORM      = "WHISPER",
    CHAT_MSG_PARTY               = "PARTY",
    CHAT_MSG_GUILD               = "GUILD",
    CHAT_MSG_OFFICER             = "OFFICER",
    CHAT_MSG_RAID                = "RAID",
    CHAT_MSG_RAID_LEADER         = "RAID",
    CHAT_MSG_RAID_WARNING        = "RAID",
    CHAT_MSG_BATTLEGROUND        = "BATTLEGROUND",
    CHAT_MSG_BATTLEGROUND_LEADER = "BATTLEGROUND",
    CHAT_MSG_HARDCORE            = "HARDCORE",
}

-- Returns a 6-char uppercase hex string from ChatTypeInfo, or nil if not found.
local function GetChatTypeColorHex(event, channelStr)
    local chatType = EVENT_TO_CHATTYPE[event]
    if not chatType and event == "CHAT_MSG_CHANNEL" then
        local _, _, cap = string.find(channelStr or "", "^(%d+)%.")
        local num = cap and tonumber(cap)
        chatType = num and ("CHANNEL" .. num) or "CHANNEL"
    end
    if chatType and ChatTypeInfo and ChatTypeInfo[chatType] then
        local info = ChatTypeInfo[chatType]
        local r = info.r or 1
        local g = info.g or 1
        local b = info.b or 1
        return string.format("%02X%02X%02X",
            math.floor(r * 255 + 0.5),
            math.floor(g * 255 + 0.5),
            math.floor(b * 255 + 0.5))
    end
    return nil
end

-- Per-event display tags for the [WT-X] prefix shown with each translation.
-- CHAT_MSG_CHANNEL is handled dynamically from arg4 (channel name string).
local EVENT_CHANNEL_TAGS = {
    CHAT_MSG_SAY                  = "WT-Say",
    CHAT_MSG_YELL                 = "WT-Yell",
    CHAT_MSG_WHISPER              = "WT-Whisper",
    CHAT_MSG_WHISPER_INFORM       = "WT-Whisper",
    CHAT_MSG_PARTY                = "WT-Party",
    CHAT_MSG_GUILD                = "WT-Guild",
    CHAT_MSG_OFFICER              = "WT-Officer",
    CHAT_MSG_RAID                 = "WT-Raid",
    CHAT_MSG_RAID_LEADER          = "WT-Raid",
    CHAT_MSG_RAID_WARNING         = "WT-Raid",
    CHAT_MSG_BATTLEGROUND         = "WT-BG",
    CHAT_MSG_BATTLEGROUND_LEADER  = "WT-BG",
    CHAT_MSG_HARDCORE             = "WT-Hardcore",
}

-- Returns the [WT-X] tag string for a given event.
-- For CHAT_MSG_CHANNEL, channelStr is arg4 (e.g. "2. Trade" or "World").
local function GetChannelTag(event, channelStr)
    local tag = EVENT_CHANNEL_TAGS[event]
    if tag then return tag end
    if event == "CHAT_MSG_CHANNEL" then
        if channelStr and channelStr ~= "" then
            -- Strip leading "N. " number prefix that WoW prepends to channel names
            local name = string.gsub(channelStr, "^%d+%.%s*", "")
            if name and name ~= "" then return "WT-" .. name end
        end
        return "WT-Channel"
    end
    return "WT"
end

-- ============================================================================
-- PLAYER NAME TRANSLATION
-- ============================================================================
local NAME_CACHE_PREFIX = "\1wt_name:"

local function NameCacheKey(name)
    return NAME_CACHE_PREFIX .. name
end

local function ShouldTranslatePlayerName(name)
    if not name or name == "" then return false end
    local lang = DetectSourceLanguage(name)
    if not lang then return false end
    local target = (WoWTranslateDB and WoWTranslateDB.incomingToLang) or "en"
    return lang ~= target
end

local TRANSLATED_NAME_MARK = "|cFFFFFF00*|r"

local function RgbHex(colorOrR, g, b, a)
    local r, gr, bl, al
    if type(colorOrR) == "table" then
        if colorOrR.r then r, gr, bl, al = colorOrR.r, colorOrR.g, colorOrR.b, (colorOrR.a or 1) end
    elseif tonumber(colorOrR) then
        r, gr, bl, al = colorOrR, g, b, (a or 1)
    end
    if not r then return "" end
    if r > 1 then r = 1 elseif r < 0 then r = 0 end
    if gr > 1 then gr = 1 elseif gr < 0 then gr = 0 end
    if bl > 1 then bl = 1 elseif bl < 0 then bl = 0 end
    if al > 1 then al = 1 elseif al < 0 then al = 0 end
    return string.format("|c%02x%02x%02x%02x", al*255, r*255, gr*255, bl*255)
end

local function ApplyNameCapitalization(name)
    if not name or name == "" then return name end
    if type(CapitalizeName) == "function" then return CapitalizeName(name) end
    local parts = {}
    for word in string.gfind(name, "%S+") do
        if string.len(word) > 0 then
            table.insert(parts, string.upper(string.sub(word,1,1)) .. string.lower(string.sub(word,2)))
        end
    end
    if table.getn(parts) == 0 then return name end
    return table.concat(parts, " ")
end

local function FindPlayerUnitByName(name)
    if not name or name == "" then return nil end
    local function matchUnit(unit)
        if UnitExists(unit) and UnitIsPlayer(unit) then
            local un = UnitName(unit)
            local pvp = UnitPVPName(unit)
            if un == name or (pvp and pvp == name) then return unit end
        end
    end
    local unit = matchUnit("mouseover")
    if unit then return unit end
    unit = matchUnit("target")
    if unit then return unit end
    unit = matchUnit("player")
    if unit then return unit end
    for i = 1, 4 do
        unit = matchUnit("party" .. i)
        if unit then return unit end
    end
    for i = 1, 40 do
        unit = matchUnit("raid" .. i)
        if unit then return unit end
    end
    return nil
end

local function ResolvePlayerClass(rawName, unit)
    if unit and UnitExists(unit) and UnitIsPlayer(unit) then
        local _, class = UnitClass(unit)
        if class then return class end
    end
    unit = FindPlayerUnitByName(rawName)
    if unit then
        local _, class = UnitClass(unit)
        if class then return class end
    end
    if rawName and chatClassByName[rawName] then
        return chatClassByName[rawName]
    end
    if CLASSIC_API_VERSION and C_PlayerCache and type(C_PlayerCache.GetPlayerInfoByName) == "function" then
        local _, class = C_PlayerCache.GetPlayerInfoByName(rawName)
        if class then return class end
    end
    return nil
end

local function MarkTranslatedDisplayName(rawName, displayName, unit)
    if not displayName or displayName == "" then return displayName end
    if not rawName or displayName == rawName then return displayName end
    local plain = StripColorCodes(displayName)
    plain = ApplyNameCapitalization(plain)
    local class = ResolvePlayerClass(rawName, unit)
    if class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class] then
        return RgbHex(RAID_CLASS_COLORS[class]) .. plain .. "|r" .. TRANSLATED_NAME_MARK
    end
    return plain .. TRANSLATED_NAME_MARK
end

-- Build [Name*] <Guild*>: prefix for [WT] chat lines.
-- When translatePlayerNames is off, resolvedName == rawName so MarkTranslatedDisplayName
-- returns rawName with no *, giving the same output as the old static senderPrefix.
local function BuildSenderPrefix(rawName, resolvedName, channel, guildDisplay)
    if not rawName or rawName == "" then return "" end
    local unit = FindPlayerUnitByName(rawName)
    local resolved = resolvedName or rawName
    local isTranslated = resolved ~= rawName
    local guildStr = ""
    if guildDisplay and guildDisplay ~= "" then
        guildStr = " <" .. guildDisplay .. "*>"
    end
    if channel then
        if isTranslated then
            -- ShaguTweaks chat-levels/social-colors patterns require [rawName]
            -- in the display to match, which breaks when we replace it. Instead,
            -- build class color and level ourselves: read level from ShaguTweaks'
            -- player cache (ShaguTweaks_cache.players[name].level) with UnitLevel
            -- as fallback, and apply difficulty color via GetDifficultyColor.
            local plain = ApplyNameCapitalization(StripColorCodes(resolved))
            -- Mirror social-colors.lua: use ShaguTweaks.GetUnitData for the class lookup
            -- since it has the same broad reach (unit frames + ShaguTweaks player cache)
            -- that lets social-colors color the raw name. Fall back to ResolvePlayerClass.
            local classColor = nil
            if ShaguTweaks and type(ShaguTweaks.GetUnitData) == "function" then
                local class = ShaguTweaks.GetUnitData(rawName)
                if class and class ~= UNKNOWN then
                    classColor = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
                end
            end
            if not classColor then
                local class = ResolvePlayerClass(rawName, unit)
                classColor = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
            end
            local coloredName = classColor and (RgbHex(classColor) .. plain .. "|r") or plain
            local levelStr = ""
            local shaguData = ShaguTweaks_cache and ShaguTweaks_cache["players"] and ShaguTweaks_cache["players"][rawName]
            local lvl = shaguData and shaguData.level
            if (not lvl or lvl <= 0) and unit then lvl = UnitLevel(unit) end
            if lvl and lvl > 0 then
                local dr, dg, db = GetDifficultyColor(lvl)
                levelStr = " " .. RgbHex(dr, dg, db) .. tostring(lvl) .. "|r"
            end
            return "|Hplayer:" .. rawName .. "|h[" .. coloredName .. "]|h|r"
                .. TRANSLATED_NAME_MARK .. levelStr .. guildStr .. ": "
        else
            return "|Hplayer:" .. rawName .. "|h[" .. rawName .. "]|h|r" .. guildStr .. ": "
        end
    else
        local nameStr = MarkTranslatedDisplayName(rawName, resolved, unit)
        return nameStr .. guildStr .. ": "
    end
end

local function ResolvePlayerDisplayName(rawName, callback)
    if not callback then return end
    if not WoWTranslateDB or not WoWTranslateDB.translatePlayerNames then
        callback(rawName)
        return
    end
    if not rawName or rawName == "" then
        callback(rawName)
        return
    end
    if not ShouldTranslatePlayerName(rawName) then
        callback(rawName)
        return
    end
    local cacheKey = NameCacheKey(rawName)
    local cached, found = WoWTranslate_CacheGet(cacheKey)
    if found then callback(cached); return end

    local sound = WoWTranslate_NameWithoutServer(rawName)
    if sound then callback(sound); return end

    local nameLang = DetectSourceLanguage(rawName)
    if not nameLang then callback(rawName); return end

    if not WoWTranslate_API or not WoWTranslate_API.IsAvailable() then
        callback(rawName)
        return
    end

    local waiters = pendingNameTranslations[rawName]
    if waiters then
        table.insert(waiters.callbacks, callback)
        return
    end

    waiters = { callbacks = { callback } }
    pendingNameTranslations[rawName] = waiters

    local function finish(result)
        local w = pendingNameTranslations[rawName]
        pendingNameTranslations[rawName] = nil
        if w then
            for i = 1, table.getn(w.callbacks) do w.callbacks[i](result) end
        end
    end

    local ok = WoWTranslate_API.Translate(WoWTranslate_CleanName(rawName), function(translation, err)
        local name = translation
        if translation or err == "empty answer" then name = WoWTranslate_NameFromServer(rawName, translation) end
        if name and name ~= "" then
            local capitalized = ApplyNameCapitalization(name)
            WoWTranslate_CacheSave(cacheKey, capitalized)
            finish(capitalized)
        else
            finish(WoWTranslate_Pinyin(rawName) or rawName)     -- no server right now
        end
    end, nameLang)

    if not ok then
        -- Queue full; poll cache briefly via a single shared retry frame (no Frame leak).
        if not WoWTranslate_NameRetryFrame then
            WoWTranslate_NameRetryFrame = CreateFrame("Frame")
            WoWTranslate_NameRetryQueue = {}
            WoWTranslate_NameRetryElapsed = 0
        end
        table.insert(WoWTranslate_NameRetryQueue, {
            cacheKey = cacheKey,
            rawName = rawName,
            finish = finish,
            retries = 0,
        })
        if not WoWTranslate_NameRetryActive then
            WoWTranslate_NameRetryActive = true
            WoWTranslate_NameRetryElapsed = 0
            WoWTranslate_NameRetryFrame:SetScript("OnUpdate", function()
                WoWTranslate_NameRetryElapsed = WoWTranslate_NameRetryElapsed + arg1
                if WoWTranslate_NameRetryElapsed < 0.1 then return end
                WoWTranslate_NameRetryElapsed = 0
                local q = WoWTranslate_NameRetryQueue
                for i = table.getn(q), 1, -1 do
                    local item = q[i]
                    item.retries = item.retries + 1
                    local c, hit = WoWTranslate_CacheGet(item.cacheKey)
                    if hit then
                        table.remove(q, i)
                        item.finish(c)
                    elseif item.retries >= 50 then
                        table.remove(q, i)
                        item.finish(item.rawName)
                    end
                end
                if table.getn(q) == 0 then
                    WoWTranslate_NameRetryActive = false
                    WoWTranslate_NameRetryFrame:SetScript("OnUpdate", nil)
                end
            end)
        end
    end
end

-- callback(guildDisplay, rankDisplay, rawGuild):
--   guildDisplay = translated guild name, nil if not translatable
--   rankDisplay  = translated rank name,  nil if not translatable
--   rawGuild     = raw guild name always (so caller can show it alongside a translated rank)
-- tooltipGuildText: the guild name read directly from the <GuildName> tooltip line,
--   used to detect servers that return GetGuildInfo as (rank, guild) instead of (guild, rank).
local function ResolveGuildDisplayName(rawName, tooltipGuildText, callback)
    if not WoWTranslateDB or not WoWTranslateDB.translateGuildNames then
        callback(nil, nil, nil)
        return
    end
    local unit = FindPlayerUnitByName(rawName)
    if not unit then callback(nil, nil, nil); return end
    local ret1, ret2 = GetGuildInfo(unit)
    if not ret1 or ret1 == "" then callback(nil, nil, nil); return end

    -- Detect and correct servers where GetGuildInfo returns (rankName, guildName) instead of
    -- the standard (guildName, rankName).  The tooltip <GuildName> line is authoritative.
    local guildName, guildRankName = ret1, ret2 or ""
    if tooltipGuildText and tooltipGuildText ~= "" and ret2 and ret2 ~= "" then
        if ret2 == tooltipGuildText and ret1 ~= tooltipGuildText then
            guildName, guildRankName = ret2, ret1
        end
    end

    local function hasTranslatable(s)
        return s and (ContainsLanguageChars(s,"zh") or ContainsLanguageChars(s,"ja")
            or ContainsLanguageChars(s,"ko") or ContainsLanguageChars(s,"ru"))
    end

    -- guildName is always passed as rawGuild so callers can show it untranslated when needed.
    local function resolveRank(guildDisplay)
        if not hasTranslatable(guildRankName) then callback(guildDisplay, nil, guildName); return end
        local rankCacheKey = NameCacheKey("rank:" .. guildRankName)
        local rankCached, rankFound = WoWTranslate_CacheGet(rankCacheKey)
        if rankFound then callback(guildDisplay, rankCached, guildName); return end
        if not WoWTranslate_API or not WoWTranslate_API.IsAvailable() then
            callback(guildDisplay, nil, guildName); return
        end
        local rLang = DetectSourceLanguage(guildRankName)
        if not rLang then callback(guildDisplay, nil, guildName); return end
        local ok = WoWTranslate_API.Translate(guildRankName, function(translation, err)
            if translation and translation ~= "" then
                WoWTranslate_CacheSave(rankCacheKey, translation)
                callback(guildDisplay, translation, guildName)
            else
                callback(guildDisplay, nil, guildName)
            end
        end, rLang)
        if not ok then callback(guildDisplay, nil, guildName) end
    end

    if not hasTranslatable(guildName) then resolveRank(nil); return end

    local cacheKey = NameCacheKey("guild:" .. guildName)
    local cached, found = WoWTranslate_CacheGet(cacheKey)
    if found then resolveRank(cached); return end

    if not WoWTranslate_API or not WoWTranslate_API.IsAvailable() then
        callback(nil, nil, guildName); return
    end
    local gLang = DetectSourceLanguage(guildName)
    if not gLang then resolveRank(nil); return end

    local ok = WoWTranslate_API.Translate(guildName, function(translation, err)
        if translation and translation ~= "" then
            WoWTranslate_CacheSave(cacheKey, translation)
            resolveRank(translation)
        else
            resolveRank(nil)
        end
    end, gLang)
    if not ok then callback(nil, nil, guildName) end
end

-- Global entry point for guild-name-only translation (used by OOC nameplate guild display).
-- callback(displayGuild) — displayGuild is nil when not translatable or queue full.
function WoWTranslate_ResolveGuildDisplayName(rawGuild, callback)
    if not rawGuild or rawGuild == "" then callback(nil); return end
    local function hasTranslatable(s)
        return s and (ContainsLanguageChars(s,"zh") or ContainsLanguageChars(s,"ja")
            or ContainsLanguageChars(s,"ko") or ContainsLanguageChars(s,"ru"))
    end
    if not hasTranslatable(rawGuild) then callback(nil); return end
    local cacheKey = NameCacheKey("guild:" .. rawGuild)
    local cached, found = WoWTranslate_CacheGet(cacheKey)
    if found then callback(cached); return end
    if not WoWTranslate_API or not WoWTranslate_API.IsAvailable() then
        callback(nil); return
    end
    local gLang = DetectSourceLanguage(rawGuild)
    if not gLang then callback(nil); return end
    local ok = WoWTranslate_API.Translate(rawGuild, function(translation, err)
        if translation and translation ~= "" then
            WoWTranslate_CacheSave(cacheKey, translation)
            callback(translation)
        else
            callback(nil)
        end
    end, gLang)
    if not ok then callback(nil) end
end

function WoWTranslate_SetTranslateNameplates(val)
    if WoWTranslateDB then WoWTranslateDB.translateNameplates = val end
    if val and wtNameplateScanStart then wtNameplateScanStart() end
end

function WoWTranslate_SetTranslatePlayerNames(val)
    if WoWTranslateDB then WoWTranslateDB.translatePlayerNames = val end
end

function WoWTranslate_SetTranslateGuildNames(val)
    if WoWTranslateDB then WoWTranslateDB.translateGuildNames = val end
end

-- ============================================================================
-- TOOLTIP NAME TRANSLATION
-- ============================================================================
local wtTooltipFrame = nil
local TOOLTIP_MAX_LINES = 30

local function TooltipIsShown(tooltip)
    if not tooltip or not tooltip.IsShown then return false end
    local shown = tooltip:IsShown()
    return shown == 1 or shown == true
end

local function CaptureTooltipStatusBarState(tooltip)
    if tooltip ~= GameTooltip then return end
    local bar = GameTooltipStatusBar
    if not bar then return end
    local shown = bar:IsShown()
    tooltip.wtStatusBarWasVisible = (shown == 1 or shown == true)
end

local function RestoreTooltipStatusBar(tooltip)
    if tooltip ~= GameTooltip or not tooltip.wtStatusBarWasVisible then return end
    if not TooltipIsShown(tooltip) then return end
    local bar = GameTooltipStatusBar
    if not bar then return end
    local unit = tooltip.wtUnit
    if (not unit or not UnitExists(unit)) and UnitExists("mouseover") then unit = "mouseover" end
    if not unit or not UnitExists(unit) then return end
    local healthMax = UnitHealthMax(unit)
    if not healthMax or healthMax <= 0 then return end
    bar:SetMinMaxValues(0, healthMax)
    bar:SetValue(UnitHealth(unit))
    bar:Show()
    if bar.bg and bar.bg.Show then bar.bg:Show() end
    if bar.backdrop and bar.backdrop.Show then bar.backdrop:Show() end
    if WoWTranslate_OnTooltipLayoutRefresh then WoWTranslate_OnTooltipLayoutRefresh(tooltip, unit) end
end

local function GetTooltipTextFont(tooltip, lineIndex)
    lineIndex = lineIndex or 1
    if tooltip == GameTooltip then return getglobal("GameTooltipTextLeft" .. lineIndex) end
    if ItemRefTooltip and tooltip == ItemRefTooltip then
        return getglobal("ItemRefTooltipTextLeft" .. lineIndex)
    end
    if tooltip and tooltip.GetName then return getglobal(tooltip:GetName() .. "TextLeft" .. lineIndex) end
end

local function GetTooltipLinePair(tooltip, lineIndex)
    local tipName = tooltip and tooltip.GetName and tooltip:GetName()
    if not tipName then return nil, nil end
    return getglobal(tipName .. "TextLeft" .. lineIndex),
           getglobal(tipName .. "TextRight" .. lineIndex)
end

local function CaptureTooltipLine(left, right)
    local entry = { leftText="", rightText="", leftShown=false, rightShown=false }
    if left then
        entry.leftText = left:GetText() or ""
        entry.leftR, entry.leftG, entry.leftB = left:GetTextColor()
        entry.leftShown = entry.leftText ~= ""
    end
    if right then
        entry.rightText = right:GetText() or ""
        entry.rightR, entry.rightG, entry.rightB = right:GetTextColor()
        entry.rightShown = entry.rightText ~= ""
    end
    return entry
end

local function ClearTooltipLine(left, right)
    if left and left.Hide then left:SetText(""); left:Hide() end
    if right and right.Hide then right:SetText(""); right:Hide() end
end

local function SnapshotTooltipLines(tooltip)
    local numLines = 1
    if tooltip.NumLines then
        numLines = tooltip:NumLines()
        if numLines < 1 then numLines = 1 end
    end
    local snap = { numLines = numLines, lines = {} }
    for i = 1, numLines do
        local left, right = GetTooltipLinePair(tooltip, i)
        snap.lines[i] = CaptureTooltipLine(left, right)
    end
    return snap
end

local function WipeTooltipTextLines(tooltip)
    local tipName = tooltip and tooltip.GetName and tooltip:GetName()
    if not tipName then return end
    for i = 1, TOOLTIP_MAX_LINES do
        ClearTooltipLine(getglobal(tipName.."TextLeft"..i), getglobal(tipName.."TextRight"..i))
    end
end

local function ClearTooltipNameHeader(tooltip)
    if not tooltip then return end
    if wtTooltipFrame and wtTooltipFrame.watchTooltip == tooltip then
        wtTooltipFrame.watchTooltip = nil
        wtTooltipFrame:SetScript("OnUpdate", nil)
    end
    if tooltip.ClearLines then tooltip:ClearLines() end
    WipeTooltipTextLines(tooltip)
    tooltip.wtLineSnapshot = nil
    tooltip.wtLine1Text = nil
    tooltip.wtAddedNameLine = nil
    tooltip.wtWtInternalAddLine = nil
    tooltip.wtNameResolvePending = nil
    tooltip.wtStatusBarWasVisible = nil
end

local function ReplayTooltipLine(tooltip, entry)
    if not entry then return end
    local hasLeft  = entry.leftShown  and entry.leftText  and entry.leftText  ~= ""
    local hasRight = entry.rightShown and entry.rightText and entry.rightText ~= ""
    if hasRight and tooltip.AddDoubleLine then
        tooltip:AddDoubleLine(
            hasLeft and entry.leftText or "", entry.rightText,
            entry.leftR or 1, entry.leftG or 1, entry.leftB or 1,
            entry.rightR or 1, entry.rightG or 1, entry.rightB or 1)
    elseif hasLeft and tooltip.AddLine then
        tooltip:AddLine(entry.leftText, entry.leftR or 1, entry.leftG or 1, entry.leftB or 1)
    elseif hasRight and tooltip.AddLine then
        tooltip:AddLine(entry.rightText, entry.rightR or 1, entry.rightG or 1, entry.rightB or 1)
    end
end

-- Fallback for tooltips without ClearLines/AddLine: prepend only the first line.
local function InsertTooltipNamePrepend(tooltip, text)
    local left1 = GetTooltipTextFont(tooltip, 1)
    if not left1 then return end
    local orig = left1:GetText() or ""
    if tooltip.wtLine1Text then return end
    tooltip.wtLine1Text = orig
    CaptureTooltipStatusBarState(tooltip)
    left1:SetText(text .. "|n" .. orig)
    tooltip.wtAddedNameLine = true
    tooltip:Show()
    RestoreTooltipStatusBar(tooltip)
end

-- Rebuild tooltip with translated lines prepended; original lines follow.
local function InsertTooltipLines(tooltip, lines)
    if not tooltip or tooltip.wtAddedNameLine then return end
    if not lines or table.getn(lines) == 0 then return end
    if not TooltipIsShown(tooltip) then return end
    if not tooltip.ClearLines or not tooltip.AddLine then
        InsertTooltipNamePrepend(tooltip, lines[1])
        return
    end
    tooltip.wtLineSnapshot = SnapshotTooltipLines(tooltip)
    CaptureTooltipStatusBarState(tooltip)
    tooltip.wtWtInternalAddLine = true
    tooltip:ClearLines()
    for i = 1, table.getn(lines) do
        tooltip:AddLine(lines[i], 1, 1, 1)
    end
    for i = 1, tooltip.wtLineSnapshot.numLines do
        ReplayTooltipLine(tooltip, tooltip.wtLineSnapshot.lines[i])
    end
    tooltip.wtWtInternalAddLine = nil
    local numLines = (tooltip.NumLines and tooltip:NumLines()) or 0
    for i = numLines + 1, TOOLTIP_MAX_LINES do
        ClearTooltipLine(GetTooltipLinePair(tooltip, i))
    end
    tooltip.wtAddedNameLine = true
    tooltip:Show()
    RestoreTooltipStatusBar(tooltip)
end

local function ArmTooltipLayoutWatch(tooltip)
    if not wtTooltipFrame or not tooltip then return end
    wtTooltipFrame.watchTooltip = tooltip
    wtTooltipFrame.watchLines = (tooltip.NumLines and tooltip:NumLines()) or 0
    wtTooltipFrame.watchElapsed = 0
    wtTooltipFrame.layoutDelay = 0
    wtTooltipFrame.layoutPending = true
    wtTooltipFrame:SetScript("OnUpdate", function()
        local tip = wtTooltipFrame.watchTooltip
        if not tip or not TooltipIsShown(tip) or not tip.wtAddedNameLine then
            wtTooltipFrame.watchTooltip = nil
            wtTooltipFrame:SetScript("OnUpdate", nil)
            return
        end
        wtTooltipFrame.watchElapsed = wtTooltipFrame.watchElapsed + arg1
        local n = (tip.NumLines and tip:NumLines()) or 0
        if n ~= wtTooltipFrame.watchLines then
            wtTooltipFrame.watchLines = n
            wtTooltipFrame.layoutDelay = 0
            wtTooltipFrame.layoutPending = true
        elseif wtTooltipFrame.layoutPending then
            wtTooltipFrame.layoutDelay = wtTooltipFrame.layoutDelay + arg1
            if wtTooltipFrame.layoutDelay >= 0.12 then
                tip:Show()
                RestoreTooltipStatusBar(tip)
                wtTooltipFrame.layoutPending = nil
                wtTooltipFrame.layoutDelay = 0
            end
        end
        if wtTooltipFrame.watchElapsed >= 1.0 then
            wtTooltipFrame.watchTooltip = nil
            wtTooltipFrame:SetScript("OnUpdate", nil)
        end
    end)
end

local function ParsePlayerHyperlink(link)
    if not link then return nil end
    if string.sub(link, 1, 7) ~= "player:" then return nil end
    local name = string.sub(link, 8)
    if name and name ~= "" then return name end
    return nil
end

local function FindPlayerUnitFromTooltipText(tipText)
    if not tipText or tipText == "" then return nil end
    local plain = StripColorCodes(tipText)
    local function matchUnit(unit)
        if UnitExists(unit) and UnitIsPlayer(unit) then
            local name = UnitName(unit)
            local pvp  = UnitPVPName(unit)
            if name and (string.find(plain, name, 1, true) or (pvp and string.find(plain, pvp, 1, true))) then
                return unit, name, pvp
            end
        end
    end
    local unit, name, pvp = matchUnit("mouseover")
    if unit then return unit, name, pvp end
    unit, name, pvp = matchUnit("target")
    if unit then return unit, name, pvp end
    unit, name, pvp = matchUnit("player")
    if unit then return unit, name, pvp end
    for i = 1, 4 do unit, name, pvp = matchUnit("party"..i); if unit then return unit, name, pvp end end
    for i = 1, 40 do unit, name, pvp = matchUnit("raid"..i); if unit then return unit, name, pvp end end
    return nil
end

local function ResolveTooltipPlayerName(tooltip)
    if tooltip.wtPlayerName and tooltip.wtPlayerName ~= "" then
        local altName = nil
        if tooltip.wtUnit and UnitExists(tooltip.wtUnit) then altName = UnitPVPName(tooltip.wtUnit) end
        return tooltip.wtPlayerName, altName
    end
    -- ClassicAPI fast-path: exact unit lookup with zero guesswork
    if type(tooltip.GetUnit) == "function" then
        local _, ttUnit = tooltip:GetUnit()
        if ttUnit and UnitExists(ttUnit) then
            if not UnitIsPlayer(ttUnit) then
                return nil
            end
            local name = UnitName(ttUnit)
            local pvp  = UnitPVPName(ttUnit)
            if name and name ~= "" then
                tooltip.wtUnit = ttUnit
                tooltip.wtPlayerName = name
                return name, pvp
            end
        end
    end
    if tooltip.wtUnit and UnitExists(tooltip.wtUnit) then
        if not UnitIsPlayer(tooltip.wtUnit) then
            return nil
        end
        local name = UnitName(tooltip.wtUnit)
        local pvp  = UnitPVPName(tooltip.wtUnit)
        if name and name ~= "" then tooltip.wtPlayerName = name; return name, pvp end
    end
    local fs = GetTooltipTextFont(tooltip, 1)
    if fs and fs.GetText then
        local tipText = fs:GetText()
        local unit, name, pvp = FindPlayerUnitFromTooltipText(tipText)
        if name then tooltip.wtUnit = unit; tooltip.wtPlayerName = name; return name, pvp end
    end
    return nil
end

local function UpdateTooltipPlayerNames(tooltip)
    if not tooltip then return end
    if not WoWTranslateDB or not WoWTranslateDB.enabled then return end
    if WoWTranslateDB.disableWhileAfk and IsPlayerAFK() then return end
    local doName  = WoWTranslateDB.translatePlayerNames
    local doGuild = WoWTranslateDB.translateGuildNames
    if not doName and not doGuild then return end
    if not TooltipIsShown(tooltip) then return end
    if tooltip.wtAddedNameLine then return end

    local rawName = ResolveTooltipPlayerName(tooltip)
    if not rawName or rawName == "" then return end
    -- Allow English-named players through when guild translation is enabled;
    -- ResolveGuildDisplayName will decide whether their guild/rank needs translation.
    if not ShouldTranslatePlayerName(rawName) and not doGuild then return end

    if tooltip.wtNameResolvePending == rawName then return end
    tooltip.wtNameResolvePending = rawName

    ResolvePlayerDisplayName(rawName, function(displayName)
        tooltip.wtNameResolvePending = nil
        if not TooltipIsShown(tooltip) then return end
        if tooltip.wtPlayerName ~= rawName then return end
        if tooltip.wtAddedNameLine then return end

        -- Synchronously read the tooltip guild line before any async call:
        -- captures guild color for display and the authoritative guild text
        -- for swap-detection inside ResolveGuildDisplayName.
        local guildR, guildG, guildB
        local tooltipGuildText = ""
        local tipName = tooltip:GetName()
        if tipName then
            local numLines = (tooltip.NumLines and tooltip:NumLines()) or 0
            for i = 2, numLines do
                local left = getglobal(tipName .. "TextLeft" .. i)
                if left then
                    local t = left:GetText() or ""
                    if string.find(t, "^<") then
                        guildR, guildG, guildB = left:GetTextColor()
                        tooltipGuildText = string.sub(t, 2, string.len(t) - 1)
                        break
                    end
                end
            end
        end

        ResolveGuildDisplayName(rawName, tooltipGuildText, function(guildDisplay, rankDisplay, rawGuild)
            if not TooltipIsShown(tooltip) then return end
            if tooltip.wtAddedNameLine then return end

            local lines = {}
            local marked = MarkTranslatedDisplayName(rawName, displayName, tooltip.wtUnit)

            local hasGuild = guildDisplay and guildDisplay ~= ""
            local hasRank  = rankDisplay  and rankDisplay  ~= ""
            -- Show raw guild (no *) alongside a translated rank when the guild itself
            -- needs no translation.
            local showRawGuild = (not hasGuild) and hasRank and rawGuild and rawGuild ~= ""

            if marked and marked ~= rawName then
                table.insert(lines, marked)
            elseif (hasGuild or hasRank) and rawName and rawName ~= "" then
                -- English name: passthrough with class color so it appears above guild/rank
                local class = ResolvePlayerClass(rawName, tooltip.wtUnit)
                local nameOut = rawName
                if class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class] then
                    nameOut = RgbHex(RAID_CLASS_COLORS[class]) .. rawName .. "|r"
                end
                table.insert(lines, nameOut)
            end

            if hasGuild or hasRank then
                local gColor = guildR and RgbHex(guildR, guildG, guildB) or ""
                local rColor = "|cFFAAAAAA"  -- light grey matching OG rank appearance

                local guildLine = ""
                if hasGuild then
                    -- Echo check: Google Translate sometimes returns source text unchanged
                    local guildTranslated = rawGuild and (guildDisplay ~= rawGuild)
                    if guildTranslated then
                        if gColor ~= "" then
                            guildLine = gColor .. "<" .. guildDisplay .. "|r" .. TRANSLATED_NAME_MARK .. gColor .. ">|r"
                        else
                            guildLine = "<" .. guildDisplay .. TRANSLATED_NAME_MARK .. ">"
                        end
                    else
                        -- Translation echoed source (or rawGuild unknown): show without mark
                        if gColor ~= "" then
                            guildLine = gColor .. "<" .. guildDisplay .. ">|r"
                        else
                            guildLine = "<" .. guildDisplay .. ">"
                        end
                    end
                elseif showRawGuild then
                    -- Untranslated guild shown for context beside a translated rank; no *
                    if gColor ~= "" then
                        guildLine = gColor .. "<" .. rawGuild .. ">|r"
                    else
                        guildLine = "<" .. rawGuild .. ">"
                    end
                end
                if hasRank then
                    -- (Name[yellow*]) in rank grey; space only when guild part is present
                    local sep = (guildLine ~= "") and " " or ""
                    guildLine = guildLine .. sep .. rColor .. "(" .. rankDisplay .. "|r" .. TRANSLATED_NAME_MARK .. rColor .. ")|r"
                end
                table.insert(lines, guildLine)
            end
            if table.getn(lines) > 0 then
                InsertTooltipLines(tooltip, lines)
                if tooltip.wtAddedNameLine then ArmTooltipLayoutWatch(tooltip) end
            end
        end)
    end)
end

-- ============================================================================
-- NAMEPLATE PLAYER NAME TRANSLATION
-- ============================================================================
-- Works with ShaguPlates (ShaguTweaks.libnameplate + ShaguPlates.nameplates).
-- Vanilla 3D-engine nameplate names cannot be intercepted; ShaguPlates is required.
-- All behavior is gated on WoWTranslateDB.translateNameplates.

local function PlayerNameClassColorEnabled()
    return WoWTranslateDB and WoWTranslateDB.playerNameClassColor
end

local function StripTranslatedNameMark(text)
    if not text then return text end
    local plain = StripColorCodes(text)
    if plain then plain = string.gsub(plain, "%*$", "") end
    return plain
end

local function StripOverheadDisplaySuffix(text)
    if not text then return text end
    local plain = StripTranslatedNameMark(text)
    local prev
    repeat
        prev = plain
        local p = string.find(plain, " %(", 1, true)
        if p then plain = string.sub(plain, 1, p - 1) end
    until plain == prev or plain == ""
    return plain
end

local function NormalizeTruncatedNameplateName(text)
    if not text then return text end
    local plain = StripOverheadDisplaySuffix(text)
    if plain and string.sub(plain, -3) == "..." then
        plain = string.sub(plain, 1, -4)
    end
    return plain
end

local function OverheadDisplayMatchesRawName(text, rawName)
    if not text or not rawName or text == "" or rawName == "" then return false end
    if text == rawName then return true end
    return StripOverheadDisplaySuffix(text) == rawName
end

-- Class from ShaguTweaks player scan or ClassicAPI C_PlayerCache (no unit id probes).
local function GetPlayerClassFromName(rawName)
    if not rawName or rawName == "" then return nil end
    if ShaguTweaks and ShaguTweaks.GetUnitData then
        local class = ShaguTweaks.GetUnitData(rawName)
        if class and class ~= "UNKNOWN" and class ~= UNKNOWN then return class end
    end
    if rawName and chatClassByName[rawName] then
        return chatClassByName[rawName]
    end
    if CLASSIC_API_VERSION and C_PlayerCache and type(C_PlayerCache.GetPlayerInfoByName) == "function" then
        local _, class = C_PlayerCache.GetPlayerInfoByName(rawName)
        if class then return class end
    end
    return nil
end

-- Same color thresholds as ShaguPlates GetUnitType (reads original.healthbar).
local function GetShaguBarUnitType(r, g, b)
    if not r then return "ENEMY_NPC" end
    if r > .9 and g < .2 and b < .2 then return "ENEMY_NPC" end
    if r > .9 and g > .9 and b < .2 then return "NEUTRAL_NPC" end
    if r < .2 and g < .2 and b > .9 then return "FRIENDLY_PLAYER" end
    if r < .2 and g > .9 and b < .2 then return "FRIENDLY_NPC" end
    return "ENEMY_NPC"
end

-- Forward declarations; bodies follow after GetNameplateOverlay.
local GetNameplateFactionRgb
local GetNameplateNameTextRgb
local IsNameplatePlayerForColor

local function GetNameplateOverlay(parent)
    if not parent then return nil end
    local overlay = parent.nameplate
    if overlay and overlay.name and overlay.name.GetText and overlay.name.SetText then
        return overlay
    end
end

local function GetNameplateHealthbar(parent)
    if not parent then return nil end
    local overlay = GetNameplateOverlay(parent)
    if overlay and overlay.health and overlay.health.Hide then return overlay.health end
    if parent.wtHealthbar then return parent.wtHealthbar end
    if parent.GetChildren then
        local child = parent:GetChildren()
        if child then parent.wtHealthbar = child; return child end
    end
end

-- Hostility tint from the nameplate health bar (ShaguPlates original.healthbar).
GetNameplateFactionRgb = function(plate)
    local overlay = GetNameplateOverlay(plate)
    local bar
    if overlay and overlay.original and overlay.original.healthbar
            and overlay.original.healthbar.GetStatusBarColor then
        bar = overlay.original.healthbar
    else
        bar = GetNameplateHealthbar(plate)
    end
    if not bar or not bar.GetStatusBarColor then return 1, 0, 0 end
    local r, g, b = bar:GetStatusBarColor()
    if not r then return 1, 0, 0 end
    local ut = GetShaguBarUnitType(r, g, b)
    if ut == "NEUTRAL_NPC" then return 1, 1, 0 end
    if ut == "FRIENDLY_NPC" then return 0, 1, 0 end
    return 1, 0, 0
end

-- True when nameplate belongs to a player character (not NPC).
IsNameplatePlayerForColor = function(plate, rawName)
    local overlay = GetNameplateOverlay(plate)
    if not overlay then return false end
    if overlay.cache and overlay.cache.player == "NPC" then return false end
    if overlay.cache and overlay.cache.player == "PLAYER" then return true end
    local bar = overlay.original and overlay.original.healthbar
    if not bar or not bar.GetStatusBarColor then return false end
    local r, g, b = bar:GetStatusBarColor()
    local ut = GetShaguBarUnitType(r, g, b)
    if ut == "FRIENDLY_NPC" or ut == "NEUTRAL_NPC" then return false end
    if ut == "FRIENDLY_PLAYER" then return true end
    if rawName and rawName ~= "" then
        if ShaguPlates_playerDB and ShaguPlates_playerDB[rawName] then return true end
        if GetPlayerClassFromName(rawName) then return true end
    end
    return false
end

-- Class color for players, faction tint for NPCs; nil = let ShaguPlates color stand.
GetNameplateNameTextRgb = function(rawName, plate)
    if not plate or not PlayerNameClassColorEnabled() then return nil end
    if not IsNameplatePlayerForColor(plate, rawName) then
        return GetNameplateFactionRgb(plate)
    end
    local overlay = GetNameplateOverlay(plate)
    if overlay and overlay.original and overlay.original.name
            and overlay.original.name.GetTextColor then
        local br, bg, bb = overlay.original.name:GetTextColor()
        if br and br > .9 and bg and bg < .35 and bb and bb < .35 then
            return br, bg, bb
        end
    end
    local class = GetPlayerClassFromName(rawName)
    if class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class] then
        local c = RAID_CLASS_COLORS[class]
        return c.r, c.g, c.b
    end
    return nil
end

local function FormatNameplateOverlayText(rawName, displayName)
    displayName = displayName or rawName
    local isTranslated = rawName and displayName ~= rawName
    local plain = ApplyNameCapitalization(StripColorCodes(isTranslated and displayName or rawName))
    if not isTranslated then return plain end
    return plain .. "*"
end

local function ApplyNameplateNameText(fs, formatted, parent, rawName, unit)
    if not fs or not formatted then return end
    local tr, tg, tb, ta = 1, 1, 1, 1
    local colorSet = false
    if PlayerNameClassColorEnabled() and rawName and parent then
        local cr, cg, cb = GetNameplateNameTextRgb(rawName, parent)
        if cr then tr, tg, tb = cr, cg, cb; colorSet = true end
    end
    if not colorSet and parent then
        local overlay = parent.nameplate
        if overlay and overlay.original and overlay.original.name
                and overlay.original.name.GetTextColor then
            tr, tg, tb, ta = overlay.original.name:GetTextColor()
        elseif fs.GetTextColor then
            tr, tg, tb, ta = fs:GetTextColor()
        end
    elseif not colorSet and fs.GetTextColor then
        tr, tg, tb, ta = fs:GetTextColor()
    end
    fs:SetText(formatted)
    if fs.SetTextColor then fs:SetTextColor(tr, tg, tb, ta or 1) end
    if fs.GetStringWidth and fs.SetWidth then
        local w = fs:GetStringWidth()
        if w and w > 0 then fs:SetWidth(w + 8) end
    end
end

local wtNameplateShaguHooked = false
local wtShaguPlatesHooked    = false
local NAMEPLATE_NAME_UPDATE_INTERVAL = 0.2

local function NameplateNameUpdateDue(plate)
    if not plate then return true end
    local now = GetTime()
    if plate.wtNextNameUpdate and now < plate.wtNextNameUpdate then return false end
    plate.wtNextNameUpdate = now + NAMEPLATE_NAME_UPDATE_INTERVAL
    return true
end

local function GetNameplateDisplayNameFont(parent)
    local overlay = GetNameplateOverlay(parent)
    if overlay then return overlay.name end
    return nil
end

local function ResolveNameplateRawName(plate)
    if not plate then return nil end
    local overlay = GetNameplateOverlay(plate)
    if not overlay then return plate.wtRawName end
    if overlay.cache and overlay.cache.name and overlay.cache.name ~= "" then
        return NormalizeTruncatedNameplateName(overlay.cache.name)
    end
    if overlay.original and overlay.original.name and overlay.original.name.GetText then
        local t = overlay.original.name:GetText()
        if t and t ~= "" then
            return NormalizeTruncatedNameplateName(StripOverheadDisplaySuffix(t))
        end
    end
    return nil
end

local function UpdateNameplateFromPlate(plate)
    if not plate then return end
    if not WoWTranslateDB or not WoWTranslateDB.enabled then return end
    if not WoWTranslateDB.translateNameplates then return end
    if WoWTranslateDB.disableWhileAfk and IsPlayerAFK() then return end

    local overlay = GetNameplateOverlay(plate)
    if not overlay then return end

    local rawName = ResolveNameplateRawName(plate)
    if not rawName or rawName == "" then return end
    plate.wtRawName = rawName

    if ShouldTranslatePlayerName(rawName) then
        local fs = overlay.name
        if fs and fs.GetText then
            if plate.wtLastDisplay then
                local cur = fs:GetText()
                if cur then
                    local plain = NormalizeTruncatedNameplateName(cur)
                    if plain == rawName or OverheadDisplayMatchesRawName(cur, rawName) then
                        plate.wtLastDisplay = nil
                    end
                end
            end
            local current = fs:GetText() or ""
            if not (plate.wtLastDisplay and current == plate.wtLastDisplay) then
                local cached, found = WoWTranslate_CacheGet(NameCacheKey(rawName))
                local function applyNameDisplay(displayName)
                    if plate.wtRawName ~= rawName then return end
                    local formatted = FormatNameplateOverlayText(rawName, displayName)
                    if plate.wtLastDisplay ~= formatted then
                        ApplyNameplateNameText(fs, formatted, plate, rawName, nil)
                        plate.wtLastDisplay = formatted
                        if overlay.name and overlay.name.Show then overlay.name:Show() end
                    end
                end
                if found then
                    applyNameDisplay(cached)
                elseif not plate.wtResolvePending then
                    plate.wtResolvePending = true
                    ResolvePlayerDisplayName(rawName, function(displayName)
                        plate.wtResolvePending = nil
                        if plate.wtRawName ~= rawName then return end
                        if displayName then applyNameDisplay(displayName) end
                    end)
                end
            end
        end
    end
end

local function ResetNameplatePlateState(plate)
    if not plate then return end
    plate.wtRawName             = nil
    plate.wtLastDisplay         = nil
    plate.wtResolvePending      = nil
    plate.wtNextNameUpdate      = nil
    plate.wtLastGuildDisplay    = nil
    plate.wtGuildResolvePending = nil
    plate.wtPendingRawGuild     = nil
    plate.wtOOCClutterHidden    = nil
    plate.wtClutterFrames       = nil
    plate.wtNameDetachedForOOC  = nil
    if plate.wtGuildLine and plate.wtGuildLine.Hide then plate.wtGuildLine:Hide() end
end

-- ============================================================================
-- OOC HEALTHBAR HIDE + GUILD DISPLAY (ShaguPlates only)
-- ============================================================================

local function IsNameplateUnitInCombat(plate)
    if not UnitAffectingCombat then return true end
    local ok, c = pcall(UnitAffectingCombat, "player")
    return ok and c
end

-- ShaguPlates parents overlay.name under overlay.health; detach so the name
-- remains visible when the health bar is hidden out of combat.
local function EnsureOverlayNameDetached(parent)
    local overlay = GetNameplateOverlay(parent)
    if not overlay or not overlay.name then return end
    if not WoWTranslateDB or not WoWTranslateDB.nameplateHideHealthOOC then
        parent.wtNameDetachedForOOC = nil; return
    end
    if IsNameplateUnitInCombat(parent) then
        parent.wtNameDetachedForOOC = nil; return
    end
    if overlay.name:GetParent() ~= overlay then
        overlay.name:SetParent(overlay)
    end
    overlay.name:ClearAllPoints()
    overlay.name:SetPoint("TOP", overlay, "TOP", 0, 0)
    overlay.name:Show()
    parent.wtNameDetachedForOOC = true
end

-- Health bar, its backdrop, and level text — hidden together out of combat.
local function CollectNameplateClutterFrames(parent)
    local frames = {}
    local function add(f)
        if f and f.Hide and f.Show then table.insert(frames, f) end
    end
    local overlay = GetNameplateOverlay(parent)
    if overlay then
        local bar = overlay.health
        add(bar)
        if bar and bar.backdrop then add(bar.backdrop) end
        if overlay.level and overlay.level.Hide then add(overlay.level) end
    end
    return frames
end

local function SetNameplateClutterVisible(plate, visible)
    local frames = plate.wtClutterFrames
    for i = 1, table.getn(frames) do
        if visible then frames[i]:Show() else frames[i]:Hide() end
    end
    plate.wtOOCClutterHidden = not visible or nil
end

-- ============================================================================
-- OOC GUILD DISPLAY (ShaguPlates only)
-- ============================================================================

local wtNameplateGuildByPlayer = {}

local function LookupRawGuildForNameplate(rawName)
    if not rawName or rawName == "" then return nil end
    if wtNameplateGuildByPlayer[rawName] then return wtNameplateGuildByPlayer[rawName] end
    if ShaguPlates_playerDB and ShaguPlates_playerDB[rawName] then
        local g = ShaguPlates_playerDB[rawName].guild
        if g and g ~= "" then wtNameplateGuildByPlayer[rawName] = g; return g end
    end
    local unit = FindPlayerUnitByName(rawName)
    if unit and GetGuildInfo then
        local ok, guild = pcall(GetGuildInfo, unit)
        if ok and guild and guild ~= "" then
            wtNameplateGuildByPlayer[rawName] = guild; return guild
        end
    end
    return nil
end

local function FormatNameplateGuildLine(rawGuild, displayGuild)
    displayGuild = displayGuild or rawGuild
    if not displayGuild or displayGuild == "" then return nil end
    local plain = StripColorCodes(displayGuild) or displayGuild
    local line = "<" .. plain .. ">"
    if rawGuild and displayGuild ~= rawGuild then line = line .. "*" end
    return line
end

local function EnsureNameplateGuildFont(plate, nameFs)
    if plate.wtGuildLine and plate.wtGuildLine.SetText then return plate.wtGuildLine end
    local overlay = GetNameplateOverlay(plate)
    local parent = overlay or plate
    local anchor = (overlay and overlay.name and overlay.name.GetText and overlay.name) or nameFs
    if not anchor then return nil end
    local fs = parent:CreateFontString(nil, "OVERLAY")
    if anchor.GetFont and fs.SetFont then
        local font, size, flags = anchor:GetFont()
        local small = (size and size > 8) and (size - 2) or 10
        if font then fs:SetFont(font, small, flags) end
    end
    fs:SetPoint("TOP", anchor, "BOTTOM", 0, -2)
    plate.wtGuildLine = fs
    return fs
end

local function HideNameplateGuildLine(plate)
    if not plate then return end
    if plate.wtGuildLine and plate.wtGuildLine.Hide then plate.wtGuildLine:Hide() end
    plate.wtLastGuildDisplay    = nil
    plate.wtGuildResolvePending = nil
    plate.wtPendingRawGuild     = nil
end

local function UpdateNameplateGuildOOC(plate)
    if not plate then return end
    if not WoWTranslateDB or not WoWTranslateDB.enabled or not WoWTranslateDB.nameplateGuildOOC then
        HideNameplateGuildLine(plate); return
    end
    if WoWTranslateDB.disableWhileAfk and IsPlayerAFK() then
        HideNameplateGuildLine(plate); return
    end
    if IsNameplateUnitInCombat(plate) then
        HideNameplateGuildLine(plate); return
    end

    local rawName = plate.wtRawName
    if not rawName or rawName == "" then HideNameplateGuildLine(plate); return end
    if not IsNameplatePlayerForColor(plate, rawName) then
        HideNameplateGuildLine(plate); return
    end

    local nameFs = GetNameplateDisplayNameFont(plate)
    if not nameFs then return end

    EnsureOverlayNameDetached(plate)

    local guildFs = EnsureNameplateGuildFont(plate, nameFs)
    if not guildFs then return end

    local overlay = GetNameplateOverlay(plate)
    local guildAnchor = (overlay and overlay.name) or nameFs
    guildFs:ClearAllPoints()
    guildFs:SetPoint("TOP", guildAnchor, "BOTTOM", 0, -2)

    local rawGuild = LookupRawGuildForNameplate(rawName)
    if not rawGuild or rawGuild == "" then HideNameplateGuildLine(plate); return end
    plate.wtPendingRawGuild = rawGuild

    local function showLine(displayGuild)
        if (plate.wtRawName or "") ~= rawName then return end
        local line = FormatNameplateGuildLine(rawGuild, displayGuild)
        if not line then HideNameplateGuildLine(plate); return end
        if plate.wtLastGuildDisplay == line then
            if guildFs.IsShown then
                local s = guildFs:IsShown()
                if s == 1 or s == true then return end
            end
        end
        plate.wtLastGuildDisplay = line
        guildFs:SetText(line)
        guildFs:Show()
    end

    if WoWTranslateDB.translateGuildNames and WoWTranslate_ResolveGuildDisplayName then
        local cacheKey = NameCacheKey("guild:" .. rawGuild)
        local cached, found = WoWTranslate_CacheGet(cacheKey)
        if found then showLine(cached); return end
        if plate.wtGuildResolvePending == rawName then
            if plate.wtLastGuildDisplay then
                guildFs:SetText(plate.wtLastGuildDisplay); guildFs:Show()
            end
            return
        end
        plate.wtGuildResolvePending = rawName
        WoWTranslate_ResolveGuildDisplayName(rawGuild, function(displayGuild)
            plate.wtGuildResolvePending = nil
            showLine(displayGuild)
        end)
        return
    end

    showLine(rawGuild)
end

local function UpdateNameplateHealthbarVisibility(plate)
    if not plate then return end
    EnsureOverlayNameDetached(plate)
    if not plate.wtClutterFrames or table.getn(plate.wtClutterFrames) == 0 then
        plate.wtClutterFrames = CollectNameplateClutterFrames(plate)
    end
    if table.getn(plate.wtClutterFrames) > 0 then
        if not WoWTranslateDB or not WoWTranslateDB.nameplateHideHealthOOC then
            if plate.wtOOCClutterHidden then SetNameplateClutterVisible(plate, true) end
        elseif IsNameplateUnitInCombat(plate) then
            if plate.wtOOCClutterHidden then SetNameplateClutterVisible(plate, true) end
        else
            SetNameplateClutterVisible(plate, false)
        end
    end
    UpdateNameplateGuildOOC(plate)
end

-- ============================================================================

function WoWTranslate_OnNameplateUpdate(plate)
    plate = plate or this
    if not plate then return end
    if not GetNameplateOverlay(plate) then return end
    if not NameplateNameUpdateDue(plate) then return end
    UpdateNameplateFromPlate(plate)
    UpdateNameplateHealthbarVisibility(plate)
end

function WoWTranslate_OnNameplateShow(plate)
    plate = plate or this
    if not plate then return end
    ResetNameplatePlateState(plate)
end

local function HookShaguNameplates()
    local lib = ShaguTweaks and ShaguTweaks.libnameplate
    if not lib then return false end
    if not lib.wtWoWTranslateHooked then
        table.insert(lib.OnUpdate, function(plate)
            WoWTranslate_OnNameplateUpdate(plate)
        end)
        table.insert(lib.OnShow, function(plate)
            WoWTranslate_OnNameplateShow(plate)
        end)
        lib.wtWoWTranslateHooked = true
    end
    wtNameplateShaguHooked = true
    return true
end

local function HookShaguPlatesNameplates()
    if not ShaguPlates or not ShaguPlates.nameplates then return false end
    local np = ShaguPlates.nameplates
    if np.wtWoWTranslateWrapped then
        wtShaguPlatesHooked = true
        return true
    end
    local base = np.wtWoWTranslateBase or np.OnDataChanged
    if not base then return false end
    if not np.wtWoWTranslateBase then np.wtWoWTranslateBase = base end
    np.OnDataChanged = function(self, overlay)
        np.wtWoWTranslateBase(self, overlay)
        local parent = overlay and overlay.parent
        if not parent then return end
        if not WoWTranslateDB or not WoWTranslateDB.enabled then return end
        if not WoWTranslateDB.translateNameplates then return end
        if WoWTranslateDB.disableWhileAfk and IsPlayerAFK() then return end
        parent.wtNextNameUpdate = nil
        UpdateNameplateFromPlate(parent)
        UpdateNameplateHealthbarVisibility(parent)
    end
    np.wtWoWTranslateWrapped = true
    wtShaguPlatesHooked = true
    return true
end

-- ClassicAPI C_NamePlate event-driven + zero-allocation buffer fast-path (v1.24.3 [, buf])
local wtCapiNameplateFrame = nil
local wtCapiNameplateBuf = {}

local function RefreshClassicAPINameplates()
    if not (C_NamePlate and type(C_NamePlate.GetNamePlates) == "function") then return end
    if not WoWTranslateDB or not WoWTranslateDB.enabled or not WoWTranslateDB.translateNameplates then return end
    if WoWTranslateDB.disableWhileAfk and IsPlayerAFK() then return end
    local plates = C_NamePlate.GetNamePlates(false, wtCapiNameplateBuf)
    if not plates then return end
    for i = 1, table.getn(plates) do
        local plate = plates[i]
        if plate then
            plate.wtNextNameUpdate = nil
            WoWTranslate_OnNameplateUpdate(plate)
        end
    end
end

local function HookClassicAPINameplates()
    if not (C_NamePlate and type(C_NamePlate.GetNamePlateForUnit) == "function") then return false end
    if not wtCapiNameplateFrame then
        wtCapiNameplateFrame = CreateFrame("Frame")
        wtCapiNameplateFrame:RegisterEvent("NAME_PLATE_UNIT_ADDED")
        wtCapiNameplateFrame:SetScript("OnEvent", function()
            if not WoWTranslateDB or not WoWTranslateDB.enabled or not WoWTranslateDB.translateNameplates then return end
            if WoWTranslateDB.disableWhileAfk and IsPlayerAFK() then return end
            local plate = arg1 and C_NamePlate.GetNamePlateForUnit(arg1)
            if plate then
                WoWTranslate_OnNameplateShow(plate)
                plate.wtNextNameUpdate = nil
                WoWTranslate_OnNameplateUpdate(plate)
            end
        end)
    end
    RefreshClassicAPINameplates()
    return true
end

local function HookNameplates()
    if not WoWTranslateDB or not WoWTranslateDB.translateNameplates then return end
    HookShaguNameplates()
    HookShaguPlatesNameplates()
    HookClassicAPINameplates()
end
-- Forward reference: allows WoWTranslate_SetTranslateNameplates to hook ShaguPlates
-- when the feature is toggled on mid-session.
wtNameplateScanStart = HookNameplates

-- ============================================================================
-- GROUP FINDER (LFT) TRANSLATION
-- ============================================================================
-- Translates the title and description of each visible LFT group entry.
-- Hooks LFT_UpdateGroupsList (post-render); requires LFT addon to be loaded.
-- Gated on WoWTranslateDB.translateGroupFinder.

local lftHooked = false

-- After async translation resolves, find the entry frame still displaying
-- the same group and update the text widget.
local function LFT_ApplyTranslation(entryId, isTitle, translated)
    for i = 1, 8 do
        local btn = getglobal("LFTFrameGroupEntry"..i)
        if btn and btn:IsShown() and btn.data and btn.data.id == entryId then
            local suffix = isTitle and "Text" or "SubText"
            local widget = getglobal("LFTFrameGroupEntry"..i..suffix)
            if widget then widget:SetText(translated) end
        end
    end
end

-- Cache key scoped by target language (keeps raw text for "en" for full Hub/DBB/Meeting compat)
local function GetIncomingCacheKey(rawText, targetLang)
    if not targetLang or targetLang == "en" then
        return rawText
    end
    return targetLang .. "\2" .. rawText
end

-- Public Hub v2 helper: returns the cache key for the active (or specified) incoming target language.
function WoWTranslate_GetCacheKeyForTarget(rawText, targetLang)
    if not rawText then return nil end
    local lang = targetLang or (WoWTranslateDB and WoWTranslateDB.incomingToLang) or "en"
    return GetIncomingCacheKey(rawText, lang)
end

-- Check if partial glossary output has no foreign-script text remaining to send to the DLL.
-- Must scan ALL script families directly instead of calling DetectSourceLanguage(text),
-- because DetectSourceLanguage returns "ko" as soon as a single Korean glossary word is
-- substituted into a Chinese message (even when untranslated CJK characters remain!).
local function IsFullyTranslatedForTarget(text, targetLang)
    if not text or text == "" then return true end
    -- Ignore hyperlink URL placeholders ("http://ph.wt/N") when checking remaining scripts
    local clean = string.gsub(text, "[Hh][Tt][Tt][Pp][Ss]?://[Pp][Hh]%.[Ww][Tt]/%d+", "")
    local hasKorean   = false
    local hasHiragana = false
    local hasCJK      = false
    local hasRussian  = false

    local len = string.len(clean)
    for i = 1, len do
        local b = string.byte(clean, i)
        if b >= 234 and b <= 237 then
            hasKorean = true
        elseif b == 227 then
            local nb = string.byte(clean, i + 1)
            if nb then
                if nb >= 129 and nb <= 131 then hasHiragana = true
                elseif nb >= 144 and nb <= 191 then hasCJK = true
                elseif nb == 133 then hasKorean = true
                elseif nb == 132 then
                    local third = string.byte(clean, i + 2)
                    if third and third >= 176 then hasKorean = true end
                end
            end
        elseif b >= 228 and b <= 233 then
            hasCJK = true
        elseif b == 208 or b == 209 then
            hasRussian = true
        end
    end

    if targetLang == "ko" then
        return not (hasCJK or hasHiragana or hasRussian)
    elseif targetLang == "zh" then
        return not (hasKorean or hasHiragana or hasRussian)
    elseif targetLang == "ja" then
        return not (hasKorean or hasRussian)
    elseif targetLang == "ru" then
        return not (hasCJK or hasKorean or hasHiragana)
    end
    -- Latin-script targets ("en", "es", "de", "fr", "pt"): no CJK/Korean/Japanese/Cyrillic left
    return not (hasCJK or hasKorean or hasHiragana or hasRussian)
end

-- Public Hub v3 helper: reconstructs hyperlinks from rawText into a placeholder-bearing translation
-- (e.g. payloads delivered by ON_TRANSLATED).
function WoWTranslate_ReconstructMessage(rawText, translatedWithPlaceholders)
    if not translatedWithPlaceholders or translatedWithPlaceholders == "" then return translatedWithPlaceholders end
    if not rawText or not string.find(rawText, "|H", 1, true) then
        return translatedWithPlaceholders
    end
    local segments = SplitIntoSegments(rawText)
    return ReconstructMessage(segments, translatedWithPlaceholders)
end

-- Public Hub v3 helper: translates item links (by itemID via ItemEN/WDB) and plain-text
-- bracketed or abbreviated Chinese item names (ItemZH + Glossary fallback).
local function ReplaceItemLinkToEN(prefix, idStr, suffix)
    local itemId = tonumber(idStr)
    if not itemId then return prefix .. "[" .. suffix end
    -- Prefer static WoWTranslate_ItemEN first so zhCN clients still resolve English names
    local enName = (WoWTranslate_ItemEN and WoWTranslate_ItemEN[itemId])
        or (WoWTranslate_GetItemName and WoWTranslate_GetItemName(itemId))
    if enName and enName ~= "" then
        return prefix .. "[" .. enName .. "]|h"
    end
    return prefix .. "[" .. suffix
end

local function ReplaceBracketedZHItem(inner)
    if not inner or inner == "" then return "[]" end
    if WoWTranslate_ItemZH and WoWTranslate_ItemZH[inner] then
        return "[" .. WoWTranslate_ItemZH[inner] .. "]"
    end
    if WoWTranslate_CheckGlossaryExact then
        local exact = WoWTranslate_CheckGlossaryExact(inner)
        if exact then return "[" .. exact .. "]" end
    end
    if WoWTranslate_CheckGlossaryPartial then
        local partial = WoWTranslate_CheckGlossaryPartial(inner, true)
        if partial then return "[" .. partial .. "]" end
    end
    return "[" .. inner .. "]"
end

local function TranslatePlainENItemText(t)
    if not t or t == "" then return t end
    if string.find(t, "[", 1, true) then
        t = string.gsub(t, "%[([^%]]+)%]", ReplaceBracketedZHItem)
        -- If non-ASCII/CJK still remains outside brackets (e.g. "[SR] 龙牙"), translate it too
        if not IsFullyTranslatedForTarget(t, "en") and WoWTranslate_CheckGlossaryPartial then
            local p = WoWTranslate_CheckGlossaryPartial(t, true)
            if p then t = p end
        end
        return t
    end
    if WoWTranslate_ItemZH and WoWTranslate_ItemZH[t] then
        return WoWTranslate_ItemZH[t]
    end
    if WoWTranslate_CheckGlossaryExact then
        local exact = WoWTranslate_CheckGlossaryExact(t)
        if exact then return exact end
    end
    if WoWTranslate_CheckGlossaryPartial then
        local partial = WoWTranslate_CheckGlossaryPartial(t, true)
        if partial then return partial end
    end
    return t
end

function WoWTranslate_TranslateItemLinks(str, targetLang)
    if not str or str == "" then return str end
    local lang = targetLang or (WoWTranslateDB and WoWTranslateDB.incomingToLang) or "en"
    if lang ~= "en" then
        local sync = WoWTranslate_LookupSync(str, lang)
        return sync or str
    end
    if string.find(str, "|Hitem:", 1, true) then
        local out = string.gsub(str, "(|Hitem:(%d+)[^|]*|h)%[([^%]]-%]|h)", ReplaceItemLinkToEN)
        -- If any non-link foreign text remains alongside item links (incl. KO+CN mixed strings),
        -- translate only the plain-text segments without touching hyperlinks.
        if not IsFullyTranslatedForTarget(out, "en") then
            local segs = SplitIntoSegments(out)
            local parts = {}
            for i = 1, table.getn(segs) do
                local seg = segs[i]
                if seg.type == "text" and seg.content ~= "" then
                    parts[i] = TranslatePlainENItemText(seg.content)
                else
                    parts[i] = seg.content
                end
            end
            return table.concat(parts, "")
        end
        return out
    end
    return TranslatePlainENItemText(str)
end

-- Known hidden addon communication channels and wire-protocol prefixes.
-- Skipping these prevents WoWTranslate from wasting Google Translate quota on
-- machine-to-machine packets (e.g. Meeting:C:..., PWB:10610:...) broadcast over
-- numbered chat channels.
local ADDON_PROTOCOL_CHANNELS = {
    ["lft"] = true,
    ["meeting"] = true,
    ["pwb"] = true,
    ["ttrp"] = true,
    ["xtensionxtooltip2"] = true,
    ["atw"] = true,
}

local function IsAddonProtocolChannel(chanName)
    if not chanName or chanName == "" then return false end
    return ADDON_PROTOCOL_CHANNELS[string.lower(chanName)] == true
end

-- Standard English system/loot templates that only trigger CJK detection because
-- a player's character name contains Chinese characters (e.g. "风干猛男 has joined the raid group").
-- Skipping these avoids wasting hundreds of API calls per raid and mangling player names.
local EN_SYSTEM_TEMPLATES = {
    " has joined the raid group",
    " has left the raid group",
    " has joined the party",
    " has left the party",
    " has selected Need for:",
    " has selected Greed for:",
    " passed on:",
    "You have invited ",
    " receives loot:",
    "You receive loot:",
    " has come online",
    " has gone offline",
}

local function IsEnglishSystemTemplate(msg)
    if not msg or msg == "" then return false end
    for i = 1, table.getn(EN_SYSTEM_TEMPLATES) do
        if string.find(msg, EN_SYSTEM_TEMPLATES[i], 1, true) then
            return true
        end
    end
    return false
end

local function IsAddonProtocolPayload(msg)
    if not msg or msg == "" then return false end
    local c1 = string.byte(msg, 1)
    -- Fast first-byte pre-filter before prefix checks
    if c1 == 77 then -- 'M'
        if string.sub(msg, 1, 8) == "Meeting:" then return true end
    elseif c1 == 80 then -- 'P'
        if string.sub(msg, 1, 4) == "PWB:" then return true end
    elseif c1 == 84 then -- 'T'
        if string.sub(msg, 1, 5) == "TTRP:" then return true end
    elseif c1 == 76 then -- 'L'
        if string.sub(msg, 1, 4) == "LFT:" then return true end
    elseif c1 == 65 then -- 'A'
        if string.sub(msg, 1, 4) == "ATW:" then return true end
    elseif c1 == 75 then -- 'K'
        if string.sub(msg, 1, 4) == "KTM:" then return true end
    elseif c1 == 66 then -- 'B'
        if string.sub(msg, 1, 3) == "BW:" then return true end
    end
    return false
end

-- Hub v3.1 Same-Frame / 2s Burst Memo:
-- When ChatFrame1, ChatFrame2, DBB, Meeting, and XyTracker all inspect the exact same
-- incoming World/Raid chat line within 2 seconds, calls #2..#5 hit O(1) memo instead of
-- re-running DetectSourceLanguage + SplitIntoSegments + PreprocessIncoming + Glossary.
local BURST_MEMO_MAX = 16
local BURST_MEMO_TTL = 2.0
local burstMemo      = {}
local burstMemoKeys  = {}

-- cacheKey = nil forgets everything (after the player changed a rule).
function WoWTranslate_InvalidateBurstMemo(cacheKey)
    for k, m in pairs(burstMemo) do
        if not cacheKey or m.cacheKey == cacheKey then burstMemo[k] = nil end
    end
end

local function PutBurstMemo(memoKey, resolved, status, ctx, cacheKey)
    if not burstMemo[memoKey] then
        table.insert(burstMemoKeys, memoKey)
        if table.getn(burstMemoKeys) > BURST_MEMO_MAX then
            burstMemo[table.remove(burstMemoKeys, 1)] = nil
        end
    end
    burstMemo[memoKey] = { ts = GetTime(), resolved = resolved, status = status, ctx = ctx, cacheKey = cacheKey }
end

-- Drop the "[... WoWTranslate ...]" tag another user of this addon put in front.
local function StripTranslatorTag(text)
    local p = string.find(text, "WoWTranslate", 1, true)
    if p and p <= 50 and string.find(text, "^%s*%[") then
        local close = string.find(text, "]", p, true)
        if close then
            local stripped = string.gsub(string.sub(text, close + 1), "^%s+", "")
            if stripped ~= "" then return stripped end
        end
    end
    return text
end

-- "same text?" test: the server handed the message back unchanged, so it was in
-- the target language already.
local function SameText(a, b)
    local function norm(x)
        x = string.gsub(string.lower(x or ""), "%s+", " ")
        x = string.gsub(x, "^ ", "")
        x = string.gsub(x, " $", "")
        return x
    end
    return norm(a) == norm(b)
end

-- Auto-detected lines that turned out to need no translation (this session).
local unchangedLines = {}
local unchangedCount = 0

-- Everything that can be answered without the server. Used by the chat hook and
-- by every public function below. Returns
--   text, status      "cache" | "glossary" | "fix"       translated
--                     "same_lang" | "no_text" | "addon_protocol" | "skipped"
--                                                         leave the line alone
--   nil, "need_api", ctx                                  ask TranslateContext
-- allowAuto: also handle languages without a script of their own (/wt auto).
--
-- Order: skip rules, own dictionary, phrase fixes, cache, shorthand + glossary,
-- names. Glossary terms and names go to the server as tokens and come back as
-- the exact term.
local function ResolveIncomingSyncInternal(rawText, saveGlossaryQuiet, overrideTargetLang, allowAuto)
    if not rawText or rawText == "" then return nil, "empty", nil end
    if IsAddonProtocolPayload(rawText) then return rawText, "addon_protocol", nil end
    if IsEnglishSystemTemplate(rawText) then return rawText, "same_lang", nil end

    rawText = StripTranslatorTag(rawText)
    local targetLang = overrideTargetLang or (WoWTranslateDB and WoWTranslateDB.incomingToLang) or "en"
    local cacheKey = GetIncomingCacheKey(rawText, targetLang)
    local memoKey = (allowAuto and "a" or "n") .. targetLang .. "\2" .. rawText

    -- Several chat windows and addons ask for the same line within moments.
    local m = burstMemo[memoKey]
    if m then
        if (GetTime() - m.ts) <= BURST_MEMO_TTL then return m.resolved, m.status, m.ctx end
        burstMemo[memoKey] = nil
    end
    local function done(resolved, status, ctx)
        PutBurstMemo(memoKey, resolved, status, ctx, cacheKey)
        return resolved, status, ctx
    end

    local typed = TextForDetection(rawText)
    if WoWTranslate_Fixes.HasSkipPrefix(typed) or WoWTranslate_Fixes.IsSkipped(typed) then
        return done(rawText, "skipped")
    end

    -- Which language?
    local lang = DetectSourceLanguage(typed)
    if lang == targetLang or (lang and lang ~= "en" and IsEmoteOnly(typed)) then lang = nil end
    if not lang and allowAuto then
        local script = DetectScript(typed)
        -- a language with its own script that is unticked in the settings stays off
        if (not script or script == "en") and not unchangedLines[cacheKey] and AutoDetectWants(typed) then
            lang = "auto"
        end
    end
    -- What the player added themselves counts in any language.
    if not lang and ((type(WoWTranslateDict) == "table" and WoWTranslateDict[cacheKey])
        or (targetLang == "en" and WoWTranslate_Fixes.IsOwn(typed))) then
        lang = "auto"
    end
    if not lang then return done(rawText, "same_lang") end

    local segments = SplitIntoSegments(rawText)
    local function answer(text, status)
        return done(ReconstructMessage(segments, text), status)
    end
    local function glossaryAnswer(text)
        WoWTranslate_CacheSave(cacheKey, text, saveGlossaryQuiet)
        return answer(text, "glossary")
    end

    -- What the player taught the addon, then earlier translations
    local own = type(WoWTranslateDict) == "table" and WoWTranslateDict[cacheKey]
    if not own and targetLang == "en" then
        local fixed = WoWTranslate_Fixes.Lookup(rawText)
        if fixed then return done(fixed, "fix") end
    end
    local cached, found = WoWTranslate_CacheGet(cacheKey)
    if found and cached and cached ~= ""
        and not (WoWTranslate_CacheIsBasic(cacheKey) and WoWTranslate_API.HasModel()) then
        if WoWTranslate_API.TrackCacheHit then WoWTranslate_API.TrackCacheHit(string.len(rawText)) end
        return answer(cached, "cache")
    end

    local plainText = BuildTranslatableText(segments)
    if not string.find(TextForDetection(plainText), "[%a\128-\255]") then return done(rawText, "no_text") end

    local ctx = {
        rawText = rawText, targetLang = targetLang, detectedLang = lang,
        cacheKey = cacheKey, segments = segments, plainText = plainText,
        textToTranslate = plainText,
    }

    if lang == "zh" and targetLang == "en" then
        local exact = WoWTranslate_CheckGlossaryExact(plainText)
        if exact then return glossaryAnswer(exact) end
        plainText = PreprocessIncoming(plainText)
        if IsFullyTranslatedForTarget(plainText, "en") then return glossaryAnswer(plainText) end
        exact = WoWTranslate_CheckGlossaryExact(plainText)
        if exact then return glossaryAnswer(exact) end
        local prep = WoWTranslate_GlossaryPrepare(plainText)
        if prep and prep.done then return glossaryAnswer(prep.text) end
        local middle
        ctx.head, middle, ctx.tail = WoWTranslate_GlossaryClauses(plainText)
        if ctx.head or ctx.tail then prep = WoWTranslate_GlossaryPrepare(middle) end
        ctx.textToTranslate = prep and prep.tokenText or middle
        ctx.glossary = prep
        ctx.sentence = PreprocessIncoming(ctx.plainText, true)
    elseif lang == "en" and targetLang == "zh" then
        local exact = WoWTranslate_CheckOutGlossaryExact(plainText)
        if exact then return glossaryAnswer(exact) end
        local direct, protected, terms = WoWTranslate_CheckOutGlossaryPartial(plainText)
        if direct then
            ctx.textToTranslate, ctx.langTerms, ctx.langDirect = protected, terms, direct
        end
    elseif lang ~= "auto" and WoWTranslate_HasLangGlossary(targetLang, lang) then
        if targetLang ~= "en" and lang ~= "en" then
            plainText = WoWTranslate_PreprocessForLang(plainText, targetLang)
            ctx.textToTranslate = plainText
        end
        local exact = WoWTranslate_CheckLangGlossaryExact(plainText, targetLang, lang)
        if exact then return glossaryAnswer(exact) end
        local direct, protected, terms = WoWTranslate_CheckLangGlossaryPartial(plainText, targetLang, lang)
        if direct then
            if lang ~= "en" and IsFullyTranslatedForTarget(direct, targetLang) then return glossaryAnswer(direct) end
            ctx.textToTranslate, ctx.langTerms, ctx.langDirect = protected or direct, terms, direct
        end
    end

    -- WoW names would come back as ordinary words ("Gilneas" -> "gilding")
    if targetLang == "en" then
        ctx.textToTranslate, ctx.names = WoWTranslate_Names.Protect(ctx.textToTranslate)
    end
    return done(nil, "need_api", ctx)
end

-- A glossary token got lost in translation: translate the pieces between the
-- terms one by one instead (the terms themselves are never sent).
local function TranslatePieces(ctx, priority, scopeId, finish)
    local segs = ctx.glossary.segs
    local out = {}
    local waitingFor, issued, failed = 0, false, nil
    local function check()
        if not issued or waitingFor > 0 then return end
        if failed then finish(nil, failed) return end
        finish(WoWTranslate_GlossaryTidy(WoWTranslate_GlossaryJoin(out)))
    end
    for i, seg in ipairs(segs) do
        if seg.kind == "raw" and ContainsLanguageChars(seg.text, "zh") then
            local slot = i
            local text, names = WoWTranslate_Names.Protect(seg.text)
            waitingFor = waitingFor + 1
            local answered = false
            local function receive(translation, err)
                if answered then return end
                answered = true
                if translation and names then translation = WoWTranslate_Names.Restore(translation, names) end
                if translation then
                    out[slot] = string.gsub(translation, "^%s+", "")
                else
                    failed = err or "name lost in translation"
                end
                waitingFor = waitingFor - 1
                check()
            end
            local ok, reason = WoWTranslate_API.Translate(text, receive, "zh", priority, scopeId)
            if not ok then receive(nil, reason) end
        else
            out[i] = string.gsub(seg.text, "^%s+", "")
        end
    end
    issued = true
    check()
end

-- Ask the server for a line ResolveIncomingSyncInternal could not answer.
-- callback(finalText, err) runs exactly once; finalText is nil when the original
-- should stay (err is nil if it simply needed no translation).
-- Returns ok, reason like WoWTranslate_API.Translate.
local function TranslateContext(ctx, callback, priority, scopeId)
    local answered, basic, byModel = false, nil, false
    local function finish(text, err)
        if answered then return end
        answered = true
        if text and text ~= "" then
            if not byModel and (ctx.head or ctx.tail) then text = WoWTranslate_GlossaryAround(ctx.head, text, ctx.tail) end
            WoWTranslate_CacheSave(ctx.cacheKey, text, nil, basic)
            callback(ReconstructMessage(ctx.segments, text), nil)
        else
            callback(nil, err)
        end
    end

    if ctx.sentence and not ctx.noModel then
        if WoWTranslate_API.HasModel() then
            local ok, reason = WoWTranslate_API.TranslateWithModel(ctx.sentence, WoWTranslate_GlossaryWords(ctx.sentence),
                function(text, err, useOther)
                    if useOther then
                        ctx.noModel = true
                        TranslateContext(ctx, callback, priority, scopeId)
                        return
                    end
                    byModel = true
                    finish(text, err)
                end, priority, scopeId)
            if not ok then finish(nil, reason) end
            return ok, reason
        end
    end
    if ctx.sentence and not WoWTranslate_API.HasModel() then basic = true end

    local ok, reason = WoWTranslate_API.Translate(ctx.textToTranslate, function(translation, err)
        if not translation or translation == "" then finish(nil, err or "empty answer") return end
        if ctx.names then
            translation = WoWTranslate_Names.Restore(translation, ctx.names)
            if not translation then
                DebugLog("Name token lost - showing original")
                finish(nil, nil)
                return
            end
        end
        if ctx.glossary then
            translation = WoWTranslate_GlossaryDropAt(translation, ctx.textToTranslate)
            local resolved = not WoWTranslate_GlossaryDropped(translation, ctx.glossary)
                and WoWTranslate_GlossaryResolve(translation, ctx.glossary.terms)
            if not resolved then
                DebugLog("Glossary token lost - translating piece by piece")
                TranslatePieces(ctx, priority, scopeId, finish)
                return
            end
            translation = resolved
        elseif ctx.langTerms then
            translation = WoWTranslate_RestoreGlossaryPlaceholders(translation, ctx.langTerms, ctx.langDirect)
        end
        if ctx.detectedLang == "auto" and SameText(translation, ctx.plainText) then
            if unchangedCount >= 300 then unchangedLines, unchangedCount = {}, 0 end
            unchangedLines[ctx.cacheKey] = true
            unchangedCount = unchangedCount + 1
            WoWTranslate_InvalidateBurstMemo(ctx.cacheKey)
            finish(nil, nil)
            return
        end
        finish(translation)
    end, ctx.detectedLang, priority, scopeId)
    if not ok then finish(nil, reason) end
    return ok, reason
end

-- Public Hub v2/v3 API: synchronous lookup (cache + glossary).
-- Returns: translatedText, true   or   nil, false when the server is needed.
function WoWTranslate_LookupSync(rawText, targetLang)
    local resolved, status = ResolveIncomingSyncInternal(rawText, true, targetLang)
    if resolved and (status == "cache" or status == "glossary" or status == "fix") then
        return resolved, true
    end
    return nil, false
end

-- Public Hub v3 API for companion addons (DifficultBulletinBoard, Meeting).
-- Returns (text, status) at once when no request is needed; otherwise queues one
-- request and returns (nil, "queued" | "dedup_attached" | reason it was refused).
function WoWTranslate_ResolveOrQueue(rawText, callback, priority, scopeId)
    local resolved, status, ctx = ResolveIncomingSyncInternal(rawText, true)
    if resolved then return resolved, status end
    if status ~= "need_api" or not ctx then return nil, status end
    if not WoWTranslate_API.IsAvailable() then return nil, "dll_unavailable" end

    local queued = true
    local ok, reason = TranslateContext(ctx, function(text, err)
        if queued and callback then callback(text, err) end
    end, priority or "LOW", scopeId)
    queued = ok
    if ok then return nil, (reason == "dedup_attached") and "dedup_attached" or "queued" end
    return nil, reason
end

-- Public Hub v2 API. Returns: handled (boolean), status
function WoWTranslate_TranslateExternal(rawText, callback, priority)
    local syncText, status = WoWTranslate_ResolveOrQueue(rawText, callback, priority)
    if syncText then
        if callback then callback(syncText, nil) end
        return true, status
    end
    if status == "queued" or status == "dedup_attached" then return true, status end
    if callback then callback(nil, status) end
    return false, status
end

local function LFT_TranslateField(entryId, rawText, isTitle)
    if not rawText or rawText == "" then return end
    local text, status = WoWTranslate_ResolveOrQueue(rawText, function(translated)
        if translated then LFT_ApplyTranslation(entryId, isTitle, translated) end
    end, "LOW")
    if text and (status == "cache" or status == "glossary" or status == "fix") then
        LFT_ApplyTranslation(entryId, isTitle, text)
    end
end

local function LFT_ScanVisibleEntries()
    if not WoWTranslateDB or not WoWTranslateDB.translateGroupFinder then return end
    if not WoWTranslateDB.enabled then return end
    for i = 1, 8 do
        local btn = getglobal("LFTFrameGroupEntry"..i)
        if btn and btn:IsShown() and btn.data then
            local entry = btn.data
            LFT_TranslateField(entry.id, entry.title, true)
            LFT_TranslateField(entry.id, entry.description, false)
        end
    end
end

local function HookLFT()
    if lftHooked then return end
    if not LFT_UpdateGroupsList then return end
    local originalUpdate = LFT_UpdateGroupsList
    LFT_UpdateGroupsList = function()
        originalUpdate()
        LFT_ScanVisibleEntries()
    end
    lftHooked = true
end

function WoWTranslate_SetTranslateGroupFinder(enabled)
    if WoWTranslateDB then
        WoWTranslateDB.translateGroupFinder = enabled
    end
    if enabled then
        HookLFT()
        -- Refresh visible entries if LFT is open
        if LFTFrame and LFTFrame:IsShown() then
            LFT_ScanVisibleEntries()
        end
    end
end

-- ============================================================================
local function HookGameTooltip()
    if not GameTooltip then return end
    if GameTooltip.WoWTranslateTooltipHooked then return end
    GameTooltip.WoWTranslateOrigSetUnit = GameTooltip.SetUnit
    if GameTooltip.SetHyperlink then
        GameTooltip.WoWTranslateOrigSetHyperlink = GameTooltip.SetHyperlink
    end
    GameTooltip.WoWTranslateTooltipHooked = true
    local origSetUnit = GameTooltip.WoWTranslateOrigSetUnit
    function GameTooltip:SetUnit(unit)
        ClearTooltipNameHeader(GameTooltip)
        GameTooltip.wtUnit = unit
        GameTooltip.wtPlayerName = nil
        GameTooltip.wtNameResolvePending = nil
        if unit and UnitExists(unit) and UnitIsPlayer(unit) then
            GameTooltip.wtPlayerName = UnitName(unit)
        end
        if origSetUnit then return origSetUnit(self, unit) end
    end
    if GameTooltip.WoWTranslateOrigSetHyperlink then
        local origSetHyperlink = GameTooltip.WoWTranslateOrigSetHyperlink
        function GameTooltip:SetHyperlink(link)
            ClearTooltipNameHeader(GameTooltip)
            GameTooltip.wtUnit = nil
            GameTooltip.wtPlayerName = ParsePlayerHyperlink(link)
            GameTooltip.wtNameResolvePending = nil
            if origSetHyperlink then return origSetHyperlink(self, link) end
        end
    end
    if not wtTooltipFrame then wtTooltipFrame = getglobal("WoWTranslateTooltipFrame") end
    if not wtTooltipFrame then
        wtTooltipFrame = CreateFrame("Frame", "WoWTranslateTooltipFrame", GameTooltip)
        local function DeferUpdateGameTooltip()
            if not TooltipIsShown(GameTooltip) then return end
            if GameTooltip.wtAddedNameLine or GameTooltip.wtNameResolvePending then return end
            UpdateTooltipPlayerNames(GameTooltip)
        end
        local function ArmTooltipDefer()
            wtTooltipFrame.elapsed = 0
            wtTooltipFrame:SetScript("OnUpdate", function()
                if not TooltipIsShown(GameTooltip) then
                    wtTooltipFrame.elapsed = 0
                    wtTooltipFrame:SetScript("OnUpdate", nil)
                    return
                end
                if GameTooltip.wtAddedNameLine or GameTooltip.wtNameResolvePending then
                    wtTooltipFrame:SetScript("OnUpdate", nil)
                    return
                end
                wtTooltipFrame.elapsed = wtTooltipFrame.elapsed + arg1
                if wtTooltipFrame.elapsed < 0.4 then return end
                wtTooltipFrame:SetScript("OnUpdate", nil)
                DeferUpdateGameTooltip()
            end)
        end
        wtTooltipFrame:SetScript("OnShow", function() ArmTooltipDefer() end)
        if not GameTooltip.WoWTranslateOrigOnHide then
            GameTooltip.WoWTranslateOrigOnHide = GameTooltip:GetScript("OnHide")
        end
        local origOnHide = GameTooltip.WoWTranslateOrigOnHide
        GameTooltip:SetScript("OnHide", function()
            ClearTooltipNameHeader(GameTooltip)
            GameTooltip.wtUnit = nil
            GameTooltip.wtPlayerName = nil
            GameTooltip.wtNameResolvePending = nil
            if origOnHide then origOnHide() end
        end)
    end
end

local function HookItemRefTooltip()
    if not ItemRefTooltip then return end
    if ItemRefTooltip.WoWTranslateTooltipHooked then return end
    if ItemRefTooltip.SetHyperlink then
        ItemRefTooltip.WoWTranslateOrigSetHyperlink = ItemRefTooltip.SetHyperlink
    end
    ItemRefTooltip.WoWTranslateTooltipHooked = true
    if ItemRefTooltip.WoWTranslateOrigSetHyperlink then
        local origSetHyperlink = ItemRefTooltip.WoWTranslateOrigSetHyperlink
        function ItemRefTooltip:SetHyperlink(link)
            ClearTooltipNameHeader(ItemRefTooltip)
            ItemRefTooltip.wtUnit = nil
            ItemRefTooltip.wtPlayerName = ParsePlayerHyperlink(link)
            ItemRefTooltip.wtNameResolvePending = nil
            if origSetHyperlink then return origSetHyperlink(self, link) end
        end
    end
    local refFrame = getglobal("WoWTranslateItemRefTooltipFrame")
    if not refFrame then
        refFrame = CreateFrame("Frame", "WoWTranslateItemRefTooltipFrame", ItemRefTooltip)
        refFrame:SetScript("OnShow", function()
            refFrame.elapsed = 0
            refFrame:SetScript("OnUpdate", function()
                if not TooltipIsShown(ItemRefTooltip) then
                    refFrame:SetScript("OnUpdate", nil); return
                end
                if ItemRefTooltip.wtAddedNameLine or ItemRefTooltip.wtNameResolvePending then
                    refFrame:SetScript("OnUpdate", nil); return
                end
                refFrame.elapsed = refFrame.elapsed + arg1
                if refFrame.elapsed < 0.25 then return end
                refFrame:SetScript("OnUpdate", nil)
                UpdateTooltipPlayerNames(ItemRefTooltip)
            end)
        end)
        if not ItemRefTooltip.WoWTranslateOrigOnHide then
            ItemRefTooltip.WoWTranslateOrigOnHide = ItemRefTooltip:GetScript("OnHide")
        end
        local refOrigOnHide = ItemRefTooltip.WoWTranslateOrigOnHide
        ItemRefTooltip:SetScript("OnHide", function()
            ClearTooltipNameHeader(ItemRefTooltip)
            ItemRefTooltip.wtPlayerName = nil
            ItemRefTooltip.wtNameResolvePending = nil
            if refOrigOnHide then refOrigOnHide() end
        end)
    end
end

local function HookTooltips()
    HookGameTooltip()
    HookItemRefTooltip()
    HookNameplates()
end

-- ============================================================================
-- OUTGOING TOGGLE BUTTON
-- ============================================================================
local outgoingButton = nil

local function UpdateOutgoingButton()
    if not outgoingButton then return end
    if WoWTranslateDB and WoWTranslateDB.outgoingEnabled then
        outgoingButton:Look(WoWTranslate_Kit.ACCENT)
        outgoingButton:SetText("|cFFFFD100Sending|r |cFF7FE08AOn|r")
    else
        outgoingButton:Look(WoWTranslate_Kit.WINDOW)
        outgoingButton:SetText("|cFF9E9EA3Sending|r |cFFFF7070Off|r")
    end
end

local function CreateOutgoingButton()
    if outgoingButton then return end
    local f = CreateFrame("Button", "WoWTranslateOutgoingButton", UIParent)
    outgoingButton = f
    f:SetWidth(74)
    f:SetHeight(20)
    f:SetFrameStrata("HIGH")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    local Kit = WoWTranslate_Kit
    Kit.Box(f, Kit.WINDOW)

    local pos = WoWTranslateDB and WoWTranslateDB.outgoingButtonPos or { x=100, y=100 }
    f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", pos.x, pos.y)

    f.label = Kit.Text(f, nil, nil, "")
    f.label:SetPoint("CENTER", f, "CENTER", 0, 0)

    f:SetScript("OnClick", function()
        WoWTranslate_SetOutgoingEnabled(not (WoWTranslateDB and WoWTranslateDB.outgoingEnabled))
    end)
    f:SetScript("OnDragStart", function() f:StartMoving() end)
    f:SetScript("OnDragStop", function()
        f:StopMovingOrSizing()
        local x = f:GetLeft()
        local y = f:GetBottom()
        if WoWTranslateDB then
            WoWTranslateDB.outgoingButtonPos = { x = x, y = y }
        end
    end)

    -- Expose SetText on the frame so UpdateOutgoingButton works cleanly.
    function f:SetText(text) self.label:SetText(text) end

    if WoWTranslateDB and WoWTranslateDB.showOutgoingButton == false then
        f:Hide()
    else
        f:Show()
    end
    UpdateOutgoingButton()
end

local function ApplyOutgoingButtonVisibility()
    if not outgoingButton then return end
    if WoWTranslateDB and WoWTranslateDB.showOutgoingButton == false then
        outgoingButton:Hide()
    else
        outgoingButton:Show()
    end
end

-- ============================================================================
-- CHAT FRAME HOOK
-- ============================================================================
-- Each chat window's OnEvent script is wrapped. The wrapper lets the client build
-- the line as usual and catches it on its way into the window, so channel tags,
-- names and timestamps of the client and other addons stay as they are.
--
-- Functions live in the table Hook: one closure in Lua 5.0 may only refer to 32
-- outside locals.
local Hook = {
    waiting = {},          -- message -> { sinks } for lines the server is working on
    calls = 0,             -- how often a hooked window got a chat line (/wt hooktest)
    dllWarned = false,
    errorWarned = false,
    wimUser = nil, wimText = nil, wimTime = 0,
}
local REVEAL_AFTER = 10    -- seconds until a held-back original is shown anyway

local DEFAULT_INCOMING_TAG = "[WT]"
local DEFAULT_INCOMING_TAG_COLOR = "00FFFF"

local function IsValidHexColor(str)
    return type(str) == "string" and string.find(str, "^%x%x%x%x%x%x$") ~= nil
end

function Hook.TagColor()
    local color = WoWTranslateDB.incomingTagColor
    return IsValidHexColor(color) and color or DEFAULT_INCOMING_TAG_COLOR
end

function Hook.ColorBody(body, colorHex)
    local hex = WoWTranslateDB.translationColor
    if WoWTranslateDB.translationColorFollow then hex = colorHex end
    if not IsValidHexColor(hex) then return body end
    -- links end with |r, which would also end our colour
    return "|cFF" .. hex .. string.gsub(body, "|r", "|r|cFF" .. hex) .. "|r"
end

-- Replace mode: the client's own line with only the message swapped.
-- Returns nil when the message cannot be found in the line.
function Hook.ReplacedLine(line, message, body, sender, senderName)
    local s, e, pos = nil, nil, 1
    while true do           -- last occurrence: the text may also be the sender's name
        local a, b = string.find(line, message, pos, true)
        if not a then break end
        s, e, pos = a, b, a + 1
    end
    local header, tail = nil, ""
    if s then
        header, tail = string.sub(line, 1, s - 1), string.sub(line, e + 1)
    else
        header = SplitHeaderAndMessage(line)
        if header == "" then return nil end
    end
    if sender and senderName and senderName ~= sender then
        local a, b = string.find(header, "[" .. sender .. "]", 1, true)
        if a then
            header = string.sub(header, 1, a) .. senderName .. string.sub(header, b)
        end
    end
    return "|cFF" .. Hook.TagColor() .. (WoWTranslateDB.incomingPrefix or DEFAULT_INCOMING_TAG) .. "|r"
        .. header .. Hook.ColorBody(body, nil) .. tail
end

-- Append mode: a line of our own below the original.
function Hook.OwnLine(info, body, senderName)
    local tag = GetChannelTag(info.event, info.channelString)
    local colorHex = GetChatTypeColorHex(info.event, info.channelString)
    local custom = WoWTranslateDB.incomingPrefix
    local prefix
    if custom and custom ~= DEFAULT_INCOMING_TAG then
        prefix = "|cFF" .. Hook.TagColor() .. custom .. "|r"
    elseif colorHex and string.sub(tag, 1, 3) == "WT-" then
        prefix = "|cFF" .. Hook.TagColor() .. "[WT-|r|cFF" .. colorHex .. string.sub(tag, 4) .. "]|r"
    else
        prefix = "|cFF" .. Hook.TagColor() .. "[" .. tag .. "]|r"
    end
    return prefix .. " " .. BuildSenderPrefix(info.sender, senderName, info.channel, nil)
        .. Hook.ColorBody(body, colorHex)
end

-- Example lines for the settings window, made by the same code as the real ones:
-- { { text, r, g, b }, ... }
function WoWTranslate_PreviewLines()
    local lines = {}
    local function example(ev, chatType, channel, header, sender, message, english, r, g, b)
        local color = ChatTypeInfo and ChatTypeInfo[chatType]
        if color and color.r then r, g, b = color.r, color.g, color.b end
        local line = header .. "|Hplayer:" .. sender .. "|h[" .. sender .. "]|h: " .. message
        local info = { event = ev, channel = channel, message = message, sender = sender }
        if WoWTranslateDB.replaceMode then
            table.insert(lines, { Hook.ReplacedLine(line, message, english, sender, sender), r, g, b })
        else
            table.insert(lines, { line, r, g, b })
            table.insert(lines, { Hook.OwnLine(info, english, sender), 1, 1, 1 })
        end
    end
    example("CHAT_MSG_GUILD", "GUILD", "GUILD", "[Guild] ", "Meilin", "今晚熔火之心开团",
        "Molten Core raid tonight", 0.25, 1, 0.25)
    example("CHAT_MSG_SAY", "SAY", "SAY", "", "Haoran", "38=2，来个治疗",
        "38/40 (need 2), a healer please", 1, 1, 1)
    example("CHAT_MSG_YELL", "YELL", "YELL", "", "Sorin", "谢谢大家", "Thanks everyone", 1, 0.25, 0.25)
    return lines
end

-- One window waiting for one translated line. body = nil shows the original.
function Hook.Deliver(sink, body)
    local held = sink.held
    sink.held = nil
    if not body then
        if held then sink.add(sink.frame, held[1], held[2], held[3], held[4], held[5], held[6]) end
        return
    end
    local info = sink.info
    ResolvePlayerDisplayName(info.sender, function(senderName)
        if held then
            local line = Hook.ReplacedLine(held[1], info.message, body, info.sender, senderName)
                or Hook.OwnLine(info, body, senderName)
            sink.add(sink.frame, line, held[2], held[3], held[4], held[5], held[6])
        elseif sink.wim then
            WIM_PostMessage(info.sender, Hook.OwnLine(info, body, senderName), 3)
        else
            sink.frame:AddMessage(Hook.OwnLine(info, body, senderName))
        end
    end)
end

-- Is this event a chat line the player wants translated? Returns nil if not.
function Hook.Wanted(ev, message, sender, channelString)
    local db = WoWTranslateDB
    if not db or not db.enabled or not message or message == "" then return nil end
    local channel = EVENT_TO_CHANNEL[ev]
    local own = false
    if ev == "CHAT_MSG_WHISPER_INFORM" then
        channel, own = "WHISPER", true
    end
    -- Anything else (loot, combat, spell lines) is game log text, not chat.
    if not channel and not (SYSTEM_EVENTS[ev] and db.translateSystemMessages) then return nil end
    if db.disableWhileAfk and IsPlayerAFK() then return nil end
    if string.sub(message, 1, 1) == "#" or IsAddonProtocolPayload(message) then return nil end

    if channel then
        local setting = channel
        local rule = nil
        if channel == "CHANNEL" and channelString then
            local name = string.gsub(channelString, "^%d+%.%s*", "")
            if IsAddonProtocolChannel(name) then return nil end
            rule = WoWTranslate_GetCustomChannel(name)
            if string.find(string.lower(name), "^english") then setting = "ENGLISH" end
        end
        if rule and rule.incoming ~= nil then
            if not rule.incoming then return nil end
        elseif db.incomingChannels and not db.incomingChannels[setting] then
            return nil
        end
    end
    if sender and sender == UnitName("player") then own = true end
    return {
        event = ev, channel = channel, channelString = channelString,
        message = message, sender = sender,
        auto = (db.autoDetect and channel and not own) and true or false,
    }
end

-- ClassicAPI: remember the sender's class for coloured names
function Hook.NoteClass(sender)
    if not sender or sender == "" or chatClassByName[sender]
        or type(GetCurrentChatGUID) ~= "function" or type(GetPlayerInfoByGUID) ~= "function" then
        return
    end
    local guid = GetCurrentChatGUID()
    if guid then
        local _, class = GetPlayerInfoByGUID(guid)
        if class and class ~= "" then chatClassByName[sender] = class end
    end
end

-- WIM keeps whispers out of the chat windows; the translation goes to its window.
function Hook.WimTakes(info)
    if info.channel ~= "WHISPER" or not info.sender or info.sender == "" then return false end
    if type(WIM_Data) ~= "table" or not WIM_Data.enableWIM or WIM_Data.supressWisps == false
        or type(WIM_PostMessage) ~= "function" then
        return false
    end
    local now = GetTime()
    if Hook.wimUser == info.sender and Hook.wimText == info.message and now - Hook.wimTime < 0.25 then
        return false           -- already done for another chat window
    end
    Hook.wimUser, Hook.wimText, Hook.wimTime = info.sender, info.message, now
    return true
end

function Hook.Request(ctx, info, sink)
    local key = (info.auto and "a" or "n") .. ctx.cacheKey
    local entry = Hook.waiting[key]
    if entry then              -- another window or player with the same text
        table.insert(entry, sink)
        return
    end
    entry = { sink }
    Hook.waiting[key] = entry
    TranslateContext(ctx, function(body, err)
        if Hook.waiting[key] == entry then Hook.waiting[key] = nil end
        if body then
            Hook.errorWarned = false
        elseif err then
            DebugLog("Translation error:", err)
        end
        for i = 1, table.getn(entry) do
            local ok, problem = pcall(Hook.Deliver, entry[i], body)
            if not ok then DebugLog("Display error:", problem) end
        end
        if err and not Hook.errorWarned then
            Hook.errorWarned = true
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFFFF00[WoWTranslate] Translation failing (" .. tostring(err) .. ") - see /wt status|r")
        end
    end)
end

function Hook.OnEvent(frame, origScript)
    Hook.calls = Hook.calls + 1
    -- the client's script may change the event globals
    local info = Hook.Wanted(event, arg1, arg2, arg4)
    if not info then return origScript() end

    local resolved, status, ctx = ResolveIncomingSyncInternal(info.message, false, nil, info.auto)
    local translated = status == "cache" or status == "glossary" or status == "fix"
    if not translated and status ~= "need_api" then return origScript() end
    if not translated and not WoWTranslate_API.IsAvailable() then
        origScript()
        if not Hook.dllWarned then
            Hook.dllWarned = true
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFFFF00[WoWTranslate] Translator not connected - run /wt status|r")
        end
        return
    end
    Hook.NoteClass(info.sender)

    -- Catch the finished line. A window that filters this message adds nothing.
    local add = frame.AddMessage
    local replace = WoWTranslateDB.replaceMode
    local caught = nil
    local before = frame:GetNumMessages() or 0
    frame.AddMessage = function(f, text, r, g, b, id, hold)
        frame.AddMessage = add
        caught = { text, r, g, b, id, hold }
        if not replace or type(text) ~= "string" then
            replace = false
            add(f, text, r, g, b, id, hold)
        end
    end
    local ok, err = pcall(origScript)
    frame.AddMessage = add
    if not ok then
        if caught and replace then add(frame, caught[1], caught[2], caught[3], caught[4], caught[5], caught[6]) end
        error(err, 0)
    end

    local sink = { frame = frame, add = add, info = info, time = GetTime() }
    if caught then
        if replace then sink.held = caught end
    elseif (frame:GetNumMessages() or 0) <= before then
        if not Hook.WimTakes(info) then return end
        sink.wim = true
    end

    if translated then
        Hook.Deliver(sink, resolved)
    else
        Hook.Request(ctx, info, sink)
    end
end

-- force = true wraps again even if the window looks hooked (/wt reset).
-- The client's own script is kept on the window, so nothing is wrapped twice.
local function HookChatFrames(force)
    if not originalAddMessage and DEFAULT_CHAT_FRAME then
        originalAddMessage = DEFAULT_CHAT_FRAME.AddMessage
    end
    for i = 1, NUM_CHAT_WINDOWS do
        local frame = getglobal("ChatFrame" .. i)
        if frame and (force or not frame.WoWTranslateHooked) then
            local current = frame:GetScript("OnEvent")
            local orig = current
            if not orig or orig == frame.WoWTranslate_Wrapper then orig = frame.WoWTranslate_OrigScript end
            if orig then
                local wrapper = function() Hook.OnEvent(frame, orig) end
                frame.WoWTranslate_OrigScript = orig
                frame.WoWTranslate_Wrapper = wrapper
                frame.WoWTranslateHooked = true
                frame:SetScript("OnEvent", wrapper)
            end
        end
    end
end

-- A slow server must not hide chat: after a while the original is shown, and the
-- translation follows on its own line if it still arrives.
function Hook.RevealOld()
    local now = GetTime()
    for _, entry in pairs(Hook.waiting) do
        for i = 1, table.getn(entry) do
            local sink = entry[i]
            if sink.held and now - sink.time > REVEAL_AFTER then Hook.Deliver(sink, nil) end
        end
    end
end

-- ============================================================================
-- OUTGOING TRANSLATION
-- ============================================================================
local Outgoing = {}
local MAX_CHAT_BYTES = 255

-- Name of a joined channel from the number SendChatMessage gets.
function Outgoing.ChannelName(channel)
    local num = tonumber(channel)
    if not num then return channel end
    if GetChannelName then
        local id, name = GetChannelName(num)
        if id and id ~= 0 and type(name) == "string" and name ~= "" then return name end
    end
    local list = { GetChannelList() }
    for i = 1, table.getn(list) - 1 do
        if list[i] == num and type(list[i + 1]) == "string" then return list[i + 1] end
    end
    return nil
end

-- Text that must go out exactly as it is.
function Outgoing.NeedsNoTranslation(msg)
    if not msg or msg == "" then return true end
    local first = string.sub(msg, 1, 1)
    if first == "#" or first == "." then return true end                     -- macro / server commands
    if IsAddonProtocolPayload(msg) then return true end
    if string.find(msg, "^[A-Za-z][A-Za-z0-9_]*:%d+:") then return true end  -- ADDON:VERSION:DATA
    local typed = TextForDetection(msg)
    if not string.find(typed, "[%a\128-\255]") then return true end          -- only links, numbers, "?"
    return ContainsOutgoingTargetLanguage(typed)
end

function Outgoing.ChannelEnabled(chatType, channel)
    local channels = WoWTranslateDB.outgoingChannels
    if not channels then return false end
    if chatType == "CHANNEL" and channel then
        local name = Outgoing.ChannelName(channel)
        if name then
            local rule = WoWTranslate_GetCustomChannel(name)
            if rule and rule.outgoing ~= nil then return rule.outgoing end
            if string.find(string.lower(name), "^english") then return channels.ENGLISH end
        end
    end
    return channels[chatType]
end

-- Cut at a character border; a half UTF-8 character is not valid chat text.
function Outgoing.Cut(text, bytes)
    while bytes > 0 do
        local b = string.byte(text, bytes + 1)
        if not b or b < 128 or b >= 192 then break end
        bytes = bytes - 1
    end
    return string.sub(text, 1, bytes)
end

-- callback(translation, err) with the text still in placeholder form.
function Outgoing.TranslateText(plain, callback)
    local from = WoWTranslateDB.outgoingFromLang or "en"
    local to = WoWTranslateDB.outgoingToLang or "zh"
    local text, terms = plain, nil

    if from == "en" and (to == "zh" or WoWTranslate_OutLanguage(to)) then
        local exact = WoWTranslate_OutPhrase(plain, to) or (to == "zh" and WoWTranslate_CheckOutGlossaryExact(plain))
        if exact then callback(exact) return end
        -- only the part between the known clauses goes to the server
        local head, middle, tail = WoWTranslate_OutSplit(plain, to)
        if head or tail then
            local whole = callback
            plain, text = middle, middle
            callback = function(translation, err)
                if translation then
                    translation = WoWTranslate_OutJoin(WoWTranslate_OutJoin(head, translation, to), tail, to)
                end
                whole(translation, err)
            end
        end
    end
    if from == "en" and WoWTranslate_OutLanguage(to) then
        plain = WoWTranslate_OutPlainEnglish(WoWTranslate_ExpandShortForms(plain))
        text = plain
    elseif from == "en" and to == "zh" then
        plain = WoWTranslate_ExpandShortForms(PreprocessOutgoing(plain))
        text = plain
        local direct, protected, t = WoWTranslate_CheckOutGlossaryPartial(plain)
        if direct then
            -- every word was a glossary term
            local rest = string.gsub(protected, "http://[%w%.]+/%d+", "")
            local advert = WoWTranslate_OutAdvert(protected, t)
            if advert then callback(advert) return end
            if not string.find(rest, "%a") then callback(direct) return end
            text, terms = protected, t
        end
    elseif from == "ko" or from == "es" then
        local direct, protected, t = WoWTranslate_CheckOutLangGlossary(plain, from, to)
        if direct and protected and t then text, terms = protected, t end
    elseif from == "zh" and to == "en" then
        local exact = WoWTranslate_CheckGlossaryExact(plain)
        if exact then callback(exact) return end
        local prep = WoWTranslate_GlossaryPrepare(PreprocessIncoming(plain))
        if prep and prep.done then callback(prep.text) return end
        if prep then text, terms = prep.tokenText, prep.terms end
    end

    WoWTranslate_API.TranslateOutgoing(text, function(translation, err)
        if not translation or not terms then callback(translation, err) return end
        local resolved = WoWTranslate_GlossaryResolve(translation, terms)
        if resolved then callback(resolved) return end
        DebugLog("Outgoing glossary token lost, translating without glossary")
        WoWTranslate_API.TranslateOutgoing(plain, callback)
    end)
end

-- Put links back, add the prefix, respect the chat limit.
-- Returns nil when it does not fit and cannot be cut safely.
function Outgoing.Finish(segments, translation)
    local body = ReconstructMessage(segments, translation)
    local prefix = nil
    if WoWTranslateDB.outgoingPrefixEnabled then
        prefix = WoWTranslateDB.outgoingPrefix or DEFAULT_PREFIX
        if prefix == DEFAULT_PREFIX then
            prefix = TRANSLATED_PREFIXES[WoWTranslateDB.outgoingToLang or "zh"] or prefix
        end
    end
    local full = prefix and (prefix .. " " .. body) or body
    if string.len(full) > MAX_CHAT_BYTES then full = body end      -- the message matters more
    if string.len(full) > MAX_CHAT_BYTES then
        if string.find(full, "|H", 1, true) then return nil end    -- a cut link is invalid
        return Outgoing.Cut(full, MAX_CHAT_BYTES - 3) .. "..."
    end

    -- When the server echoes this line back, show what the player really typed.
    local inTo = WoWTranslateDB.incomingToLang or "en"
    if (WoWTranslateDB.outgoingFromLang or "en") == inTo then
        local original = string.gsub(BuildTranslatableText(segments), "^%s+", "")
        WoWTranslate_CacheSave(GetIncomingCacheKey(body, inTo), original, true)
    end
    return full
end

function Outgoing.Tell(text)
    if originalAddMessage then originalAddMessage(DEFAULT_CHAT_FRAME, text) end
end

local function HookedSendChatMessage(msg, chatType, language, channel)
    if not chatType or not WoWTranslateDB or not WoWTranslateDB.outgoingEnabled
        or (WoWTranslateDB.disableWhileAfk and IsPlayerAFK())
        or Outgoing.NeedsNoTranslation(msg)
        or not Outgoing.ChannelEnabled(chatType, channel)
        or not WoWTranslate_API.IsAvailable() then
        return originalSendChatMessage(msg, chatType, language, channel)
    end

    local segments = SplitIntoSegments(msg)
    outgoingCounter = outgoingCounter + 1
    local queueId = tostring(outgoingCounter)
    outgoingQueue[queueId] = {
        originalMsg = msg, chatType = chatType, language = language, channel = channel, timestamp = GetTime(),
    }
    Outgoing.Tell("|cFFFFFF00[WoWTranslate] Translating...|r")

    Outgoing.TranslateText(BuildTranslatableText(segments), function(translation, err)
        local queued = outgoingQueue[queueId]
        if not queued then return end       -- timed out, the original was sent
        outgoingQueue[queueId] = nil
        local final = translation and Outgoing.Finish(segments, translation)
        if final then
            originalSendChatMessage(final, queued.chatType, queued.language, queued.channel)
            Outgoing.Tell("|cFF00FF00[WoWTranslate] Sent:|r " .. final)
        else
            local reason = translation and "too long with its links" or tostring(err or "unknown")
            Outgoing.Tell("|cFFFF0000[WoWTranslate] Translation failed (" .. reason .. "), sending original|r")
            originalSendChatMessage(msg, queued.chatType, queued.language, queued.channel)
        end
    end)
end

local function CleanupOutgoingQueue()
    local now = GetTime()
    local old = {}
    for id, item in pairs(outgoingQueue) do
        if now - item.timestamp > 35 then table.insert(old, id) end
    end
    for i = 1, table.getn(old) do
        local item = outgoingQueue[old[i]]
        outgoingQueue[old[i]] = nil
        Outgoing.Tell("|cFFFF0000[WoWTranslate] Translation timed out, sending original|r")
        originalSendChatMessage(item.originalMsg, item.chatType, item.language, item.channel)
    end
end

-- ============================================================================
-- PUBLIC API FOR OTHER ADDONS (used by AutoMessage)
-- ============================================================================

-- Send a chat message without going through outgoing translation.
function WoWTranslate_SendRaw(msg, chatType, language, channel)
    return originalSendChatMessage(msg, chatType, language, channel)
end

-- Translate a message the way the outgoing hook does but do NOT send it.
-- callback(finalMsg, err) is called once; finalMsg is nil when it failed. Text that
-- needs no translation is passed back unchanged, immediately.
function WoWTranslate_PrepareOutgoing(msg, callback)
    if type(callback) ~= "function" then return false end
    if not WoWTranslateDB then callback(nil, "not initialised") return true end
    if Outgoing.NeedsNoTranslation(msg) then callback(msg) return true end
    if not WoWTranslate_API.IsAvailable() then callback(nil, "DLL not available") return true end
    local segments = SplitIntoSegments(msg)
    Outgoing.TranslateText(BuildTranslatableText(segments), function(translation, err)
        local final = translation and Outgoing.Finish(segments, translation)
        callback(final or nil, not final and (err or "too long") or nil)
    end)
    return true
end

-- Track if hook is installed (for diagnostics)
local outgoingHookInstalled = false

-- Install the outgoing message hook (idempotent: never re-wrap if already in the
-- SendChatMessage chain, otherwise wrapping another addon's hook such as BigWigs
-- RaidIcon that already wraps us creates an infinite recursion / stack overflow).
local function InstallOutgoingHook()
    if outgoingHookInstalled then return end
    DebugLog("Installing outgoing SendChatMessage hook")
    originalSendChatMessage = SendChatMessage
    SendChatMessage = HookedSendChatMessage
    outgoingHookInstalled = true
end

-- Remove the outgoing message hook (only unhook if nobody wrapped on top of us;
-- otherwise stay in the chain as a pass-through via WoWTranslateDB.outgoingEnabled).
local function RemoveOutgoingHook()
    if outgoingHookInstalled and SendChatMessage == HookedSendChatMessage then
        DebugLog("Removing outgoing SendChatMessage hook")
        SendChatMessage = originalSendChatMessage
        outgoingHookInstalled = false
    end
end

-- Check if hook is active (for diagnostics)
local function IsOutgoingHookActive()
    return outgoingHookInstalled
end

-- ============================================================================
-- GLOBAL FUNCTIONS FOR CONFIG UI
-- ============================================================================

-- Toggle outgoing translation (called from config UI and outgoing button)
function WoWTranslate_SetOutgoingEnabled(enabled)
    if enabled then
        WoWTranslateDB.outgoingEnabled = true
        InstallOutgoingHook()
    else
        WoWTranslateDB.outgoingEnabled = false
        RemoveOutgoingHook()
    end
    UpdateOutgoingButton()
    if WoWTranslate_Minimap_UpdateState then WoWTranslate_Minimap_UpdateState() end
    if WoWTranslate_RefreshConfigUI then WoWTranslate_RefreshConfigUI() end
end

function WoWTranslate_SetOutgoingButtonVisible(enabled)
    if WoWTranslateDB then WoWTranslateDB.showOutgoingButton = enabled end
    ApplyOutgoingButtonVisibility()
end

-- Toggle incoming translation (called from config UI)
function WoWTranslate_SetIncomingEnabled(enabled)
    WoWTranslateDB.enabled = enabled
end

-- Set outgoing channel enabled state (called from config UI)
function WoWTranslate_SetChannelEnabled(channel, enabled)
    if not WoWTranslateDB.outgoingChannels then
        WoWTranslateDB.outgoingChannels = {}
    end
    WoWTranslateDB.outgoingChannels[channel] = enabled
end

-- Set incoming channel enabled state (called from config UI)
function WoWTranslate_SetIncomingChannelEnabled(channel, enabled)
    if not WoWTranslateDB.incomingChannels then
        WoWTranslateDB.incomingChannels = {}
    end
    WoWTranslateDB.incomingChannels[channel] = enabled
end

-- ============================================================================
-- PER-CHANNEL INCOMING / OUTGOING RULES (custom named channels)
-- ============================================================================
local function NormalizeCustomChannelKey(channelName)
    if not channelName then return nil end
    local trimmed = string.gsub(tostring(channelName), "^%s+", "")
    trimmed = string.gsub(trimmed, "%s+$", "")
    -- Strip leading "N. " if caller passed raw arg4 (e.g. "5. China")
    trimmed = string.gsub(trimmed, "^%d+%.%s*", "")
    if trimmed == "" then return nil end
    return string.lower(trimmed), trimmed
end

-- Look up a custom channel rule by name (checks exact lowercase name first, then
-- base name before " - " so rules like "trade" match "Trade - Stormwind City").
function WoWTranslate_GetCustomChannel(channelName)
    if not WoWTranslateDB or type(WoWTranslateDB.customChannels) ~= "table" then
        return nil
    end
    local key = NormalizeCustomChannelKey(channelName)
    if not key then return nil end
    local rule = WoWTranslateDB.customChannels[key]
    if rule then return rule, key end
    local dashPos = string.find(key, " - ", 1, true)
    if dashPos and dashPos > 1 then
        local baseKey = string.sub(key, 1, dashPos - 1)
        rule = WoWTranslateDB.customChannels[baseKey]
        if rule then return rule, baseKey end
    end
    return nil, key
end

-- Return effective default (incoming, outgoing) for a named custom channel when no override exists.
function WoWTranslate_GetChannelDefaults(channelName)
    local key = NormalizeCustomChannelKey(channelName) or ""
    local cat = string.find(key, "^english") and "ENGLISH" or "CHANNEL"
    local defIn  = (WoWTranslateDB and WoWTranslateDB.incomingChannels and WoWTranslateDB.incomingChannels[cat]) and true or false
    local defOut = (WoWTranslateDB and WoWTranslateDB.outgoingChannels and WoWTranslateDB.outgoingChannels[cat]) and true or false
    return defIn, defOut
end

-- Create or update a per-channel incoming/outgoing override.
-- incoming / outgoing: boolean (true/false), or nil to keep existing/default value.
function WoWTranslate_SetCustomChannel(channelName, incoming, outgoing)
    local key, display = NormalizeCustomChannelKey(channelName)
    if not key then return false end
    if not WoWTranslateDB then WoWTranslateDB = {} end
    if type(WoWTranslateDB.customChannels) ~= "table" then
        WoWTranslateDB.customChannels = {}
    end
    local defIn, defOut = WoWTranslate_GetChannelDefaults(display)
    local rule = WoWTranslateDB.customChannels[key]
    if not rule then
        rule = {
            displayName = display,
            incoming = defIn,
            outgoing = defOut,
        }
        WoWTranslateDB.customChannels[key] = rule
    else
        rule.displayName = display
    end
    if incoming ~= nil then
        rule.incoming = incoming and true or false
    end
    if outgoing ~= nil then
        rule.outgoing = outgoing and true or false
    end
    return true, rule
end

-- Remove a per-channel override (channel reverts to global World/Local / English setting).
function WoWTranslate_RemoveCustomChannel(channelName)
    local key = NormalizeCustomChannelKey(channelName)
    if not key or not WoWTranslateDB or type(WoWTranslateDB.customChannels) ~= "table" then
        return false
    end
    if WoWTranslateDB.customChannels[key] then
        WoWTranslateDB.customChannels[key] = nil
        return true
    end
    return false
end

-- Return joined custom channels as an array of { id = number, name = string }.
function WoWTranslate_GetJoinedChannels()
    local result = {}
    if GetChannelName then
        for i = 1, 20 do
            local id, name = GetChannelName(i)
            if id and id ~= 0 and type(name) == "string" and name ~= "" then
                table.insert(result, { id = id, name = name })
            end
        end
    end
    if table.getn(result) == 0 and GetChannelList then
        local list = { GetChannelList() }
        for i = 1, table.getn(list) - 1 do
            if type(list[i]) == "number" and type(list[i + 1]) == "string" then
                table.insert(result, { id = list[i], name = list[i + 1] })
            end
        end
    end
    return result
end

-- ============================================================================
-- SLASH COMMANDS
-- ============================================================================
SLASH_WOWTRANSLATE1 = "/wt"
SLASH_WOWTRANSLATE2 = "/wowtranslate"

local function Say(text)
    DEFAULT_CHAT_FRAME:AddMessage("[WoWTranslate] " .. text)
end

local function OnOff(value)
    return value and "|cFF00FF00ON|r" or "|cFFFF0000OFF|r"
end

-- on / off / nothing (= toggle)
local function Switch(key, arg)
    if arg == "on" then WoWTranslateDB[key] = true
    elseif arg == "off" then WoWTranslateDB[key] = false
    else WoWTranslateDB[key] = not WoWTranslateDB[key] end
    if WoWTranslate_RefreshConfigUI then WoWTranslate_RefreshConfigUI() end
    return OnOff(WoWTranslateDB[key])
end

local ExtraCommands = {}

function ExtraCommands.auto(arg)
    Say("Auto-detect (translate any foreign language): " .. Switch("autoDetect", arg))
end

function ExtraCommands.names(arg)
    Say("Player names in tooltips: " .. Switch("nameTooltips", arg))
end

function ExtraCommands.replace(arg)
    Say("Translation replaces the original line: " .. Switch("replaceMode", arg))
end

-- Two forms:  /wt fix <phrase> = <English>     a phrase, wherever it is said
--             /wt fix <number> <English>       a line from /wt recent
function ExtraCommands.fix(arg)
    arg = arg or ""
    local _, _, num, rest = string.find(arg, "^(%d+)%s+(.+)$")
    if num and not string.find(arg, " = ", 1, true) then
        if WoWTranslate_FixRecent(tonumber(num), rest) then
            Say("|cFF00FF00Saved to your dictionary. It applies the next time this text appears.|r")
        else
            Say("No recent line " .. num .. ". See /wt recent.")
        end
        return
    end
    local _, _, phrase, english = string.find(arg, "^(.-)%s*=%s*(.+)$")
    if phrase and phrase ~= "" and WoWTranslate_Fixes.Set(phrase, english) then
        Say("Fix saved: " .. phrase .. " -> " .. english)
        return
    end
    Say("Usage: /wt fix <what they typed> = <English>   (" .. WoWTranslate_Fixes.CountUser()
        .. " own, " .. WoWTranslate_Fixes.CountBuiltin() .. " built-in)")
    Say("   or: /wt recent, then /wt fix <number> <your translation>")
end

function ExtraCommands.unfix(arg)
    if arg and arg ~= "" and WoWTranslate_Fixes.Remove(arg) then
        Say("Fix removed: " .. arg)
    else
        Say("No fix of your own for: " .. (arg or ""))
    end
end

function ExtraCommands.skip(arg)
    if arg and arg ~= "" and WoWTranslate_Fixes.Set(arg, "!skip") then
        Say("Will never translate: " .. arg)
    else
        Say("Usage: /wt skip <text>")
    end
end

function ExtraCommands.intag(arg)
    if arg and arg ~= "" then WoWTranslateDB.incomingPrefix = arg end
    Say("Incoming tag: " .. (WoWTranslateDB.incomingPrefix or DEFAULT_INCOMING_TAG) .. "   (/wt intag <text>)")
end

function ExtraCommands.tagcolor(arg)
    if arg and arg ~= "" then
        local color = string.gsub(arg, "^#", "")
        if not IsValidHexColor(color) then
            Say("|cFFFF0000Invalid color. Use 6 hex digits, e.g. 00FFFF|r")
            return
        end
        WoWTranslateDB.incomingTagColor = color
    end
    local color = Hook.TagColor()
    Say("|cFF" .. color .. "Incoming tag color: " .. color .. "|r   (/wt tagcolor <RRGGBB>)")
end

-- Quick on/off for one joined channel; /wt chan has the full rules.
function ExtraCommands.inchannel(arg)
    if arg and arg ~= "" then
        local rule = WoWTranslate_GetCustomChannel(arg)
        local current = rule and rule.incoming
        if not rule then current = WoWTranslate_GetChannelDefaults(arg) end
        WoWTranslate_SetCustomChannel(arg, not current, nil)
        Say("Incoming " .. arg .. ": " .. OnOff(not current))
        return
    end
    Say("Incoming world/custom channels:")
    local joined = WoWTranslate_GetJoinedChannels()
    for i = 1, table.getn(joined) do
        local name = joined[i].name
        local rule = WoWTranslate_GetCustomChannel(name)
        local on = rule and rule.incoming
        if not rule then on = WoWTranslate_GetChannelDefaults(name) end
        DEFAULT_CHAT_FRAME:AddMessage("  " .. name .. ": " .. OnOff(on))
    end
    DEFAULT_CHAT_FRAME:AddMessage("  Usage: /wt inchannel <name> - toggle one, e.g. /wt inchannel Trade")
end

-- The server of this build is fixed.
local function ServerIsFixed()
    Say("The translation server is fixed and cannot be changed.")
end
for _, name in ipairs({ "provider", "azurekey", "azureregion", "googlekey", "key", "openaikey",
    "openaiendpoint", "openaimodel", "customendpoint", "customkey", "customauth", "customtemplate",
    "custompath", "fallback" }) do
    ExtraCommands[name] = ServerIsFixed
end

local HELP = {
    "[WoWTranslate] Commands:",
    "  /wt show - Settings   |   /wt on|off - Incoming translation   |   /wt status",
    "  /wt reset - Recover if translations stop   |   /wt test <text>",
    "  /wt auto on|off - Also translate other foreign languages",
    "  /wt replace on|off - Replace the original line, or add a line below it",
    "  /wt fix <phrase> = <English>   |   /wt unfix <phrase>   |   /wt skip <text>",
    "  /wt recent, /wt fix <number> <English> - Correct a line you just saw",
    "  /wt dict - Your dictionary   |   /wt clearcache",
    "  /wt chan - Rules per channel   |   /wt inchannel [name] - Toggle one",
    "  /wt names on|off - Player names in tooltips",
    "  /wt intag <text>   |   /wt tagcolor <RRGGBB>",
    "  -- Outgoing --",
    "  /wt outgoing on|off   |   /wt outchannel [type]   |   /wt prefix <text>|on|off",
    "  /wt debug, /wt log, /wt hooktest - Troubleshooting",
}

SlashCmdList["WOWTRANSLATE"] = function(msg)
    if not WoWTranslateDB then
        WoWTranslateDB = {}
        InitializeSettings()
    end

    local cmd, arg = strsplit(" ", msg, 2)
    cmd = string.lower(cmd or "")

    if WoWTranslate_InvalidateBurstMemo then WoWTranslate_InvalidateBurstMemo() end

    if ExtraCommands[cmd] then
        ExtraCommands[cmd](arg)

    elseif cmd == "on" or cmd == "enable" then
        WoWTranslateDB.enabled = true
        DEFAULT_CHAT_FRAME:AddMessage("|cFF00FF00[WoWTranslate] Enabled|r")

    elseif cmd == "off" or cmd == "disable" then
        WoWTranslateDB.enabled = false
        DEFAULT_CHAT_FRAME:AddMessage("|cFFFF0000[WoWTranslate] Disabled|r")

    elseif cmd == "status" then
        local dllStatus = WoWTranslate_API.IsAvailable()
            and "|cFF00FF00Connected|r"
            or (WoWTranslate_API.IsDLLLoaded() and "|cFFFF0000Loaded, but it refused the server|r" or "|cFFFF0000Not loaded|r")

        local cacheStats = WoWTranslate_CacheStats()
        local glossaryCount = WoWTranslate_GetGlossaryCount()
        local pendingCount = WoWTranslate_API.GetPendingCount()

        local queuedCount = 0
        for _ in pairs(Hook.waiting) do
            queuedCount = queuedCount + 1
        end

        local outgoingQueuedCount = 0
        for _ in pairs(outgoingQueue) do
            outgoingQueuedCount = outgoingQueuedCount + 1
        end

        local outgoingStatus = WoWTranslateDB.outgoingEnabled
            and "|cFF00FF00ON|r"
            or "|cFFFF0000OFF|r"

        local hookStatus = IsOutgoingHookActive()
            and "|cFF00FF00ACTIVE|r"
            or "|cFFFF0000INACTIVE|r"

        DEFAULT_CHAT_FRAME:AddMessage("[WoWTranslate] Status:")
        DEFAULT_CHAT_FRAME:AddMessage("  DLL: " .. dllStatus)
        DEFAULT_CHAT_FRAME:AddMessage("  Server: " .. WoWTranslate_API.GetServer() .. " (" .. (WoWTranslate_API.HasModel() and "better model" or "LibreTranslate") .. ", fixed)")
        local problem = WoWTranslate_API.GetLastError()
        if problem and problem ~= "" then
            DEFAULT_CHAT_FRAME:AddMessage("  Last server error: |cFFFF4444" .. tostring(problem) .. "|r")
        end
        DEFAULT_CHAT_FRAME:AddMessage("  Auto-detect: " .. (WoWTranslateDB.autoDetect and "|cFF00FF00ON|r" or "|cFFFF0000OFF|r"))
        DEFAULT_CHAT_FRAME:AddMessage("  Incoming: " .. (WoWTranslateDB.enabled and "|cFF00FF00ON|r" or "|cFFFF0000OFF|r"))
        DEFAULT_CHAT_FRAME:AddMessage("  Outgoing: " .. outgoingStatus)
        DEFAULT_CHAT_FRAME:AddMessage("  Outgoing Hook: " .. hookStatus)
        DEFAULT_CHAT_FRAME:AddMessage("  Glossary entries: " .. glossaryCount)
        DEFAULT_CHAT_FRAME:AddMessage("  Cached translations: " .. cacheStats.entries)
        DEFAULT_CHAT_FRAME:AddMessage("  Cache hit rate: " .. string.format("%.1f%%", cacheStats.hitRate))
        DEFAULT_CHAT_FRAME:AddMessage("  Pending API requests: " .. pendingCount)
        DEFAULT_CHAT_FRAME:AddMessage("  Queued incoming: " .. queuedCount)
        DEFAULT_CHAT_FRAME:AddMessage("  Queued outgoing: " .. outgoingQueuedCount)
        local cbErr = WoWTranslate_API.GetLastCallbackError and WoWTranslate_API.GetLastCallbackError()
        if cbErr then
            DEFAULT_CHAT_FRAME:AddMessage("  |cFFFF4444Last callback error:|r " .. cbErr)
        end
        local rlActive, rlRemaining = WoWTranslate_API.GetRateLimitInfo()
        if rlActive then
            DEFAULT_CHAT_FRAME:AddMessage("  |cFFFF4444Server not answering, paused:|r " .. rlRemaining .. "s left (use /wt reset to retry now)")
        end
        local capiStr = CLASSIC_API_VERSION and ("v" .. tostring(CLASSIC_API_VERSION)) or "No"
        local xpStr = "No"
        local localeStr = GetLocale and GetLocale() or "unknown"
        if type(UnitXP) == "function" then
            local okTag, tag = pcall(UnitXP, "version", "tag")
            if okTag and tag then
                xpStr = tostring(tag)
            elseif pcall(UnitXP, "nop", "nop") then
                xpStr = "Yes"
            end
            local okLoc, locId = pcall(UnitXP, "gameLocale", "")
            if okLoc and locId ~= nil then
                local LOC_MAP = { [0]="enUS", [1]="koKR", [2]="frFR", [3]="deDE", [4]="zhCN", [5]="zhTW", [6]="esES" }
                localeStr = (LOC_MAP[locId] or tostring(locId)) .. " (UnitXP)"
            end
        end
        DEFAULT_CHAT_FRAME:AddMessage("  Mods: ClassicAPI=" .. capiStr .. " | UnitXP=" .. xpStr .. " | Locale=" .. localeStr)

    elseif cmd == "prof" or cmd == "profile" then
        if type(UpdateAddOnMemoryUsage) ~= "function" or type(GetAddOnMemoryUsage) ~= "function" then
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFF0000[WoWTranslate] /wt prof requires ClassicAPI v1.25+ C_Profiling APIs.|r")
            return
        end
        UpdateAddOnMemoryUsage()
        local hasCPU = (type(UpdateAddOnCPUUsage) == "function" and type(GetAddOnCPUUsage) == "function"
                        and GetCVar and GetCVar("scriptProfile") == "1")
        if hasCPU then UpdateAddOnCPUUsage() end
        local targets = { "WoWTranslate", "DifficultBulletinBoard", "Meeting", "XyTracker" }
        DEFAULT_CHAT_FRAME:AddMessage("|cFF00FFFF[WoWTranslate] Ecosystem Profiler (ClassicAPI):|r")
        for i = 1, table.getn(targets) do
            local name = targets[i]
            local mem = GetAddOnMemoryUsage(name) or 0
            if hasCPU then
                local cpu = GetAddOnCPUUsage(name) or 0
                DEFAULT_CHAT_FRAME:AddMessage(string.format("  %-24s  RAM: %7.1f KB  |  CPU: %7.2f ms", name, mem, cpu))
            else
                DEFAULT_CHAT_FRAME:AddMessage(string.format("  %-24s  RAM: %7.1f KB  |  CPU: (run /console scriptProfile 1 & /reload)", name, mem))
            end
        end

    elseif cmd == "test" then
        local testText = arg or "\228\189\160\229\165\189"
        DEFAULT_CHAT_FRAME:AddMessage("[WoWTranslate] Testing: " .. testText)

        local resolved, status, ctx = ResolveIncomingSyncInternal(testText, true, nil, true)
        if status ~= "need_api" then
            DEFAULT_CHAT_FRAME:AddMessage("[WoWTranslate] Without the server (" .. status .. "): " .. tostring(resolved))
            return
        end
        if not WoWTranslate_API.IsAvailable() then
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFF0000[WoWTranslate] DLL not available|r")
            return
        end
        DEFAULT_CHAT_FRAME:AddMessage("[WoWTranslate] Asking the server for: " .. ctx.textToTranslate)
        TranslateContext(ctx, function(result, err)
            if result then
                DEFAULT_CHAT_FRAME:AddMessage("[WoWTranslate] Result: " .. result)
            else
                DEFAULT_CHAT_FRAME:AddMessage("|cFFFF0000[WoWTranslate] No translation: " .. (err or "unchanged or a name was lost") .. "|r")
            end
        end, "HIGH")

    elseif cmd == "dict" then
        local sub, rest = strsplit(" ", arg or "", 2)
        sub = string.lower(sub or "")
        if sub == "add" and rest then
            local _, _, src, tr = string.find(rest, "^(.-)%s+=%s+(.+)$")
            if src and tr and WoWTranslate_DictSet(src, tr) then
                DEFAULT_CHAT_FRAME:AddMessage("|cFF00FF00[WoWTranslate] Dictionary: " .. src .. " = " .. tr .. "|r")
            else
                DEFAULT_CHAT_FRAME:AddMessage("[WoWTranslate] Usage: /wt dict add <text> = <translation>")
            end
        elseif (sub == "del" or sub == "remove") and rest then
            if WoWTranslate_DictDel(rest) then
                DEFAULT_CHAT_FRAME:AddMessage("|cFFFFFF00[WoWTranslate] Dictionary entry removed|r")
            else
                DEFAULT_CHAT_FRAME:AddMessage("[WoWTranslate] No such dictionary entry")
            end
        else
            local st = WoWTranslate_CacheStats()
            DEFAULT_CHAT_FRAME:AddMessage("[WoWTranslate] Dictionary: " .. st.dictEntries .. " entries, shared: " .. st.sharedEntries .. ", cache: " .. st.entries .. " (pruned at login: " .. st.pruned .. ")")
            DEFAULT_CHAT_FRAME:AddMessage("  /wt dict add <text> = <translation>  |  /wt dict del <text>")
        end

    elseif cmd == "recent" then
        local list = WoWTranslate_RecentList()
        if table.getn(list) == 0 then
            DEFAULT_CHAT_FRAME:AddMessage("[WoWTranslate] No translated lines yet")
        else
            for i = 1, table.getn(list) do
                DEFAULT_CHAT_FRAME:AddMessage("  " .. i .. ". " .. Outgoing.Cut(list[i][2], 80))
            end
            DEFAULT_CHAT_FRAME:AddMessage("[WoWTranslate] Fix one with /wt fix <number> <your translation>")
        end

    elseif cmd == "clearcache" then
        WoWTranslate_CacheClear()
        if WoWTranslate_ItemNamesClear then WoWTranslate_ItemNamesClear() end
        DEFAULT_CHAT_FRAME:AddMessage("|cFFFFFF00[WoWTranslate] Cache cleared|r")

    elseif cmd == "debug" then
        DEBUG_MODE = not DEBUG_MODE
        WoWTranslateDB.debugMode = DEBUG_MODE
        DEFAULT_CHAT_FRAME:AddMessage("[WoWTranslate] Debug mode: " .. (DEBUG_MODE and "|cFF00FF00ON|r" or "|cFFFF0000OFF|r"))

    elseif cmd == "log" then
        DEFAULT_CHAT_FRAME:AddMessage("[WoWTranslate] Recent log entries:")
        local logs = WoWTranslateDebugLog or {}
        local start = math.max(1, table.getn(logs) - 19)
        for i = start, table.getn(logs) do
            DEFAULT_CHAT_FRAME:AddMessage("  " .. logs[i])
        end

    elseif cmd == "clearlog" then
        WoWTranslateDebugLog = {}
        DEFAULT_CHAT_FRAME:AddMessage("[WoWTranslate] Debug log cleared")

    elseif cmd == "testlink" then
        -- Test hyperlink parsing and localization
        local testMsg = "|cffffffff|Hplayer:TestName|h[TestName]|h|r says hello"
        DEFAULT_CHAT_FRAME:AddMessage("[WoWTranslate] Testing hyperlink parse:")
        DEFAULT_CHAT_FRAME:AddMessage("  Input: " .. testMsg)
        local segs = SplitIntoSegments(testMsg)
        for idx, seg in ipairs(segs) do
            DEFAULT_CHAT_FRAME:AddMessage("  Seg " .. idx .. " [" .. seg.type .. "]: " .. seg.content)
        end

    elseif cmd == "testitem" then
        -- Test item localization with a known item
        DEFAULT_CHAT_FRAME:AddMessage("[WoWTranslate] Testing item localization...")
        local itemId = 2589  -- Default: Linen Cloth (common item)
        if arg and arg ~= "" then
            itemId = tonumber(arg) or 2589
        end
        DEFAULT_CHAT_FRAME:AddMessage("  Item ID: " .. tostring(itemId))
        local itemName = WoWTranslate_GetItemName(itemId)
        if itemName then
            DEFAULT_CHAT_FRAME:AddMessage("  English name: " .. itemName)
            -- Create a fake Chinese link to test localization
            local testLink = "|cffa335ee|Hitem:" .. itemId .. ":0:0:0|h[测试物品]|h|r"
            DEFAULT_CHAT_FRAME:AddMessage("  Test link: " .. testLink)
            local localized = LocalizeHyperlink(testLink)
            DEFAULT_CHAT_FRAME:AddMessage("  Localized: " .. localized)
        else
            DEFAULT_CHAT_FRAME:AddMessage("  No name known for this item")
            DEFAULT_CHAT_FRAME:AddMessage("  Try: /wt testitem with an item ID you've seen (hover over an item link first)")
        end

    elseif cmd == "testquest" then
        -- Test quest localization using pfQuest database
        DEFAULT_CHAT_FRAME:AddMessage("[WoWTranslate] Testing quest localization...")
        local questId = 913  -- Default: Stranglethorn Fever (common quest)
        if arg and arg ~= "" then
            questId = tonumber(arg) or 913
        end
        DEFAULT_CHAT_FRAME:AddMessage("  Quest ID: " .. tostring(questId))

        -- Check if pfQuest database is available
        if not pfDB or not pfDB["quests"] then
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFF0000  pfQuest database not found!|r")
            DEFAULT_CHAT_FRAME:AddMessage("  Quest localization requires pfQuest addon to be installed")
            return
        end

        local questName = GetEnglishQuestName(questId)
        if questName then
            DEFAULT_CHAT_FRAME:AddMessage("  GetEnglishQuestName returned: " .. questName)
            -- Create a fake Chinese link to test localization
            local testLink = "|cffffff00|Hquest:" .. questId .. ":60|h[测试任务]|h|r"
            DEFAULT_CHAT_FRAME:AddMessage("  Test link: " .. testLink)
            local localized = LocalizeHyperlink(testLink)
            DEFAULT_CHAT_FRAME:AddMessage("  Localized: " .. localized)
        else
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFF0000  Quest not found in pfQuest database|r")
            DEFAULT_CHAT_FRAME:AddMessage("  Try: /wt testquest <questId> with a known quest ID")
        end

    -- =====================================================================
    -- OUTGOING TRANSLATION COMMANDS
    -- =====================================================================
    elseif cmd == "outgoing" then
        if arg == "on" or arg == "enable" then
            WoWTranslate_SetOutgoingEnabled(true)
            DEFAULT_CHAT_FRAME:AddMessage("|cFF00FF00[WoWTranslate] Outgoing translation enabled|r")
        elseif arg == "off" or arg == "disable" then
            WoWTranslate_SetOutgoingEnabled(false)
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFF0000[WoWTranslate] Outgoing translation disabled|r")
        else
            -- No arg: toggle
            WoWTranslate_SetOutgoingEnabled(not WoWTranslateDB.outgoingEnabled)
            local status = WoWTranslateDB.outgoingEnabled and "|cFF00FF00ON|r" or "|cFFFF0000OFF|r"
            DEFAULT_CHAT_FRAME:AddMessage("[WoWTranslate] Outgoing translation: " .. status)
        end

    elseif cmd == "outchannel" then
        if not WoWTranslateDB.outgoingChannels then
            WoWTranslateDB.outgoingChannels = defaults.outgoingChannels
        end

        if arg and arg ~= "" then
            local channelType = string.upper(arg)
            if WoWTranslateDB.outgoingChannels[channelType] ~= nil then
                WoWTranslateDB.outgoingChannels[channelType] = not WoWTranslateDB.outgoingChannels[channelType]
                local newStatus = WoWTranslateDB.outgoingChannels[channelType] and "|cFF00FF00ON|r" or "|cFFFF0000OFF|r"
                DEFAULT_CHAT_FRAME:AddMessage("[WoWTranslate] Outgoing " .. channelType .. ": " .. newStatus)
            else
                DEFAULT_CHAT_FRAME:AddMessage("|cFFFF0000[WoWTranslate] Unknown channel: " .. channelType .. "|r")
                DEFAULT_CHAT_FRAME:AddMessage("  Valid channels: WHISPER, PARTY, GUILD, RAID, SAY, YELL, BATTLEGROUND, CHANNEL, HARDCORE, ENGLISH")
            end
        else
            DEFAULT_CHAT_FRAME:AddMessage("[WoWTranslate] Outgoing channel settings:")
            for channelType, enabled in pairs(WoWTranslateDB.outgoingChannels) do
                local status = enabled and "|cFF00FF00ON|r" or "|cFFFF0000OFF|r"
                DEFAULT_CHAT_FRAME:AddMessage("  " .. channelType .. ": " .. status)
            end
            DEFAULT_CHAT_FRAME:AddMessage("  Usage: /wt outchannel <WHISPER|PARTY|GUILD|RAID|SAY|YELL|BATTLEGROUND|CHANNEL>")
        end

    elseif cmd == "chan" or cmd == "channel" then
        local sub1, rest = strsplit(" ", arg or "", 2)
        sub1 = string.lower(sub1 or "")
        if sub1 == "list" then
            DEFAULT_CHAT_FRAME:AddMessage("|cFF00FFFF[WoWTranslate] Per-channel rules:|r")
            local count = 0
            if WoWTranslateDB and type(WoWTranslateDB.customChannels) == "table" then
                for k, r in pairs(WoWTranslateDB.customChannels) do
                    count = count + 1
                    local inS = r.incoming and "|cFF00FF00ON|r" or "|cFFFF0000OFF|r"
                    local outS = r.outgoing and "|cFF00FF00ON|r" or "|cFFFF0000OFF|r"
                    DEFAULT_CHAT_FRAME:AddMessage("  " .. (r.displayName or k) .. "  In: " .. inS .. "  Out: " .. outS)
                end
            end
            if count == 0 then
                DEFAULT_CHAT_FRAME:AddMessage("  (none - all custom channels follow global World/Local / English)")
            end
            DEFAULT_CHAT_FRAME:AddMessage("  Usage: /wt chan <name> <in|out|both> <on|off> | /wt chan del <name>")
        elseif sub1 == "" or sub1 == "ui" then
            if WoWTranslate_ShowChannelRules then
                WoWTranslate_ShowChannelRules()
            end
        elseif sub1 == "del" or sub1 == "remove" or sub1 == "reset" then
            if rest and rest ~= "" then
                if WoWTranslate_RemoveCustomChannel(rest) then
                    DEFAULT_CHAT_FRAME:AddMessage("[WoWTranslate] Removed per-channel rule: " .. rest)
                    if WoWTranslate_RefreshChannelRules then WoWTranslate_RefreshChannelRules() end
                else
                    DEFAULT_CHAT_FRAME:AddMessage("|cFFFF0000[WoWTranslate] No rule found for channel: " .. rest .. "|r")
                end
            else
                DEFAULT_CHAT_FRAME:AddMessage("  Usage: /wt chan del <channelName>")
            end
        else
            local dir, state = strsplit(" ", rest or "", 2)
            dir = string.lower(dir or "")
            state = string.lower(state or "")
            local val = nil
            if state == "on" or state == "1" or state == "true" then val = true
            elseif state == "off" or state == "0" or state == "false" then val = false end
            if val ~= nil and (dir == "in" or dir == "out" or dir == "both") then
                local inVal = (dir == "in" or dir == "both") and val or nil
                local outVal = (dir == "out" or dir == "both") and val or nil
                local ok, rule = WoWTranslate_SetCustomChannel(sub1, inVal, outVal)
                if ok and rule then
                    local inS = rule.incoming and "|cFF00FF00ON|r" or "|cFFFF0000OFF|r"
                    local outS = rule.outgoing and "|cFF00FF00ON|r" or "|cFFFF0000OFF|r"
                    DEFAULT_CHAT_FRAME:AddMessage("[WoWTranslate] Channel '" .. rule.displayName .. "' -> In: " .. inS .. " | Out: " .. outS)
                    if WoWTranslate_RefreshChannelRules then WoWTranslate_RefreshChannelRules() end
                end
            else
                DEFAULT_CHAT_FRAME:AddMessage("  Usage: /wt chan <name> <in|out|both> <on|off>")
                DEFAULT_CHAT_FRAME:AddMessage("  Example: /wt chan china in on  |  /wt chan world out off  |  /wt chan del china")
            end
        end

    elseif cmd == "prefix" then
        if arg == "on" or arg == "off" then
            WoWTranslateDB.outgoingPrefixEnabled = (arg == "on")
            DEFAULT_CHAT_FRAME:AddMessage("[WoWTranslate] Outgoing prefix: " .. OnOff(WoWTranslateDB.outgoingPrefixEnabled))
        elseif arg and arg ~= "" then
            WoWTranslateDB.outgoingPrefix = arg
            DEFAULT_CHAT_FRAME:AddMessage("[WoWTranslate] Outgoing prefix set to: " .. arg)
        else
            DEFAULT_CHAT_FRAME:AddMessage("[WoWTranslate] Current prefix: " .. (WoWTranslateDB.outgoingPrefix or "[Translated]"))
            DEFAULT_CHAT_FRAME:AddMessage("  Usage: /wt prefix <text> | on | off")
        end

    elseif cmd == "testout" then
        local testText = arg or "Hello, how are you?"
        DEFAULT_CHAT_FRAME:AddMessage("[WoWTranslate] Testing outgoing translation:")
        DEFAULT_CHAT_FRAME:AddMessage("  Input: " .. testText)

        if not WoWTranslate_API.IsAvailable() then
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFF0000[WoWTranslate] DLL not available|r")
            return
        end

        DEFAULT_CHAT_FRAME:AddMessage("[WoWTranslate] Requesting from API...")
        WoWTranslate_API.TranslateOutgoing(testText, function(result, err)
            if result then
                DEFAULT_CHAT_FRAME:AddMessage("|cFF00FF00[WoWTranslate] Translation:|r " .. result)
            else
                DEFAULT_CHAT_FRAME:AddMessage("|cFFFF0000[WoWTranslate] Error: " .. (err or "unknown") .. "|r")
            end
        end)

    -- =====================================================================
    -- CONFIGURATION UI COMMANDS
    -- =====================================================================
    elseif cmd == "reset" then
        -- Full recovery: re-hook frames (fixes disabled handlers), clear stale API state
        local cleared = WoWTranslate_API.GetPendingCount()
        WoWTranslate_API.ClearPending()
        WoWTranslate_API.ResetBackoff()
        Hook.dllWarned, Hook.errorWarned = false, false
        HookChatFrames(true)  -- force re-install all chat frame hooks
        local ok = WoWTranslate_API.CheckDLL() and WoWTranslate_API.IsAvailable()
        if ok then
            DEFAULT_CHAT_FRAME:AddMessage("|cFF00FF00[WoWTranslate] Reset OK — hooks reinstalled, DLL responding, cleared " .. cleared .. " stale request(s)|r")
        else
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFF0000[WoWTranslate] Reset: hooks reinstalled but DLL not responding — try /reload|r")
        end

    elseif cmd == "hooktest" then
        -- Check whether SetScript("OnEvent") hooks are installed on each chat frame
        local hookedCount = 0
        local totalFrames = 0
        for i = 1, NUM_CHAT_WINDOWS do
            local f = getglobal("ChatFrame" .. i)
            if f then
                totalFrames = totalFrames + 1
                if f.WoWTranslateHooked then
                    hookedCount = hookedCount + 1
                end
            end
        end

        if hookedCount == 0 then
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFF4444[WT hooktest] NO frames hooked (0/" .. totalFrames .. ")|r")
        elseif hookedCount < totalFrames then
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFF8800[WT hooktest] Partially hooked: " .. hookedCount .. "/" .. totalFrames .. " frames|r")
        else
            DEFAULT_CHAT_FRAME:AddMessage("|cFF00FF00[WT hooktest] All " .. hookedCount .. "/" .. totalFrames .. " frames hooked via SetScript(OnEvent)|r")
        end
        DEFAULT_CHAT_FRAME:AddMessage("[WT hooktest] Hook call count: " .. tostring(Hook.calls))
        if Hook.calls == 0 then
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFF8800[WT hooktest] Count=0: hook installed but no events fired yet (or all events filtered)|r")
        else
            DEFAULT_CHAT_FRAME:AddMessage("|cFF00FF00[WT hooktest] Hook is firing correctly|r")
        end

    elseif cmd == "show" or cmd == "config" or cmd == "options" then
        WoWTranslate_ShowConfig()

    elseif cmd == "hide" then
        WoWTranslate_HideConfig()

    else
        for i = 1, table.getn(HELP) do
            DEFAULT_CHAT_FRAME:AddMessage(HELP[i])
        end
    end
end

-- ============================================================================
-- ADDON INITIALIZATION
-- ============================================================================
InitializeSettings = function()
    if type(WoWTranslateDB) ~= "table" then WoWTranslateDB = {} end
    if type(WoWTranslateDebugLog) ~= "table" then WoWTranslateDebugLog = {} end
    if type(WoWTranslateCache) ~= "table" then WoWTranslateCache = {} end
    local db = WoWTranslateDB

    -- Settings of versions up to 2.3 had one source language.
    if db.enabledSourceLangs == nil and db.incomingFromLang then
        local from = db.incomingFromLang
        db.enabledSourceLangs = { zh = true, ja = true, ko = true, ru = true, en = (from == "en") }
        -- German, French, ... have no script of their own: that is auto-detect now
        if from == "de" or from == "fr" or from == "es" or from == "pt" then db.autoDetect = true end
    end
    db.incomingFromLang = nil
    db.apiKey = nil
    -- settings of the translation services version 2 could use
    for _, name in ipairs({ "provider", "azureApiKey", "azureRegion", "azureEndpoint", "azureFallbackToGoogleFree",
        "googleApiKey", "openaiApiKey", "openaiEndpoint", "openaiModel", "customApiKey", "customEndpoint",
        "customAuthHeader", "customAuthScheme", "customRequestTemplate", "customResponsePath" }) do
        db[name] = nil
    end

    for key, value in pairs(defaults) do
        if db[key] == nil then db[key] = value end
    end
    -- switches added later to tables that already exist
    for _, name in ipairs({ "incomingChannels", "outgoingChannels", "enabledSourceLangs" }) do
        for key, value in pairs(defaults[name]) do
            if db[name][key] == nil then db[name][key] = value end
        end
    end

    -- Up to 2.3 world channels were ticked one by one; these are channel rules now.
    if type(db.incomingChannelNames) == "table" then
        for name, on in pairs(db.incomingChannelNames) do
            if on then WoWTranslate_SetCustomChannel(name, true, nil) end
        end
        db.incomingChannelNames = nil
    end

    if db.outgoingPrefix == "[Translated]" then db.outgoingPrefix = DEFAULT_PREFIX end

    -- The cache of 2.3 stored finished lines, now links are kept as placeholders.
    -- Everything without a link is still good.
    -- Version 11: chat lines in Chinese are looked up again, because the word
    -- lists were corrected; so are names that are now in the shared dictionary.
    -- Raise the number whenever the lists change much.
    local LISTS_VERSION = 11
    local saved = tonumber(db.cacheVersion) or 0
    if saved >= 3 and saved < LISTS_VERSION and (db.incomingToLang or "en") == "en" then
        local old = {}
        for key, value in pairs(WoWTranslateCache) do
            local translation = type(value) == "table" and value[1] or value
            local isName = string.byte(key, 1) == 1
            if (db.cacheVersion == 3 and string.find(key, "|H", 1, true))
                or (not isName and WoWTranslate_GlossaryLooksChinese(key))
                or (isName and (WoWTranslate_SharedLookup(key) or translation == "Zenium"
                    or (string.sub(key, 1, 9) == "\1wt_name:" and not string.find(key, "^.wt_name:%a+:")
                        and (WoWTranslate_NameWithoutServer(string.sub(key, 10))
                            or WoWTranslate_NameFromServer(string.sub(key, 10), translation) ~= translation))
                    or string.find(tostring(translation), "\226\153\170", 1, true))) then
                table.insert(old, key)
            end
        end
        for i = 1, table.getn(old) do WoWTranslateCache[old[i]] = nil end
    elseif saved < 4 then
        WoWTranslate_CacheClear()
    end
    db.cacheVersion = LISTS_VERSION

    -- A line the word lists now translate as a whole beats an older answer.
    if (db.incomingToLang or "en") == "en" then
        local outdated = {}
        for key, value in pairs(WoWTranslateCache) do
            local exact = WoWTranslateGlossary and WoWTranslateGlossary[key]
            if exact and exact ~= (type(value) == "table" and value[1] or value) then table.insert(outdated, key) end
        end
        for i = 1, table.getn(outdated) do WoWTranslateCache[outdated[i]] = nil end
    end

    DEBUG_MODE = db.debugMode or false
end

local function OnAddonLoaded()
    if addonLoaded then return end
    addonLoaded = true

    InitializeSettings()

    if WoWTranslate_MinimapButton_Init then
        pcall(WoWTranslate_MinimapButton_Init)
    end

    HookTooltips()
    CreateOutgoingButton()

    local dllOk = WoWTranslate_API.CheckDLL()

    local dllStatus = dllOk and "|cFF00FF00DLL OK|r" or "|cFFFFFF00DLL not loaded|r"

    DEFAULT_CHAT_FRAME:AddMessage("|cFF00CCFFWoWTranslate|r v" .. ((GetAddOnMetadata and GetAddOnMetadata("WoWTranslate", "Version")) or "?") .. " - " .. dllStatus .. " | /wt show")
end

-- ============================================================================
-- PLAYER NAME TRANSLATION (Shift+RightClick on a chat name hyperlink)
-- ============================================================================
-- Wraps ChatFrame_OnHyperlinkShow.  When the user Shift+RightClicks a player
-- link we translate the name and print "[WT]: Name = Translation".
-- If Translate() can't queue (rate limited / DLL busy) we fall through so the
-- normal right-click context menu still opens — no silent failures.
local function HookHyperlinkShow()
    local origHyperlink = ChatFrame_OnHyperlinkShow
    if not origHyperlink then return end

    ChatFrame_OnHyperlinkShow = function(link, text, button)
        local capturedFrame = this
        if button == "RightButton" and IsShiftKeyDown() then
            -- link format is "player:CharacterName"
            local _, _, playerName = string.find(link, "^player:(.+)")
            if playerName and playerName ~= ""
               and WoWTranslate_API and WoWTranslate_API.IsAvailable() then
                local sent = WoWTranslate_API.Translate(playerName,
                    function(translation, err)
                        local frame = capturedFrame or DEFAULT_CHAT_FRAME
                        if translation or err == "empty answer" then
                            translation = WoWTranslate_NameFromServer(playerName, translation)
                            if translation then translation = WoWTranslate_NameWithSound(playerName, translation) end
                        end
                        if translation and translation ~= "" and translation ~= playerName then
                            frame:AddMessage("|cFF00CCFF[WT]|r: " .. playerName .. " = " .. translation)
                        elseif err then
                            frame:AddMessage("|cFFFFFF00[WT]: name lookup failed: " .. tostring(err) .. "|r")
                        end
                    end, "auto")
                if sent then return end
                -- Translate() returned false: rate limited or queue full — fall through
            end
        end
        origHyperlink(link, text, button)
    end
end

local function OnPlayerLogin()
    HookChatFrames()
    HookHyperlinkShow()
    HookTooltips()

    if not WoWTranslate_API.IsAvailable() then
        WoWTranslate_API.CheckDLL()
    end

    -- Install outgoing hook if enabled
    if WoWTranslateDB and WoWTranslateDB.outgoingEnabled then
        InstallOutgoingHook()
    end

    -- Install LFT hook if enabled (LFT loads before WoWTranslate alphabetically)
    if WoWTranslateDB and WoWTranslateDB.translateGroupFinder then
        HookLFT()
    end
end

-- ============================================================================
-- EVENT FRAME
-- ============================================================================
local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("PLAYER_FLAGS_CHANGED")
eventFrame:RegisterEvent("CHAT_MSG_SYSTEM")

eventFrame:SetScript("OnEvent", function()
    if event == "ADDON_LOADED" and arg1 == "WoWTranslate" then
        OnAddonLoaded()
    elseif event == "PLAYER_LOGIN" then
        OnPlayerLogin()
    elseif event == "PLAYER_ENTERING_WORLD" then
        -- Re-check DLL after any loading screen (zone in, /reload, etc.)
        if not WoWTranslate_API.IsAvailable() then
            WoWTranslate_API.CheckDLL()
        end
    elseif event == "PLAYER_FLAGS_CHANGED" and arg1 == "player" then
        if UnitIsAFK then
            playerIsAFK = (UnitIsAFK("player") == 1) or (UnitIsAFK("player") == true)
        end
    elseif event == "CHAT_MSG_SYSTEM" then
        if arg1 and string.find(arg1, "You are now AFK") then
            playerIsAFK = true
        elseif arg1 and string.find(arg1, "You are no longer AFK") then
            playerIsAFK = false
        end
    end
end)

local cleanupFrame = CreateFrame("Frame")
local cleanupElapsed = 0
cleanupFrame:SetScript("OnUpdate", function()
    cleanupElapsed = cleanupElapsed + arg1
    if cleanupElapsed >= 2 then
        cleanupElapsed = 0
        Hook.RevealOld()
        CleanupOutgoingQueue()
    end
end)

-- Watchdog: WoW 1.12 replaces SetScript("OnEvent") handlers on chat frames when
-- certain events fire (channel join, zone change, UPDATE_CHAT_WINDOWS, etc.).
-- Check every 60s and only re-install hooks on frames whose OnEvent was replaced.
local hookWatchdogElapsed = 0
local hookWatchdogFrame = CreateFrame("Frame")
hookWatchdogFrame:SetScript("OnUpdate", function()
    hookWatchdogElapsed = hookWatchdogElapsed + arg1
    if hookWatchdogElapsed >= 60 then
        hookWatchdogElapsed = 0
        local needRehook = false
        for i = 1, NUM_CHAT_WINDOWS do
            local f = getglobal("ChatFrame" .. i)
            if f and f.WoWTranslate_Wrapper and f:GetScript("OnEvent") ~= f.WoWTranslate_Wrapper then
                f.WoWTranslateHooked = false
                needRehook = true
            end
        end
        if needRehook then
            pcall(HookChatFrames, false)
        end
    end
end)
