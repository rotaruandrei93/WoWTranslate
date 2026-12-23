-- WoWTranslate_GlossaryFixes.lua
-- Corrections found by reading real chat translations. Edit this file by hand.
-- It is loaded last, so an entry here replaces the same entry of
-- WoWTranslate_GlossaryData.lua (generated) and WoWTranslate_GlossaryExtra.lua.

local fixes = {
    -- wrong or clumsy in the generated list
    ["十字军"] = "Crusader",
    ["大佬"] = "pro",
    ["代工"] = "crafting service",
    ["安琪拉"] = "Ahn'Qiraj",
    [" 等等"] = ", etc.",
    ["，等等"] = ", etc.",
    [",等等"] = ", etc.",

    -- asking around
    ["在不在"] = "around?",
    ["在么"] = "around?",
    ["在不在线"] = "online?",
    ["附魔大佬"] = "enchanter",
    ["FM大佬"] = "enchanter",
    ["有附魔大佬"] = "any enchanter",
    ["有FM大佬"] = "any enchanter",
    ["有附魔的大佬"] = "any enchanter",
    ["有一起的吗"] = "anyone want to join?",
    ["有一起的么"] = "anyone want to join?",
    ["有一起的"] = "anyone want to join?",
    ["有没有一起的"] = "anyone want to join?",
    ["可以邮寄"] = "can mail",
    ["可邮寄"] = "can mail",

    -- the mage spell that puts up an object everyone can take oranges from
    -- (restores health and mana); 拉 = the group clicks to summon it
    ["拉个橘子"] = "summon the mage oranges",
    ["法师拉个橘子"] = "mage, please summon the oranges",
    ["拉橘子"] = "summon the mage oranges",
    ["拉下橘子"] = "summon the mage oranges",
    ["拉一下橘子"] = "summon the mage oranges",
    ["开个橘子"] = "summon the mage oranges",
    ["法师橘子"] = "mage oranges",
    ["吃橘子"] = "eat mage oranges",
    ["拿橘子"] = "take mage oranges",

    -- more real lines: enchant price lists, asking for crafters
    ["拉橘子了"] = "summoning the mage oranges",
    ["点门"] = "click the portal",
    ["拉橘子了，店门"] = "summoning the mage oranges, click the portal",   -- typo of 点门
    ["没拉出来"] = "the summon didn't work",
    ["开呗"] = "let's go",
    ["珠宝大师"] = "jewelcrafter",
    ["有珠宝大师在吗"] = "any jewelcrafter around?",
    ["有珠宝大佬在吗"] = "any jewelcrafter around?",
    ["有附魔大师在吗"] = "any enchanter around?",
    ["FM大师"] = "enchanter",
    ["附魔大师"] = "enchanter",
    ["的FM大师"] = " - enchanter",
    ["的附魔大师"] = " - enchanter",
    ["FM在吗"] = "any enchanter around?",
    ["谁能搞"] = "who can do",
    ["谁会做"] = "who can make",
    ["有会+"] = "anyone who can do +",
    ["谁能做"] = "who can make",
    ["有大佬开黑龙队"] = "anyone starting an Onyxia group",
    ["黑龙队"] = "Onyxia group",
    ["有大佬开"] = "anyone starting",
    ["请放过"] = "please spare",
    ["大佬请放过"] = "hey, please spare",
    ["野猪"] = "boar",
    ["让我来"] = "let me do it",
    ["屠魔"] = "Demonslaying",
    ["裂隙之泪"] = "Rift Tear",
    ["裂隙"] = "Rift Tear",
    ["狡诈"] = "Subtlety",
    ["骑乘"] = "Riding",
    ["1移速"] = "Minor Speed",
    ["移速"] = "move speed",
    ["1%加速"] = "+1% haste",
    ["1%吸血"] = "+1% Vampirism",
    ["2%格挡"] = "+2% block",
    ["1格挡"] = "+1% block",
    ["+2威胁"] = "+2% threat",
    ["威胁"] = "threat",
    ["三属性"] = "+3 All Stats",
    ["四属性"] = "+4 All Stats",
    ["肩急速"] = "shoulder haste",
    ["12治"] = "+12 Healing Power",
    ["时价"] = "market price",
    ["圣杯"] = "Grail of Forgotten Memories",
    ["微光白玉"] = "Shimmering Diamond Band",   -- best match, literally "shimmering white jade"; not confirmed
    ["明月附魔珠宝"] = "Mingyue enchanting & jewelcrafting",
    ["附魔珠宝"] = "enchanting & jewelcrafting",
    ["暴风银行"] = "Stormwind bank",
    ["暗/奥"] = "Shadow/Arcane",

    -- raid adverts
    ["许愿M"] = "whisper your SR",
    ["许龙头"] = "SR dragon head",
    ["橙图"] = "legendary recipe",
    ["任务队"] = "quest group",
    ["工会收人"] = "guild recruiting",
    ["公会收人"] = "guild recruiting",
    ["驻地"] = "based in",
    ["小克不是最后"] = "C'Thun Is Not the End",
    ["来能稳定参加工会活动的朋友"] = "looking for people who can raid with us regularly",
    ["能稳定参加工会活动"] = "can raid with us regularly",
    ["工会活动"] = "guild raids",
    ["两本连打"] = "2 raids back to back",
    ["三本连打"] = "3 raids back to back",

    -- enchants and gear
    ["免费代工附魔"] = "free enchanting (your mats)",
    ["免费代工"] = "free crafting (your mats)",
    ["代工附魔"] = "enchanting service",
    ["大树后"] = "behind the big tree",
    ["武器"] = "weapon",
    ["手腕"] = "bracers",
    ["鞋子"] = "boots",
    ["胸+3属性"] = "chest +3 All Stats",
    ["胸+4属性"] = "chest +4 All Stats",
    ["胸3属性"] = "chest +3 All Stats",
    ["胸4属性"] = "chest +4 All Stats",
    ["吸血"] = "Vampirism",
    ["烈焰,冰寒"] = "Fiery, Icy Chill",
    ["烈焰，冰寒"] = "Fiery, Icy Chill",
    ["附魔烈焰"] = "Fiery enchant",
    ["1速"] = "+1% haste",
    ["敏耐"] = "Agility/Stamina",
    ["+3属性"] = "+3 All Stats",
    ["+4属性"] = "+4 All Stats",
    ["3属性"] = "+3 All Stats",
    ["100生命"] = "+100 Health",
    ["火伤"] = "Fire Damage",
    ["冰伤"] = "Frost Damage",
    ["暗伤"] = "Shadow Damage",
    ["奥伤"] = "Arcane Damage",
    ["自然伤"] = "Nature Damage",
    ["奥/暗伤"] = "Arcane/Shadow Damage",
    ["暗/奥伤"] = "Shadow/Arcane Damage",
    ["火炕"] = "Fire Resist",          -- common typo of 火抗
    ["防等"] = "Defense",
    ["瑟马刺"] = "Thorium Spurs",
    ["瑟银马刺"] = "Thorium Spurs",
    ["瑟盾刺"] = "Thorium Shield Spike",
    ["瑟银盾刺"] = "Thorium Shield Spike",

    -- the /yell lines of popular addon packs
    ["自动喊话测试"] = "auto-yell test",
    ["最爱插件包真好用"] = "love this addon pack, it works great",
    ["乌龟服真好玩"] = "Turtle WoW is really fun",
}

-- 收 in front of a class is a guild recruiting, not a purchase
for cn, en in pairs({
    ["战士"] = "Warrior", ["法师"] = "Mage", ["盗贼"] = "Rogue", ["萨满"] = "Shaman",
    ["牧师"] = "Priest", ["猎人"] = "Hunter", ["术士"] = "Warlock", ["德鲁伊"] = "Druid",
    ["小德"] = "Druid", ["圣骑士"] = "Paladin", ["骑士"] = "Paladin",
}) do
    fixes["收" .. cn] = "recruiting " .. en
end

WoWTranslateGlossary = WoWTranslateGlossary or {}
for term, english in pairs(fixes) do WoWTranslateGlossary[term] = english end
