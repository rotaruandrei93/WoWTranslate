-- WoWTranslate_Fixes.lua
-- Hand-made translations for short foreign greetings / reactions that machine
-- translation gets wrong ("Ola" -> "Wave", "buenos diasss" -> "good diads"),
-- plus a few "never translate this" rules. Checked BEFORE the translator is
-- called. Ported from TranslationFixes.scala (wrynnpost bot).
--
-- Matching ignores case, accents, punctuation, spaces and stretched letters
-- ("buenos diasss" matches "buenos dias").
--
-- Your own entries live in WoWTranslateDB.fixes (SavedVariables) and win over
-- the built-in ones:   /wt fix hola chicos = hey guys     /wt skip SomeName
-- "!skip" as the English text means "never translate this" (player names that
-- the translator turns into words).
--
-- Lua 5.0 (WoW 1.12): no # operator, no string.gmatch, no utf8 library.

WoWTranslate_Fixes = {}
local Fixes = WoWTranslate_Fixes

local SKIP = "!skip"

-- ---------------------------------------------------------------------------
-- helpers
-- ---------------------------------------------------------------------------
local function trim(s)
    s = string.gsub(s, "^%s+", "")
    s = string.gsub(s, "%s+$", "")
    return s
end

-- accented Latin letters (all 2-byte UTF-8) -> plain ASCII letter
local ACCENTS = {}
local function addAccents(chars, base)
    local i = 1
    while i < string.len(chars) do
        ACCENTS[string.sub(chars, i, i + 1)] = base
        i = i + 2
    end
end
addAccents("àáâãäåāăąÀÁÂÃÄÅĀĂĄ", "a")
addAccents("çćčĉċÇĆČĈĊ", "c")
addAccents("ďđĎĐ", "d")
addAccents("èéêëēĕėęěÈÉÊËĒĔĖĘĚ", "e")
addAccents("ĝğġģĜĞĠĢ", "g")
addAccents("ĥħĤĦ", "h")
addAccents("ìíîïĩīĭįıÌÍÎÏĨĪĬĮİ", "i")
addAccents("ĵĴ", "j")
addAccents("ķĶ", "k")
addAccents("ĺļľŀłĹĻĽĿŁ", "l")
addAccents("ñńņňÑŃŅŇ", "n")
addAccents("òóôõöøōŏőÒÓÔÕÖØŌŎŐ", "o")
addAccents("ŕŗřŔŖŘ", "r")
addAccents("śŝşšŚŜŞŠ", "s")
addAccents("ţťŧŢŤŦ", "t")
addAccents("ùúûüũūŭůűųÙÚÛÜŨŪŬŮŰŲ", "u")
addAccents("ŵŴ", "w")
addAccents("ýÿŷÝŶŸ", "y")
addAccents("źżžŹŻŽ", "z")

-- any run of the same letter/digit squeezed to one ("diasss" -> "dias")
local function squeeze(s)
    local out = {}
    local prev = nil
    for i = 1, string.len(s) do
        local c = string.sub(s, i, i)
        if not (c == prev and string.find(c, "^%w$")) then
            table.insert(out, c)
        end
        prev = c
    end
    return table.concat(out)
end

-- lower case, no accents, only letters/digits (and non-ASCII text such as
-- Chinese) left, repeated letters squeezed.
local function normalize(text)
    local s = string.lower(trim(text or ""))
    s = string.gsub(s, "[\195-\197][\128-\191]", function(c) return ACCENTS[c] or c end)
    s = string.gsub(s, "[^%w\128-\255]", "")
    return squeeze(s)
end
Fixes.Normalize = normalize

-- ---------------------------------------------------------------------------
-- tables
-- ---------------------------------------------------------------------------
local builtin = {}
local function loadBuiltin()
    builtin = {}
    if WoWTranslate_FixesData then
        for _, pair in ipairs(WoWTranslate_FixesData) do
            builtin[normalize(pair[1])] = pair[2]
        end
    end
end
loadBuiltin()

local function userFixes()
    return WoWTranslateDB and WoWTranslateDB.fixes
end

local function entryFor(key)
    local u = userFixes()
    if u and u[key] then return u[key] end
    return builtin[key]
end

-- Add / replace a user entry. Returns the normalized key.
function Fixes.Set(phrase, english)
    if not WoWTranslateDB then return nil end
    if not WoWTranslateDB.fixes then WoWTranslateDB.fixes = {} end
    local key = normalize(phrase)
    if key == "" then return nil end
    WoWTranslateDB.fixes[key] = english
    -- the key has no spaces or accents; the settings window shows what was typed
    if type(WoWTranslateDB.fixNames) ~= "table" then WoWTranslateDB.fixNames = {} end
    WoWTranslateDB.fixNames[key] = trim(phrase)
    return key
end

function Fixes.Remove(phrase)
    local u = userFixes()
    local key = normalize(phrase)
    if u and u[key] ~= nil then
        u[key] = nil
        if type(WoWTranslateDB.fixNames) == "table" then WoWTranslateDB.fixNames[key] = nil end
        return true
    end
    return false
end

-- Did the player add this phrase themselves?
function Fixes.IsOwn(text)
    local u = userFixes()
    return u and u[normalize(text)] ~= nil or false
end

function Fixes.CountUser()
    local n = 0
    local u = userFixes()
    if u then for _ in pairs(u) do n = n + 1 end end
    return n
end

function Fixes.CountBuiltin()
    local n = 0
    for _ in pairs(builtin) do n = n + 1 end
    return n
end

-- ---------------------------------------------------------------------------
-- laughter: "jajaja", "jejeje", "kkkk"
-- ---------------------------------------------------------------------------
-- runs of 4+ of the same ASCII letter are cut to 3 ("kkkkkkk" -> "kkk")
local function collapseRuns(s)
    local out = {}
    local prev, run = nil, 0
    for i = 1, string.len(s) do
        local c = string.sub(s, i, i)
        if c == prev then run = run + 1 else run = 1 end
        prev = c
        if run <= 3 or not string.find(c, "^%a$") then
            table.insert(out, c)
        end
    end
    return table.concat(out)
end

local function laughter(raw)
    if string.len(raw) < 3 then return nil end
    raw = collapseRuns(raw)
    if string.find(raw, "^k+$") and string.len(raw) >= 3 then return "lol" end
    local n, i, len = 0, 1, string.len(raw)
    while i <= len do
        local p = string.sub(raw, i, i + 1)
        if p ~= "ja" and p ~= "je" and p ~= "ji" then return nil end
        n = n + 1
        i = i + 2
    end
    if n >= 2 then return "haha" end
    return nil
end

-- ---------------------------------------------------------------------------
-- public checks
-- ---------------------------------------------------------------------------

-- true if the whole message is a "!skip" entry (never translate)
function Fixes.IsSkipped(text)
    if not text or text == "" then return false end
    return entryFor(normalize(text)) == SKIP
end

-- Lines that other addons put into chat in English (our own EPGP addon posts
-- "BoW-EPGP: (no bids, no DE)" and the translator reworded it).
local SKIP_PREFIXES = { "BoW-EPGP:" }
function Fixes.HasSkipPrefix(text)
    local t = trim(text or "")
    for _, p in ipairs(SKIP_PREFIXES) do
        if string.sub(t, 1, string.len(p)) == p then return true end
    end
    return false
end

-- English for a known short phrase, or nil. Keeps a capital first letter when
-- the original had one ("Ola" -> "Hello").
function Fixes.Lookup(text)
    if not text then return nil end
    local t = trim(text)
    local key = normalize(t)
    if key == "" then return nil end

    local found = nil
    local entry = entryFor(key)
    if entry == SKIP then
        return nil
    end

    -- the same text without leading/trailing punctuation, for the laughter test
    local raw = string.lower(t)
    raw = string.gsub(raw, "^[^%w\128-\255]+", "")
    raw = string.gsub(raw, "[^%w\128-\255]+$", "")
    found = laughter(raw)
    if not found then found = entry end
    if not found then return nil end

    if string.find(t, "^%u") then
        found = string.upper(string.sub(found, 1, 1)) .. string.sub(found, 2)
    end
    return found
end

-- A single ASCII word, with or without punctuation ("Yayyy", "Yum", "turu"):
-- far too little text for a translator to detect a language, so it just makes
-- up a word ("Yayyy" -> "News"). Such messages are left alone unless they are
-- in the table above.
function Fixes.IsLoneWord(text)
    if not text or string.find(text, "[\128-\255]") then return false end
    local n = 0
    for token in string.gfind(text, "%S+") do
        if string.find(token, "[%w]") then n = n + 1 end
    end
    return n == 1
end

-- Nothing but :emoji_codes: and symbols, e.g. ":sob::sob::joy:"
function Fixes.OnlyEmojiCodes(text)
    local s = string.gsub(text or "", ":[%w_]+:", " ")
    return not string.find(s, "[%a\128-\255]")
end

-- "[由WoWTranslate翻译]" / "[Translated by WoWTranslate]" is what this addon puts
-- in front of OUTGOING messages. It is not part of what the player said, and
-- made the translator output junk. Returns the text without the tag.
function Fixes.StripTranslatorTag(text)
    if not text then return text end
    local lower = string.lower(text)
    local _, e = string.find(lower, "^%s*%[%s*由%s*wowtranslate%s*翻译%s*%]%s*")
    if not e then
        _, e = string.find(lower, "^%s*%[%s*translated%s+by%s+wowtranslate%s*%]%s*")
    end
    if e then return string.sub(text, e + 1) end
    return text
end
