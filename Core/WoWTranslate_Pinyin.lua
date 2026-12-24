-- WoWTranslate_Pinyin.lua
-- How a Chinese character name is pronounced: "萱萱" -> "Xuanxuan". Most names are
-- wordplay a translator cannot get right, but everybody can type the sound.

local sounds = nil      -- character -> syllable, built on first use

local function build()
    sounds = {}
    for syllable, chars in pairs(WoWTranslate_PinyinData or {}) do
        for c in string.gfind(chars, "[\224-\239][\128-\191][\128-\191]") do sounds[c] = syllable end
    end
end

-- one-character family names: "杨小洁" is "Yang Xiaojie", not "Yangxiaojie"
local SURNAMES = {}
for c in string.gfind("王李张刘陈杨赵黄周吴徐孙胡朱高林何郭马罗梁宋郑谢韩唐冯于董萧程曹袁邓许傅沈曾彭吕苏卢蒋蔡贾丁魏薛叶阎余潘杜戴夏钟汪田任姜范方石姚谭廖邹熊金陆郝孔白崔康毛邱秦江史顾侯邵孟龙万段雷钱汤尹黎易常武乔贺赖龚文柳張劉陳楊趙黃吳孫馬羅鄭謝韓馮蕭鄧許呂蘇盧蔣賈葉閻鍾陸顧",
    "[\224-\239][\128-\191][\128-\191]") do SURNAMES[c] = true end

local function capital(word)
    return string.upper(string.sub(word, 1, 1)) .. string.sub(word, 2)
end

-- The name in Latin letters, or nil when a character is not Chinese or unknown.
function WoWTranslate_Pinyin(name)
    if not name or name == "" then return nil end
    if not sounds then build() end
    name = WoWTranslate_CleanName(name)
    local list, chars = {}, {}
    local pos, len = 1, string.len(name)
    while pos <= len do
        local c = string.sub(name, pos, pos + 2)
        local syllable = sounds[c]
        if not syllable then return nil end
        table.insert(list, syllable)
        table.insert(chars, c)
        pos = pos + 3
    end
    local n = table.getn(list)
    if n == 0 then return nil end
    -- words of two syllables, the last one may have three
    local words = {}
    local i = 1
    if n == 3 and SURNAMES[chars[1]] then
        table.insert(words, capital(list[1]))
        i = 2
    end
    while i <= n do
        local take = 2
        if n - i + 1 == 3 then take = 3 elseif n - i + 1 == 1 then take = 1 end
        table.insert(words, capital(table.concat(list, "", i, i + take - 1)))
        i = i + take
    end
    return table.concat(words, " ")
end

-- "萱萱": a doubled syllable is a pet name, there is nothing to translate
local function isDoubled(name)
    name = WoWTranslate_CleanName(name)
    return string.len(name) == 6 and string.sub(name, 1, 3) == string.sub(name, 4, 6)
end

-- What the server makes of a name it does not understand is often a sentence.
local SENTENCE = { "^I ", "^I'", "^It's ", "^It is ", "^You ", "^You're ", "^He's ", "^She's ", "^There ", "^We ", "^They ",
    "^We're ", "^We'll ", "^They're ", "^But ", "^And ", "^Oh, " }

-- Name to show for the server's answer (nil: it had none). Second result: true
-- when it is the pronunciation.
function WoWTranslate_NameFromServer(name, translation)
    local bad = not translation or translation == ""
    if not bad and string.len(WoWTranslate_CleanName(name)) <= 15 then
        for i = 1, table.getn(SENTENCE) do
            if string.find(translation, SENTENCE[i]) then bad = true end
        end
    end
    if not bad then return translation, false end
    local sound = WoWTranslate_Pinyin(name)
    if sound then return sound, true end
    return translation, false
end

-- Pronunciation when the server need not be asked at all, else nil.
function WoWTranslate_NameWithoutServer(name)
    if isDoubled(name) then return WoWTranslate_Pinyin(name) end
    return nil
end

-- "Bench (Bandeng)": the meaning, and how to say or type it
function WoWTranslate_NameWithSound(name, translation)
    local sound = WoWTranslate_Pinyin(name)
    local function letters(s) return (string.gsub(string.lower(s), "[^a-z]", "")) end
    if not sound or letters(sound) == letters(translation) then return translation end
    return translation .. " (" .. sound .. ")"
end
