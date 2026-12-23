-- WoWTranslate_Glossary.lua
-- Chinese -> English WoW glossary ENGINE. The 3,200+ entries themselves live in
-- WoWTranslate_GlossaryData.lua (generated from the wrynnpost bot's
-- WoWGlossary.scala by tools/sync_from_wrynnpost.py).
--
-- For Chinese chat, known WoW terms ("副本" = dungeon, "MC" = Molten Core ...)
-- are taken from the glossary instead of being left to the translator. The rest
-- of the sentence still goes through the translator, with every glossary term
-- swapped for an opaque token ("http://gl.wt/N") that is replaced by the English
-- term afterwards. Ported from WoWGlossary.scala (split / join / tidy / resolve).
--
-- Rules:
--   * longest match wins, matches never overlap
--   * single-character entries are ignored inside longer text (too many false
--     hits); they still work when the whole message is just that character
--   * pure-ASCII entries like "sm" or "MC" only match as whole words
--   * filler particles (了 吧 啊 ...) and full-width punctuation left between
--     terms are cleaned up, so a lone "了" never reaches the translator
--
-- NOT ported yet from WoWGlossary.scala (they need a UTF-8 aware matcher because
-- Lua 5.0 patterns work on bytes): the number/time/price rules -- "晚八点" ->
-- "8 pm", "两千五" -> "2.5k gold", "缺一个坦" -> "need 1 tank", "每周三" ->
-- "every Wed", durations and role lists. Those parts still go to the translator.
--
-- Lua 5.0 (WoW 1.12): no # operator, no string.gmatch, no utf8 library.

-- ============================================================================
-- helpers
-- ============================================================================
local function trim(s)
    s = string.gsub(s, "^%s+", "")
    s = string.gsub(s, "%s+$", "")
    return s
end

-- UTF-8 string -> array of characters
local function utf8chars(s)
    local t = {}
    local i, n = 1, string.len(s)
    while i <= n do
        local b = string.byte(s, i)
        local l = 1
        if b >= 240 then l = 4 elseif b >= 224 then l = 3 elseif b >= 192 then l = 2 end
        table.insert(t, string.sub(s, i, i + l - 1))
        i = i + l
    end
    return t
end

-- number of characters (not bytes)
local function charLen(s)
    local n = 0
    for i = 1, string.len(s) do
        local b = string.byte(s, i)
        if b < 128 or b >= 192 then n = n + 1 end
    end
    return n
end

local function isAscii(s)
    return not string.find(s, "[\128-\255]")
end

local function isAsciiAlnumByte(b)
    if not b then return false end
    return (b >= 48 and b <= 57) or (b >= 65 and b <= 90) or (b >= 97 and b <= 122)
end

local function replaceAllLiteral(haystack, needle, replacement)
    local pieces = {}
    local pos = 1
    while true do
        local s, e = string.find(haystack, needle, pos, true)
        if not s then
            table.insert(pieces, string.sub(haystack, pos))
            break
        end
        table.insert(pieces, string.sub(haystack, pos, s - 1))
        table.insert(pieces, replacement)
        pos = e + 1
    end
    return table.concat(pieces)
end

-- ============================================================================
-- language check
-- ============================================================================
-- True for text containing Chinese characters and no Japanese kana / Korean
-- hangul (so a Japanese or Korean message never gets Chinese glossary terms).
function WoWTranslate_GlossaryLooksChinese(text)
    if not text then return false end
    local han, other = false, false
    local n = string.len(text)
    for i = 1, n do
        local b = string.byte(text, i)
        if b >= 228 and b <= 233 then          -- E4..E9: CJK ideographs
            han = true
        elseif b == 227 then                   -- E3: kana / jamo are E3 81..86
            local nb = string.byte(text, i + 1)
            if nb and nb >= 129 and nb <= 134 then other = true end
        elseif b >= 234 and b <= 237 then      -- EA..ED: hangul syllables
            other = true
        end
    end
    return han and not other
end

-- ============================================================================
-- exact lookup
-- ============================================================================
-- Whole message is exactly one glossary entry (e.g. just "金").
function WoWTranslate_CheckGlossaryExact(text)
    local hit = WoWTranslateGlossary and WoWTranslateGlossary[trim(text or "")]
    if hit then
        return hit, "glossary_exact"
    end
    return nil, nil
end

-- ============================================================================
-- filler / punctuation cleanup
-- ============================================================================
local FILLER = {}
for _, c in ipairs(utf8chars("了吧啊呢啦哦嘛呀哇噢喔哈的吗么")) do FILLER[c] = true end

local PUNCT = {
    { "，", ", " }, { "、", ", " }, { "。", ". " }, { "！", "! " }, { "？", "? " },
    { "：", ": " }, { "；", "; " }, { "（", " (" }, { "）", ") " }, { "～", "~" }, { "…", "..." },
    { "《", " <" }, { "》", "> " }, { "【", " [" }, { "】", "] " },
}

local function normalizePunct(s)
    if not string.find(s, "[\128-\255]") then return s end
    for _, p in ipairs(PUNCT) do
        if string.find(s, p[1], 1, true) then
            s = replaceAllLiteral(s, p[1], p[2])
        end
    end
    return s
end

-- the piece without whitespace, filler particles and ASCII punctuation
local function withoutNoise(p)
    local out = {}
    for _, c in ipairs(utf8chars(p)) do
        if not (FILLER[c] or string.find(c, "^[%s,%.!%?;:]$") or c == "　") then
            table.insert(out, c)
        end
    end
    return table.concat(out)
end

-- adds an untouched piece of text between glossary hits
local function addRaw(out, piece, between)
    -- WoW shorthand the glossary has no entry for ("10人", "38=2T", "50G")
    if WoWTranslate_PreprocessPiece then piece = WoWTranslate_PreprocessPiece(piece) end
    local p = normalizePunct(piece)
    -- "+55 Healing Power 的么": a question particle behind text that is English already
    for _, particle in ipairs({ "的吗", "的么", "吗", "么" }) do
        local s, e = string.find(p, particle, 1, true)
        if s and not string.find(string.sub(p, 1, s - 1) .. string.sub(p, e + 1), "[\128-\255]")
            and string.find(string.sub(p, 1, s - 1), "%a") then
            p = string.gsub(string.sub(p, 1, s - 1), "%s+$", "") .. "?" .. string.gsub(string.sub(p, e + 1), "^%s*%?", "")
            break
        end
    end
    local rest = withoutNoise(p)
    if rest ~= "" then
        table.insert(out, { kind = "raw", text = p })
    elseif between and p ~= "" and not string.find(p, "%S") then
        table.insert(out, { kind = "raw", text = ", " })
    elseif string.find(p, "吗", 1, true) or string.find(p, "么", 1, true) then
        table.insert(out, { kind = "raw", text = "?" })
    elseif string.find(p, "[,%.!%?;:]") then
        table.insert(out, { kind = "raw", text = trim(p) })
    end
end

-- ============================================================================
-- split: untouched pieces ("raw") and glossary hits ("term")
-- ============================================================================
-- Entries are indexed by their first character, so a message is only compared
-- with the few entries that can start at each position (the glossary has about
-- 4,000 entries; testing all of them on every chat line costs frame time).
local buckets = nil          -- first character -> array of entries

local function firstChar(s, pos)
    local b = string.byte(s, pos)
    local l = 1
    if b >= 240 then l = 4 elseif b >= 224 then l = 3 elseif b >= 192 then l = 2 end
    return string.sub(s, pos, pos + l - 1)
end

local function buildKeys()
    buckets = {}
    if not WoWTranslateGlossary then return end
    local exactOnly = WoWTranslateGlossaryExactOnly or {}
    for k, v in pairs(WoWTranslateGlossary) do
        local l = charLen(k)
        if l > 1 and not exactOnly[k] then
            local c = firstChar(k, 1)
            if not buckets[c] then buckets[c] = {} end
            table.insert(buckets[c], {
                key = k, bytes = string.len(k), len = l, english = v,
                ascii = isAscii(k),
                number = string.find(k, "^%d+$") ~= nil,
            })
        end
    end
end

-- "88" is "bye", but not in "88金", "11:88", "(45,88)" or "88%". Entries that
-- are nothing but digits are only used when the number stands on its own.
local UNIT = {}
for _, c in ipairs(utf8chars("级点金银铜个分码号秒层组发件把次人块张一")) do UNIT[c] = true end

local function numberInContext(text, s, e)
    local before = string.sub(text, s - 1, s - 1)
    local after = string.sub(text, e + 1, e + 1)
    if s > 1 and string.find(before, "[/%.:,%+%-=]") then return true end
    if string.find(after, "[/:%%%)%+%-=]") then return true end
    if string.find(string.sub(text, e + 1, e + 2), "^[%.,]%d") then return true end
    return UNIT[string.sub(text, e + 1, e + 3)] == true
end

function WoWTranslate_GetGlossaryCount()
    local count = 0
    if WoWTranslateGlossary then
        for _ in pairs(WoWTranslateGlossary) do count = count + 1 end
    end
    return count
end

-- A lone "收" opening a clause means WTB ("收奥金锭"). Single-character
-- entries are skipped inside longer text, so it is handled here.
local SHOU = "收"
local PREV_PUNCT = { "，", "。", "！", "？", "、", "；", "：" }
local NEXT_BAD = {}
for _, c in ipairs(utf8chars("到了入藏费益据购钱人")) do NEXT_BAD[c] = true end

local function shouIsWtb(text, s, claimed)
    if claimed[s] then return false end
    local prevOk = (s == 1) or claimed[s - 1]
    -- "14G收...", "20收...": the price in front of what is wanted
    if not prevOk and string.find(string.sub(text, 1, s - 1), "%d[Gg]?$") then prevOk = true end
    if not prevOk then
        local pb = string.byte(text, s - 1)
        if pb and (pb == 32 or pb == 9 or (pb < 128 and string.find(string.char(pb), "^[,%.!%?;:]$"))) then
            prevOk = true
        else
            for _, p in ipairs(PREV_PUNCT) do
                if s > 3 and string.sub(text, s - 3, s - 1) == p then prevOk = true end
            end
        end
    end
    if not prevOk then return false end
    local nextChar = string.sub(text, s + 3, s + 5)
    if nextChar ~= "" and NEXT_BAD[nextChar] then return false end
    return true
end

-- A lone "奶" is the healer slot of a group advert ("来T 奶", "T奶", "奶=3").
-- Not inside a Chinese phrase, where it can be milk.
local NAI = "奶"
local function edgeOfWord(text, first, last, claimed)
    if claimed[first] or claimed[last] then return true end
    local b = string.byte(text, last)
    if first < 1 or not b or b < 128 then return true end
    local c = string.sub(text, last - 2, last)
    if first > last - 2 then c = string.sub(text, first, first + 2) end
    for _, p in ipairs(PREV_PUNCT) do
        if c == p then return true end
    end
    return false
end

-- Returns an array of { kind = "raw"|"term", text = ... } (for a term, text is
-- the English meaning).
function WoWTranslate_GlossarySplit(text)
    if not buckets then buildKeys() end
    local len = string.len(text)
    local claimed = {}
    local found = {}

    local function free(s, e)
        for i = s, e do
            if claimed[i] then return false end
        end
        return true
    end
    local function claim(s, e)
        for i = s, e do claimed[i] = true end
    end

    -- our own placeholders (item links) are never glossary material
    local pos = 1
    while true do
        local s, e = string.find(text, "http://[%w%.]+/%d+", pos)
        if not s then break end
        claim(s, e)
        pos = e + 1
    end

    -- every entry that occurs in the text, then the longest ones first
    local hits = {}
    for i = 1, len do
        local b = string.byte(text, i)
        if b < 128 or b >= 192 then
            local bucket = buckets[firstChar(text, i)]
            if bucket then
                for j = 1, table.getn(bucket) do
                    local entry = bucket[j]
                    local e = i + entry.bytes - 1
                    if e <= len and string.sub(text, i, e) == entry.key then
                        local ok = true
                        if entry.ascii and (isAsciiAlnumByte(string.byte(text, i - 1))
                            or isAsciiAlnumByte(string.byte(text, e + 1))) then
                            ok = false
                        end
                        if ok and entry.number and numberInContext(text, i, e) then ok = false end
                        if ok then
                            table.insert(hits, { s = i, e = e, len = entry.len, key = entry.key, english = entry.english })
                        end
                    end
                end
            end
        end
    end
    -- Chinese item names typed without a link
    local items = WoWTranslate_FindItemNames and WoWTranslate_FindItemNames(text)
    if items then
        for _, it in ipairs(items) do
            local key = string.sub(text, it.startPos, it.endPos)
            table.insert(hits, { s = it.startPos, e = it.endPos, len = charLen(key), key = key, english = it.replacement })
        end
    end
    table.sort(hits, function(a, b)
        if a.len ~= b.len then return a.len > b.len end
        if a.key ~= b.key then return a.key < b.key end
        return a.s < b.s
    end)
    for _, h in ipairs(hits) do
        if free(h.s, h.e) then
            claim(h.s, h.e)
            table.insert(found, { h.s, h.e, h.english })
        end
    end

    -- lone 收 = WTB
    local from = 1
    while true do
        local s = string.find(text, SHOU, from, true)
        if not s then break end
        if shouIsWtb(text, s, claimed) then
            claim(s, s + 2)
            table.insert(found, { s, s + 2, "WTB" })
        end
        from = s + 1
    end

    -- lone 奶 = healer
    from = 1
    while true do
        local s = string.find(text, NAI, from, true)
        if not s then break end
        if not claimed[s] and edgeOfWord(text, s - 1, s - 1, claimed) and edgeOfWord(text, s + 3, s + 3, claimed) then
            claim(s, s + 2)
            table.insert(found, { s, s + 2, "Healer" })
        end
        from = s + 1
    end

    table.sort(found, function(a, b) return a[1] < b[1] end)

    local out = {}
    local p = 1
    for _, hit in ipairs(found) do
        if hit[1] > p then addRaw(out, string.sub(text, p, hit[1] - 1), p > 1) end
        table.insert(out, { kind = "term", text = hit[3] })
        p = hit[2] + 1
    end
    if p <= len then addRaw(out, string.sub(text, p), false) end
    return out
end

-- ============================================================================
-- join / tidy / placeholders
-- ============================================================================
local function letterish(b)
    return b and (isAsciiAlnumByte(b) or b >= 128)
end

-- Joins pieces, adding a space only where two words would run together.
function WoWTranslate_GlossaryJoin(parts)
    local sb = ""
    for _, p in ipairs(parts) do
        if p ~= "" then
            if sb ~= "" then
                local last = string.byte(sb, string.len(sb))
                local first = string.byte(p, 1)
                if (letterish(last) or string.find(string.char(last), "^[,;:%?!%.]$")) and letterish(first) then
                    sb = sb .. " "
                elseif string.find(sb, "[%l%d]$") and string.find(p, "^%+%d") then
                    sb = sb .. " "                   -- "gloves" "+15 Agility"
                elseif string.find(sb, "[%d>][%+>]?$") and string.find(sb, "[%+>]$") and letterish(first) then
                    sb = sb .. " "                   -- "68+" "whisper spec"
                end
            end
            sb = sb .. p
        end
    end
    return sb
end

function WoWTranslate_GlossaryTidy(s)
    s = string.gsub(s, "%s+", " ")
    s = string.gsub(s, "%s+([%?!%.,;:])", "%1")
    s = string.gsub(s, "([%?!%.]),", "%1")
    s = string.gsub(s, "(%a)([,;])([%w%+])", "%1%2 %3")
    s = string.gsub(s, "(%a)%(need ", "%1 (need ")
    s = string.gsub(s, "%)(%w)", ") %1")
    s = string.gsub(s, "%.(%+%d)", ". %1")
    return trim(s)
end

local TOKEN = "[hH][tT][tT][pP][sS]?%s*:%s*/%s*/?%s*[gG][lL]%s*%.%s*[wW][tT]%s*/%s*(%d+)"

-- Puts the English terms back in place of the tokens. Returns nil if any token
-- got lost or mangled by the translator.
function WoWTranslate_GlossaryResolve(text, terms)
    local seen = {}
    local seenCount = 0
    local total = table.getn(terms)
    local replaced = string.gsub(text, TOKEN, function(num)
        local n = tonumber(num)
        if n and n >= 1 and n <= total then
            if not seen[n] then
                seen[n] = true
                seenCount = seenCount + 1
            end
            return " " .. terms[n] .. " "
        end
        return ""
    end)
    if seenCount == total then
        return WoWTranslate_GlossaryTidy(replaced)
    end
    return nil
end

-- True if a leftover raw piece still has something a translator must read
-- (Chinese or another script). Latin letters and digits between Chinese terms
-- are prices, abbreviations or English already, and symbols say nothing.
local function hasRealText(t)
    local probe = string.gsub(t, "\226[\128-\191][\128-\191]", "")
    probe = string.gsub(probe, "\227\128[\128-\191]", "")
    probe = string.gsub(probe, "\239[\188-\191][\128-\191]", "")
    return string.find(probe, "[\128-\255]") ~= nil
end

-- Looks for glossary terms in `text`. Returns nil when there are none.
-- Otherwise returns a table:
--   done      true when nothing but terms and punctuation is left -> `text`
--             is the final English, no translator needed
--   text      final English (when done)
--   tokenText the sentence with every term replaced by a token (to translate)
--   terms     the English terms, in token order
--   segs      the split pieces (for the piece-by-piece fallback)
function WoWTranslate_GlossaryPrepare(text)
    local segs = WoWTranslate_GlossarySplit(text)
    local anyTerm = false
    for _, seg in ipairs(segs) do
        if seg.kind == "term" then anyTerm = true end
    end
    if not anyTerm then return nil end

    local realText = false
    for _, seg in ipairs(segs) do
        if seg.kind == "raw" and hasRealText(seg.text) then realText = true end
    end

    if not realText then
        local pieces = {}
        for _, seg in ipairs(segs) do
            table.insert(pieces, seg.kind == "raw" and trim(seg.text) or seg.text)
        end
        return { done = true, text = WoWTranslate_GlossaryTidy(WoWTranslate_GlossaryJoin(pieces)), segs = segs }
    end

    local terms = {}
    local parts = {}
    for _, seg in ipairs(segs) do
        if seg.kind == "raw" then
            table.insert(parts, seg.text)
        else
            table.insert(terms, seg.text)
            table.insert(parts, " http://gl.wt/" .. table.getn(terms) .. " ")
        end
    end
    return { done = false, tokenText = table.concat(parts), terms = terms, segs = segs }
end

-- Compatibility: one call, English terms substituted straight into the text
-- (the old addon API; the live chat pipeline uses WoWTranslate_GlossaryPrepare).
function WoWTranslate_CheckGlossary(text)
    local exact, kind = WoWTranslate_CheckGlossaryExact(text)
    if exact then return exact, kind end
    local segs = WoWTranslate_GlossarySplit(text)
    local pieces, any = {}, false
    for _, seg in ipairs(segs) do
        if seg.kind == "term" then any = true end
        table.insert(pieces, seg.kind == "raw" and trim(seg.text) or seg.text)
    end
    if not any then return nil, nil end
    return WoWTranslate_GlossaryTidy(WoWTranslate_GlossaryJoin(pieces)), "glossary_partial"
end

-- Compatibility with the hub API used by companion addons:
-- directText, "glossary_partial", protectedText, terms   (or nil)
function WoWTranslate_CheckGlossaryPartial(text)
    local direct, kind = WoWTranslate_CheckGlossary(text)
    if not direct then return nil end
    local prep = WoWTranslate_GlossaryPrepare(text)
    if prep and not prep.done then
        return direct, "glossary_partial", prep.tokenText, prep.terms
    end
    return direct, "glossary_partial", direct, nil
end
