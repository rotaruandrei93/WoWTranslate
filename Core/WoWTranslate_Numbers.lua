-- WoWTranslate_Numbers.lua
-- Chinese numbers in chat: prices ("两千五"), days ("每周三"), times ("晚八点半"),
-- durations ("一个半小时") and open places in a group ("缺一个坦两个奶").
-- Rewritten to English before the glossary sees the text.
-- Lua 5.0: patterns work on bytes, so characters are read one by one.

local DIGIT = { ["零"] = 0, ["一"] = 1, ["二"] = 2, ["两"] = 2, ["三"] = 3, ["四"] = 4, ["五"] = 5,
    ["六"] = 6, ["七"] = 7, ["八"] = 8, ["九"] = 9 }
local UNIT = { ["十"] = 10, ["百"] = 100, ["千"] = 1000, ["万"] = 10000 }

-- "四百一组" is 400 a stack, not 410
local CLAUSE = { ["，"] = true, ["。"] = true, ["！"] = true, ["？"] = true, ["、"] = true, ["；"] = true }
local PIECES = {}
for c in string.gfind("个组瓶条次件把张本套只颗块份根包朵", "[\224-\239][\128-\191][\128-\191]") do PIECES[c] = true end

local function chars(text)
    local list = {}
    local i, n = 1, string.len(text)
    while i <= n do
        local b = string.byte(text, i)
        local l = 1
        if b >= 240 then l = 4 elseif b >= 224 then l = 3 elseif b >= 192 then l = 2 end
        table.insert(list, string.sub(text, i, i + l - 1))
        i = i + l
    end
    return list
end

-- does `word` start at character i? returns the position behind it
local function at(c, i, word)
    local w = chars(word)
    for k = 1, table.getn(w) do
        if c[i + k - 1] ~= w[k] then return nil end
    end
    return i + table.getn(w)
end

local function anyOf(c, i, words)
    for k = 1, table.getn(words) do
        local next = at(c, i, words[k][1])
        if next then return next, words[k][2] end
    end
    return nil
end

-- Number at character i: value, position behind it, true if it has 百/千/万.
local function number(c, i)
    local from = i
    local plain = ""
    while c[i] and string.find(c[i], "^%d$") do plain = plain .. c[i] i = i + 1 end
    if plain ~= "" then
        if c[i] == "." and c[i + 1] and string.find(c[i + 1], "^%d$") then
            plain = plain .. "."
            i = i + 1
            while c[i] and string.find(c[i], "^%d$") do plain = plain .. c[i] i = i + 1 end
        end
        local value = tonumber(plain)
        if (c[i] == "千" or c[i] == "万") and c[i + 1] ~= "万" then return value * UNIT[c[i]], i + 1, true end
        return value, i, false
    end
    if not DIGIT[c[i]] and c[i] ~= "十" then return nil end
    local total, digit, last, big = 0, nil, nil, false
    while c[i] do
        if DIGIT[c[i]] then
            if digit and digit ~= 0 then break end         -- "一二": not one number
            if big and c[i] == "一" and PIECES[c[i + 1]] then break end
            digit = DIGIT[c[i]]
            if digit == 0 then last = nil end               -- "一千零五" is 1005
        elseif UNIT[c[i]] then
            local u = UNIT[c[i]]
            if last and u >= last and u ~= 10000 then break end
            if u > 10 then big = true end
            if u == 10000 then total = (total + (digit or 0)) * u else total = total + (digit or 1) * u end
            digit, last = nil, u
        else
            break
        end
        i = i + 1
    end
    if digit then
        -- "两千五" is 2500, "一百二" is 120
        if last and last >= 100 then total = total + digit * last / 10 else total = total + digit end
    end
    if i == from then return nil end
    return total, i, big
end

-- ---------------------------------------------------------------- open places
local VERBS = { { "还缺", "need" }, { "还差", "need" }, { "还要", "need" }, { "缺", "need" }, { "差", "need" }, { "来", "LF" }, { "求", "LF" } }
local ROLES = {
    { "坦克", "tank" }, { "坦", "tank" }, { "T", "tank" }, { "t", "tank" },
    { "奶妈", "healer" }, { "奶", "healer" }, { "治疗", "healer" }, { "N", "healer" }, { "n", "healer" }, { "H", "healer" },
    { "输出", "DPS" }, { "DPS", "DPS" }, { "dps", "DPS" }, { "D", "DPS" }, { "d", "DPS" },
    { "法师", "mage" }, { "术士", "warlock" }, { "牧师", "priest" }, { "战士", "warrior" }, { "盗贼", "rogue" }, { "贼", "rogue" },
    { "猎人", "hunter" }, { "萨满", "shaman" }, { "小德", "druid" }, { "德鲁伊", "druid" }, { "骑士", "paladin" }, { "圣骑士", "paladin" },
}
local NOT_AFTER = { ["粉"] = true, ["茶"] = true, ["酪"] = true, ["牛"] = true, ["奶"] = true, ["糖"] = true }

local function places(c, i)
    local pos, verb = anyOf(c, i, VERBS)
    if not pos then return nil end
    local list = {}
    while true do
        local value, next, big = number(c, pos)
        if value and (big or value > 39 or value < 1) then break end
        local p = next or pos
        local counted = at(c, p, "个")
        if not value and not counted then break end
        p = counted or p
        local behind, role = anyOf(c, p, ROLES)
        if not behind then break end
        local after = c[behind]
        if after and NOT_AFTER[after] then break end
        if string.find(c[behind - 1], "^%a$") and after and string.find(after, "^%a$") then break end
        value = value or 1
        if value > 1 and role ~= "DPS" then role = role .. "s" end
        table.insert(list, value .. " " .. role)
        pos = behind
        -- "1坦、2奶", "1坦 2奶"
        while c[pos] == "、" or c[pos] == " " or c[pos] == "和" do
            local v = number(c, pos + 1)
            if not v then break end
            pos = pos + 1
        end
    end
    -- "差奶和T", "缺T和奶": without numbers it takes two roles to be sure
    if table.getn(list) == 0 and verb == "need" then
        while true do
            local behind, role = anyOf(c, pos, ROLES)
            if not behind or (string.find(c[behind - 1], "^%a$") and c[behind] and string.find(c[behind], "^%a$")) then break end
            table.insert(list, role)
            pos = behind
            if (c[pos] == "和" or c[pos] == "、" or c[pos] == "/" or c[pos] == " ") and anyOf(c, pos + 1, ROLES) then pos = pos + 1 else break end
        end
        if table.getn(list) < 2 then return nil end
    end
    if table.getn(list) == 0 then return nil end
    return " " .. verb .. " " .. table.concat(list, ", ") .. " ", pos
end

-- ---------------------------------------------------------------- days
local DAYS = { ["一"] = "Monday", ["二"] = "Tuesday", ["三"] = "Wednesday", ["四"] = "Thursday", ["五"] = "Friday",
    ["六"] = "Saturday", ["日"] = "Sunday", ["天"] = "Sunday" }
local WEEK = { { "每个星期", "every " }, { "每星期", "every " }, { "每周", "every " }, { "下个星期", "next " }, { "下星期", "next " },
    { "下周", "next " }, { "本周", "this " }, { "这周", "this " }, { "上周", "last " }, { "星期", "" }, { "礼拜", "" }, { "周", "" } }
local COUNTERS = { ["个"] = true, ["次"] = true, ["本"] = true, ["团"] = true, ["只"] = true, ["把"] = true, ["件"] = true, ["起"] = true }

local function weekday(c, i)
    if i > 1 and (DIGIT[c[i - 1]] or string.find(c[i - 1], "^%d$") or c[i - 1] == "几") then return nil end   -- "一周一次"
    local pos, lead = anyOf(c, i, WEEK)
    if not pos or not DAYS[c[pos]] then return nil end
    if COUNTERS[c[pos + 1]] then return nil end                      -- "每周一次" is once a week
    local list = {}
    while DAYS[c[pos]] do
        if c[pos] == "天" and table.getn(list) > 0 then return nil end    -- "周三天"
        table.insert(list, DAYS[c[pos]])
        pos = pos + 1
        if c[pos] == "、" and DAYS[c[pos + 1]] and not COUNTERS[c[pos + 2]] then pos = pos + 1 end
    end
    return " " .. lead .. table.concat(list, "/") .. " ", pos
end

-- ---------------------------------------------------------------- times
local WHEN = {
    { "今天晚上", "tonight" }, { "今晚上", "tonight" }, { "今晚", "tonight" }, { "明天晚上", "tomorrow", "pm" }, { "明晚", "tomorrow", "pm" },
    { "每天晚上", "every day", "pm" }, { "每晚", "every day", "pm" }, { "晚上", "", "pm" }, { "晚", "", "pm" },
    { "今天下午", "today", "pm" }, { "明天下午", "tomorrow", "pm" }, { "下午", "", "pm" }, { "中午", "", "noon" },
    { "明天早上", "tomorrow", "am" }, { "早上", "", "am" }, { "上午", "", "am" }, { "凌晨", "", "am" },
}
local STARTS = { "开始", "开打", "开组", "集合", "进组", "进本", "准时", "开本", "开" }

local VAGUE = { ["早"] = true, ["晚"] = true, ["快"] = true, ["慢"] = true, ["有"] = true, ["差"] = true, ["多"] = true, ["少"] = true }

local function clock(c, i)
    local pos, day, half = nil, "", nil
    for k = 1, table.getn(WHEN) do
        pos = at(c, i, WHEN[k][1])
        if pos then
            day, half = WHEN[k][2], WHEN[k][3] or "pm"
            break
        end
    end
    local hour, next = number(c, pos or i)
    if not hour or hour ~= math.floor(hour) or c[next] ~= "点" then return nil end
    next = next + 1
    if c[next] == "钟" then next = next + 1 end
    local minutes = nil
    if c[next] == "半" then
        minutes, next = 30, next + 1
    else
        local m, behind = number(c, next)
        if m and m >= 5 and m <= 59 and m == math.floor(m) then
            minutes, next = m, behind
            if c[next] == "分" then next = next + 1 end
        end
    end
    local suffix = ""
    if half then
        if hour > 12 or hour < 1 then return nil end
        -- "晚3点" can be 3 am; the afternoon is clear
        if half == "pm" and hour < 5 and not (at(c, i, "下午") or at(c, i, "今天下午") or at(c, i, "明天下午")) then
            return nil
        end
        if half == "noon" then half = "pm" end
        if hour == 12 and half == "pm" and not at(c, i, "中午") then suffix = minutes and " am" or " midnight" else suffix = " " .. half end
    elseif hour >= 13 and hour <= 24 then
        minutes = minutes or 0                                      -- 20点 -> 20:00
    elseif hour >= 1 and hour <= 12 then
        -- a bare "5点" can be five points: it needs something more
        if VAGUE[c[i - 1]] then return nil end                      -- "早一点开始": a bit earlier
        local sure = minutes == 30
        for k = 1, table.getn(STARTS) do
            if at(c, next, STARTS[k]) then sure = true end
        end
        if not sure then return nil end
        if not minutes then suffix = " o'clock" end
    else
        return nil
    end
    local text = tostring(hour)
    if minutes then text = text .. string.format(":%02d", minutes) end
    if day ~= "" then day = day .. " " end
    return " " .. day .. text .. suffix .. " ", next
end

-- ---------------------------------------------------------------- durations, amounts
local function duration(c, i)
    local value, pos = number(c, i)
    if c[i] == "半" then
        local behind = at(c, i, "半个小时") or at(c, i, "半小时")
        if behind then return " half an hour ", behind end
        return nil
    end
    if not value or c[i - 1] == "第" then return nil end
    local p = pos
    if c[p] == "个" then p = p + 1 end
    if c[p] == "半" and (at(c, p + 1, "小时") or at(c, p + 1, "钟头")) then value, p = value + 0.5, p + 1 end
    local behind = at(c, p, "小时") or at(c, p, "钟头")
    if behind then
        local text = value .. (value == 1 and " hour " or " hours ")
        local done = at(c, behind, "结束")
        if done then return " done in " .. text, done end
        return " " .. text, behind
    end
    behind = at(c, pos, "分钟")
    if behind then return " " .. value .. " min ", behind end
    if c[pos] == "天" and c[pos + 1] ~= "赋" then return " " .. value .. (value == 1 and " day " or " days "), pos + 1 end
    return nil
end

-- 金 and 银 are money only when no material follows ("20金锭" = 20 gold bars)
local MATERIAL = {}
for _, m in ipairs(chars("锭矿条牙色属针丝刚带戒刃叶棒剑团行")) do MATERIAL[m] = true end

-- "20金一个": 20g each
local PER = { ["组"] = " per stack ", ["次"] = " per run " }
for _, m in ipairs(chars("个件把张瓶颗块条根只本")) do PER[m] = " each " end

-- "我42级", "四十二级", "1-60级"
local function level(c, i)
    local pos, me = i, false
    if c[i] == "我" then
        me, pos = true, i + 1
        if c[pos] == "是" then pos = pos + 1 end
    end
    if c[pos - 1] and not me and string.find(c[pos - 1], "^[%a%d%-~%+]$") then return nil end
    local value, next = number(c, pos)
    if not value or value > 63 or value < 1 or value ~= math.floor(value) then return nil end
    local text = tostring(value)
    if c[next] == "-" or c[next] == "~" or c[next] == "到" then
        local upper, behind = number(c, next + 1)
        if upper and upper <= 63 then text, next = text .. "-" .. upper, behind end
    end
    if c[next] ~= "级" then return nil end
    return (me and " I'm level " or " level ") .. text .. " ", next + 1
end

-- "出30组符文布", "收2组": stacks, only behind buying and selling words
local TRADE = { ["出"] = "WTS", ["收"] = "WTB", ["卖"] = "WTS" }
local function stacks(c, i)
    local verb = TRADE[c[i]]
    if not verb or (c[i - 1] and string.byte(c[i - 1]) >= 128 and not CLAUSE[c[i - 1]]) then return nil end
    local value, next = number(c, i + 1)
    if not value then return nil end
    if c[next] == "组" then return " " .. verb .. " " .. value .. (value == 1 and " stack " or " stacks "), next + 1 end
    if PER[c[next]] and c[next] ~= "次" then return " " .. verb .. " " .. value .. " ", next + 1 end
    return nil
end

local function amount(c, i)
    if i > 1 and (string.find(c[i - 1], "^[%d%.]$") or c[i - 1] == "第") then return nil end
    local value, pos, big = number(c, i)
    if not value then return nil end
    local digits = string.find(c[i], "^%d$")
    if (c[pos] == "金" or c[pos] == "银") and not MATERIAL[c[pos + 1]] then
        local unit = c[pos] == "金" and "g" or "s"
        pos = pos + 1
        if c[pos] == "币" then pos = pos + 1 end
        local per = c[pos] == "一" and PER[c[pos + 1]]
        if per then return " " .. value .. unit .. per, pos + 2 end
        return " " .. value .. unit .. " ", pos
    end
    if big then
        if c[pos] == "G" or c[pos] == "g" then return " " .. value .. "g ", pos + 1 end
        return " " .. value .. (c[pos] and string.byte(c[pos]) >= 128 and "" or " "), pos
    end
    if not digits and value >= 10 and not c[pos] then return " " .. value .. " ", pos end
    return nil
end

local RULES = { places, weekday, clock, duration, level, stacks, amount }

local TRIGGERS = { "级", "出", "收", "卖", "缺", "差", "来", "求", "要", "周", "星期", "礼拜", "点", "时", "分钟", "钟头", "天", "金", "银", "百", "千", "万" }

function WoWTranslate_ChineseNumbers(text)
    local needed = false
    for k = 1, table.getn(TRIGGERS) do
        if string.find(text, TRIGGERS[k], 1, true) then needed = true break end
    end
    if not needed then return text end
    local c = chars(text)
    local out = {}
    local i, n = 1, table.getn(c)
    while i <= n do
        local new, next = nil, nil
        -- item links and other tokens stay as they are
        local link = at(c, i, "http://")
        if link then
            while c[link] and not string.find(c[link], "^%s$") and string.byte(c[link]) < 128 do link = link + 1 end
            new, next = table.concat(c, "", i, link - 1), link
        else
            for k = 1, table.getn(RULES) do
                new, next = RULES[k](c, i)
                if new then break end
            end
        end
        if new then
            table.insert(out, new)
            i = next
        else
            -- a number no rule wanted is copied whole, not looked at again digit by digit
            local _, behind = number(c, i)
            local last = behind and behind - 1 or i
            table.insert(out, table.concat(c, "", i, last))
            i = last + 1
        end
    end
    local result = table.concat(out)
    if result == text then return text end
    result = string.gsub(result, "^ +", "")
    return (string.gsub(result, " +$", ""))
end
