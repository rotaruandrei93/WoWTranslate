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
    ["1格挡"] = "+1% block", ["2格挡"] = "+2% block", ["+1格挡"] = "+1% block", ["+2格挡"] = "+2% block",
    ["+1急速"] = "+1% haste",
    ["暗炕"] = "Shadow Resist", ["冰炕"] = "Frost Resist", ["奥炕"] = "Arcane Resist", ["自然炕"] = "Nature Resist",
    -- quest messages other players' addons send, and the Winter Veil quests
    ["任务进度"] = "Quest progress", ["接受任务:"] = "Quest accepted:", ["接受任务："] = "Quest accepted:",
    ["姜饼"] = "Gingerbread Cookie", ["冬天爷爷来了！"] = "Greatfather Winter is Here!", ["冬天爷爷"] = "Greatfather Winter",
    ["被偷走的冬幕节礼物"] = "Stolen Winter Veil Treats", ["冬幕节的礼物"] = "Winter's Presents", ["驯鹿梅森"] = "Metzen the Reindeer",
    -- Onyxia adverts: how many may reserve the bag
    ["包不过4"] = "max 4 SR on the bag", ["包不过3"] = "max 3 SR on the bag", ["包不过5"] = "max 5 SR on the bag", ["包满"] = "bag SR full",
    ["来的报天赋"] = "whisper your spec to join", ["来奶"] = "LF Healer",
    ["艾米丽"] = "Emily", ["附魔珠宝店"] = "enchanting & jewelcrafting shop",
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

-- Sentences and set phrases LibreTranslate's Chinese model gets wrong (checked
-- with the model itself, version 3.5). They also match inside longer lines.
for cn, en in pairs({
    -- quests
    ["有人一起做任务吗"] = "anyone want to quest together?", ["一起做任务"] = "quest together", ["在哪里交"] = "where do I turn it in",
    ["在哪交"] = "where do I turn it in", ["在哪刷新"] = "where does it spawn", ["在哪里刷新"] = "where does it spawn", ["谁知道"] = "does anyone know",
    ["这个怪"] = "this mob", ["这个任务"] = "this quest", ["有人知道怎么去"] = "does anyone know how to get to", ["怎么去"] = "how do I get to",
    ["怎么开门"] = "how do I get in", ["帮我杀一下"] = "help me kill", ["谁能帮我"] = "can someone help me", ["来人帮忙"] = "need help",
    ["抢我怪"] = "is stealing my mobs", ["别抢怪"] = "don't steal mobs", ["别抢矿"] = "don't steal the ore", ["我先看到的"] = "I saw it first",
    ["在杀人"] = "is killing people", ["大家小心"] = "be careful everyone",
    -- in the group
    ["我被控了"] = "I'm crowd-controlled", ["被控了"] = "is crowd-controlled", ["快驱散"] = "dispel quickly", ["等我喝口蓝"] = "let me drink first", ["喝口蓝"] = "drink for mana",
    ["再打"] = "then fight", ["都散开"] = "spread out", ["散开"] = "spread out", ["别乱开怪"] = "don't pull randomly", ["先杀左边"] = "kill the left one first",
    ["先杀右边"] = "kill the right one first", ["谁把怪引过来了"] = "who pulled the mobs?", ["绑一个"] = "put one on", ["给治疗绑一个"] = "put one on the healer", ["有没有灵魂石"] = "is there a soulstone?",
    ["慢点"] = "slow down", ["速度来"] = "come quickly", ["来了就开"] = "starting as soon as you join", ["准备开了"] = "about to start", ["几点开始"] = "what time does it start", ["晚上几点"] = "what time tonight",
    ["开始打本"] = "start the run", ["几点开始打本"] = "what time does the run start", ["修装备"] = "repair", ["我先去修装备"] = "I'll go repair first", ["刚才掉线了"] = "I got disconnected", ["经常掉线"] = "I disconnect a lot",
    ["我网络不好"] = "my internet is bad", ["刚下班"] = "just got off work", ["等我十分钟"] = "give me 10 minutes",
    ["还缺人吗"] = "still need people?", ["你们的团"] = "your raid", ["有经验的"] = "experienced", ["有经验的治疗"] = "experienced healers", ["自由roll"] = "free roll", ["装备自由roll"] = "gear is free roll",
    ["会开锁的贼"] = "rogue who can pick locks", ["会开锁的"] = "who can pick locks", ["熟悉路线的"] = "people who know the route", ["抢劫任务"] = "heist quest", ["来个高级号带一下"] = "need a high level to carry",
    ["快刷"] = "fast run", ["归我"] = "is mine", ["出马归我"] = "mount is reserved for me", ["坐骑拍卖"] = "mount is auctioned", ["强力输出"] = "strong DPS", ["包装备"] = "gear guaranteed",
    ["已经打过了"] = "already done", ["今天CD已经打过了"] = "already done this lockout", ["下周再来"] = "I'll come next week", ["我想参加"] = "I want to join",
    ["守农场"] = "defend the Farm", ["来几个人守"] = "need a few people to defend", ["对面有高手"] = "the other side is strong", ["打不过"] = "can't beat them",
    -- people
    ["不好意思"] = "sorry", ["谢谢你的帮助"] = "thanks for your help", ["不用谢"] = "you're welcome", ["应该的"] = "no problem", ["哈哈哈笑死我了"] = "hahaha I'm dying of laughter", ["笑死我了"] = "I'm dying of laughter",
    ["加个好友"] = "add me as a friend", ["以后一起玩"] = "let's play together again", ["吃饭去了"] = "going to eat", ["一会回来"] = "back in a bit", ["老婆叫我了"] = "my wife is calling me", ["先下了"] = "logging off",
    ["新人求公会"] = "new player looking for a guild", ["公会招人"] = "guild is recruiting", ["我们公会招人"] = "our guild is recruiting", ["欢迎新手和老玩家"] = "new and old players welcome", ["每天晚上在线"] = "online every evening",
    ["多少级了"] = "what level", ["你多少级了"] = "what level are you?", ["要不要一起升级"] = "want to level together?", ["一起升级"] = "level together", ["恭喜发财"] = "wishing you prosperity", ["春节快乐"] = "Happy Chinese New Year",
    ["我的英语不好"] = "my English is bad", ["心态崩了"] = "I'm devastated", ["老玩家"] = "experienced players",
    -- trade
    ["多少钱卖"] = "how much?", ["便宜点"] = "cheaper", ["能便宜点吗"] = "can you go cheaper?", ["我没那么多金币"] = "I don't have that much gold", ["这把剑"] = "this sword", ["这把武器"] = "this weapon", ["这把斧"] = "this axe",
    ["这件我不要"] = "I don't want this one", ["你拿吧"] = "you take it", ["让给我好吗"] = "can I have it?", ["这个装备我需要"] = "I need this item", ["想要的密我"] = "whisper me if you want it", ["有多少要多少"] = "buying any amount",
    ["有多少收多少"] = "buying any amount", ["给小费"] = "will tip", ["有小费"] = "will tip", ["给钱"] = "will pay", ["长期收"] = "always buying", ["打包便宜"] = "cheaper as a bundle", ["材料自备"] = "I have the mats", ["材料自带"] = "bring your own mats",
    ["价格便宜"] = "cheap", ["安全可靠"] = "safe and reliable", ["价格太高了"] = "prices are too high", ["什么价格"] = "what price", ["现在什么价格"] = "what do they cost now", ["草药现在"] = "herbs now", ["草药"] = "herbs", ["免费做"] = "crafting for free",
    ["可以做瞄准镜"] = "can make scopes", ["瞄准镜"] = "scope", ["有没有人带小号刷本"] = "can anyone boost my alt?", ["不要跟他交易"] = "don't trade with them", ["卖金币的都去死"] = "to hell with gold sellers", ["代练冲级"] = "power-leveling service",
    ["谁有传送门去"] = "who has a portal to", ["开个门去"] = "please open a portal to",
    ["铁锭"] = "Iron Bar", ["铜锭"] = "Copper Bar", ["青铜锭"] = "Bronze Bar", ["银锭"] = "Silver Bar", ["金锭"] = "Gold Bar", ["秘银锭"] = "Mithril Bar", ["瑟银锭"] = "Thorium Bar",
    ["便宜卖了"] = "selling cheap", ["价格好商量"] = "price negotiable", ["没人买"] = "nobody buys it", ["有大量"] = "I have lots of",
    ["掉了什么"] = "what did it drop?", ["开个锁"] = "open a lock", ["帮忙开个锁"] = "please open a lock for me",
    -- the game
    ["我包满了"] = "my bags are full", ["包满了"] = "bags are full",
    ["我的号"] = "my character", ["新号"] = "new character", ["去不了"] = "can't go", ["刚死"] = "just died", ["快死了"] = "is almost dead", ["给我加个血"] = "heal me please", ["给个"] = "please give me",
    ["听指挥"] = "follow the raid leader", ["请指挥一下"] = "please tell me what to do", ["不知道打法"] = "I don't know the tactics", ["几点活动"] = "what time do you raid?", ["骂人的举报了"] = "I reported the one swearing",
    ["谁能帮我杀一下"] = "can someone help me kill", ["动不了"] = "can't move", ["再打叉叉"] = "then Cross", ["先打骷髅"] = "Skull first",
    ["服务器卡死了"] = "the server is lagging badly", ["这么卡"] = "so laggy", ["服务器怎么这么卡"] = "why is the server so laggy", ["什么时候维护"] = "when is the maintenance", ["插件报错了"] = "my addon shows an error", ["怎么办"] = "what do I do?",
    ["天赋怎么点"] = "how should I spend talents", ["单刷最厉害"] = "is best for soloing", ["哪个职业"] = "which class", ["什么宠物好"] = "what pet is good", ["能不能当坦克"] = "can they tank?", ["伤害怎么样"] = "how is the damage?",
    ["萨满增强"] = "Enhancement Shaman", ["在哪里弄"] = "where do I get it?", ["死了还能玩吗"] = "can you still play after you die?", ["不要吵架"] = "stop arguing", ["排队要多久"] = "how long is the queue?", ["有人打战场吗"] = "anyone for battlegrounds?",
}) do fixes[cn] = en end

-- from the saved file of December 24
for cn, en in pairs({
    -- raid adverts
    ["许愿+2"] = "SR +2", ["许愿+3"] = "SR +3", ["许愿+4"] = "SR +4", ["2分加许愿"] = "SR +2", ["加许愿"] = "with SR",
    ["许克印"] = "SR Mark of C'Thun", ["克印"] = "Mark of C'Thun", ["许尾王"] = "SR last boss loot", ["许龙头"] = "SR dragon head",
    ["药剂齐全"] = "full consumables", ["药水齐全"] = "full consumables", ["带装等许愿密"] = "whisper your ilvl and SR", ["来得带装等许愿密"] = "whisper your ilvl and SR",
    ["带装等许愿"] = "whisper your ilvl and SR", ["带装等许愿M"] = "whisper your ilvl and SR", ["带装等许愿MMM"] = "whisper your ilvl and SR", ["各职业"] = "all classes",
    ["KLZ下层"] = "Lower Karazhan Halls", ["拉人了"] = "summoning now", ["来任意输出"] = "LF any DPS", ["任意输出"] = "any DPS",
    ["橙链"] = "Bindings", ["眼睛都没人"] = "nobody needs the Eye", ["橙链，眼睛都没人"] = "nobody needs the Bindings or the Eye", ["橙链眼睛都没人"] = "nobody needs the Bindings or the Eye",
    ["水晶剑满"] = "crystal sword SR full", ["无小怪CD"] = "no-trash lockout", ["收个"] = "WTB a", ["卡下无小怪CD"] = "Lower Karazhan Halls no-trash lockout",
    ["最好能长期合作"] = "long-term preferred", ["长期合作"] = "long-term",
    ["打黑上吗"] = "for UBRS?", ["有人打黑上吗"] = "anyone for UBRS?", ["有打黑上的吗"] = "anyone for UBRS?", ["有人来不"] = "anyone coming?",
    ["没有BWL吗"] = "no BWL?", ["还有黑翼的团队吗"] = "is there still a BWL raid?",
    ["来霜鬃空心任务吧"] = "let's do Frostmane Hollow quests", ["霜鬃空心"] = "Frostmane Hollow", ["来霜××洞穴任务跑吧"] = "let's do a Frostmane Hollow quest run",
    ["可以灭3次，超过1小时就行"] = "3 wipes are allowed, as long as it lasts over 1 hour",
    -- guild adverts
    ["白天党快来加入"] = "daytime players, come join", ["白天党快来加入《白日梦》"] = "daytime players, come join <Daydream>", ["白天党"] = "daytime players", ["《白日梦》"] = "<Daydream>", ["驻地藏宝"] = "based in Booty Bay",
    ["周1周2白天团"] = "daytime raids Monday and Tuesday", ["白天团"] = "daytime raid", ["欢迎新老玩家"] = "new and old players welcome",
    ["来稳定强力各职业"] = "LF reliable strong players of all classes", ["补各强力稳定职业"] = "LF reliable strong players of all classes",
    ["补稳定暴力输出职业"] = "LF reliable strong DPS",
    -- crafting
    ["代工所有腰带扣"] = "crafting all belt buckles", ["所有腰带扣"] = "all belt buckles", ["腰带扣"] = "belt buckle",
    ["夜幕"] = "Nightfall", ["奥金斧"] = "Arcanite Reaper", ["歼灭者"] = "Annihilator", ["大地坚守壁垒"] = "Bulwark of Enduring Earth",
    -- messages of the game and of trade addons
    ["获得经验值："] = "Experience gained: ", ["交易结果: 交易完成"] = "Trade result: completed", ["交易结果: 交易取消"] = "Trade result: cancelled", ["对方:"] = "They gave: ",
    ["我方:"] = "I gave: ", ["的交易:"] = ":",
    -- people
    ["雪球刷了"] = "Snowball is up", ["速来"] = "come quickly", ["雪球还有好久"] = "still a long time until Snowball",
    ["我已释放圣盾术，大明江山永固"] = "I cast Divine Shield, long live the Ming Empire", ["想换几件装备"] = "I want to replace a few pieces of gear",
    ["早点休息，养好精神再玩"] = "get some rest early and play again when you're fresh", ["还是一定要去下新的啊"] = "do I really have to download the new one?",
    ["老的客户端还能用的吧"] = "the old client still works, right?", ["不行你在综合里找找"] = "if not, try asking in General", ["桌子起"] = "table is up",
    ["有时间带我去神庙，打点装备用用吗"] = "do you have time to take me to Sunken Temple to get some gear?",
    ["你真厉害，对了，休息之前可以给点G，我学学技能吗"] = "you're amazing. By the way, could you give me some gold before you log off, so I can train my skills?",
    ["领完 学习后 没了"] = "gone after I claimed and learned it?", ["使用完就没了"] = "it's gone after using it", ["怎么坐骑里找不到"] = "why can't I find it in the mounts?",
    ["箱子里开出的坐骑学习了没找到啊，咋回事"] = "I learned the mount from the box but can't find it, what's going on?", ["箱子开出来的"] = "from the box",
    ["感觉有点牛逼"] = "looks pretty awesome", ["啥情况"] = "what's going on?", ["咋回事"] = "what's going on?",
    ["天地本宽，而鄙者自隘"] = "the world is wide, only small minds make it narrow",
}) do fixes[cn] = en end
for cn, en in pairs({ ["铁炉堡"] = "Ironforge", ["暴风城"] = "Stormwind", ["奥格瑞玛"] = "Orgrimmar", ["藏宝海湾"] = "Booty Bay" }) do
    fixes["在 " .. cn .. " 与"] = "in " .. en .. ", trade with"
end
for cn, en in pairs({
    ["法师"] = "Mage", ["牧师"] = "Priest", ["猎人"] = "Hunter", ["战士"] = "Warrior", ["盗贼"] = "Rogue", ["萨满"] = "Shaman", ["术士"] = "Warlock",
    ["德鲁伊"] = "Druid", ["骑士"] = "Paladin", ["圣骑士"] = "Paladin", ["坦克"] = "Tank", ["治疗"] = "Healer",
}) do
    fixes["来" .. cn .. "、"] = "LF " .. en .. ", "
end
fixes["来SM"], fixes["来LR"], fixes["来MS"], fixes["来FS"] = "LF Shaman", "LF Hunter", "LF Priest", "LF Mage"

-- "<quest>完成。": only behind a quest name, 完成 is an ordinary word elsewhere
for _, quest in ipairs({ "冬天爷爷来了！", "被偷走的冬幕节礼物", "冬幕节的礼物", "驯鹿梅森", "冬幕节" }) do
    fixes[quest .. "完成。"] = "Quest completed: " .. (fixes[quest] or "The Feast of Winter Veil")
end

-- "我是战士", "求战士": a class behind these words
for cn, en in pairs({
    ["战士"] = "a Warrior", ["法师"] = "a Mage", ["盗贼"] = "a Rogue", ["萨满"] = "a Shaman", ["牧师"] = "a Priest", ["猎人"] = "a Hunter",
    ["术士"] = "a Warlock", ["德鲁伊"] = "a Druid", ["小德"] = "a Druid", ["圣骑士"] = "a Paladin", ["骑士"] = "a Paladin",
    ["坦克"] = "a tank", ["治疗"] = "a healer", ["奶妈"] = "a healer", ["奶德"] = "a Resto Druid", ["奶骑"] = "a Holy Paladin", ["奶萨"] = "a Resto Shaman", ["暗牧"] = "a Shadow Priest",
}) do
    fixes["我是" .. cn] = "I'm " .. en
    fixes["那个" .. cn] = "that " .. string.sub(en, 3)
    fixes["左边那个" .. cn] = "the " .. string.sub(en, 3) .. " on the left"
    fixes["右边那个" .. cn] = "the " .. string.sub(en, 3) .. " on the right"
end

WoWTranslateGlossary = WoWTranslateGlossary or {}
for term, english in pairs(fixes) do WoWTranslateGlossary[term] = english end
