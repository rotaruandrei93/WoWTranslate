-- Chinese numbers, times and group places; names by sound.
dofile("Core/WoWTranslate_Numbers.lua")
dofile("Data/WoWTranslate_SharedDict.lua")
dofile("Data/WoWTranslate_Pinyin.data.lua")
dofile("Core/WoWTranslate_Pinyin.lua")
local total, failures = 0, 0
local function eq(name, got, want)
    total = total + 1
    if got ~= want then
        failures = failures + 1
        print("FAIL " .. name .. "\n   got:  " .. tostring(got) .. "\n   want: " .. tostring(want))
    end
end
local function num(zh, want)
    local got = string.gsub(WoWTranslate_ChineseNumbers(zh), "%s+$", "")
    eq(zh, got, want or zh)
end
-- amounts
num("两千五", "2500") num("一百二", "120") num("一千零五十金", "1050g") num("一百五十金", "150g")
num("2万金", "20000g") num("三百万", "3000000") num("四百一组", "400一组") num("两千一个", "2000一个")
num("收奥金锭20金一个", "收奥金锭 20g each") num("5金一组", "5g per stack") num("出30组符文布", "WTS 30 stacks 符文布")
num("我四十二级", "I'm level 42") num("1-60级", "level 1-60") num("差奶和T", "need healer, tank") num("缺奶") num("升级") num("出去") num("出了什么事") num("20金锭") num("20金团") num("14G收奥术水晶CD") num("第一百次") num("千万别拉") num("万一")
-- group places
num("缺一个坦", "need 1 tank") num("缺一个坦两个奶", "need 1 tank, 2 healers") num("缺1坦2奶3输出", "need 1 tank, 2 healers, 3 DPS")
num("来个奶", "LF 1 healer") num("还缺1T1N", "need 1 tank, 1 healer") num("喝一杯奶茶") num("差3个人") num("来一起") num("差不多") num("T1套装")
-- days
num("每周三", "every Wednesday") num("下周一", "next Monday") num("每周二四六", "every Tuesday/Thursday/Saturday")
num("每周一次") num("一周一次") num("周末")
-- times
num("晚八点", "8 pm") num("今晚八点半集合", "tonight 8:30 pm 集合") num("周一晚7点半安其拉", "Monday  7:30 pm 安其拉")
num("下午3点", "3 pm") num("早上9点", "9 am") num("凌晨3点", "3 am") num("中午12点", "12 pm") num("晚上12点", "12 midnight")
num("20点开打", "20:00 开打") num("8点开始", "8 o'clock 开始") num("晚3点") num("早一点开始") num("晚一点开始") num("5点天赋") num("点我头像")
-- durations
num("一个半小时", "1.5 hours") num("半小时", "half an hour") num("10分钟", "10 min") num("两小时", "2 hours") num("第三天") num("今天")
-- links stay whole
num("http://ph.wt/12 20金", "http://ph.wt/12  20g")

-- names by sound
eq("doubled name", WoWTranslate_NameWithoutServer("萱萱"), "Xuanxuan")
eq("normal name asks the server", WoWTranslate_NameWithoutServer("奥义"), nil)
eq("family name", WoWTranslate_Pinyin("杨小洁"), "Yang Xiaojie")
eq("decoration", WoWTranslate_Pinyin("占戈丶丶"), "Zhange")
eq("traditional characters", WoWTranslate_Pinyin("戰龍在野"), "Zhanlong Zaiye")
eq("mixed name has no sound", WoWTranslate_Pinyin("Bob萱"), nil)
eq("Japanese has no sound", WoWTranslate_Pinyin("ひら"), nil)
eq("a sentence is no name", (WoWTranslate_NameFromServer("嘚不德", "I'm sorry")), "Debude")
eq("no answer", (WoWTranslate_NameFromServer("嘚不德", nil)), "Debude")
eq("good answer kept", (WoWTranslate_NameFromServer("奥义", "Secret Art")), "Secret Art")
eq("Iron is no sentence", (WoWTranslate_NameFromServer("铁甲", "Iron Armor")), "Iron Armor")
eq("meaning and sound", WoWTranslate_NameWithSound("板凳", "Bench"), "Bench (Bandeng)")
eq("sound only once", WoWTranslate_NameWithSound("萱萱", "Xuanxuan"), "Xuanxuan")

print(string.format("%d checks, %d failed", total, failures))
if failures > 0 then os.exit(1) end
