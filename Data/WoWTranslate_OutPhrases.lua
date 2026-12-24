-- WoWTranslate_OutPhrases.lua
-- English -> Chinese for whole messages and clauses you type. The translator is
-- poor at short chat lines ("inv pls", "omw"), so the usual ones are listed here
-- the way Chinese players write them. Edit by hand; keys in lower case, without
-- "please" and without punctuation at the end.

local P = {
    -- hello and goodbye
    ["hi"] = "你好", ["hello"] = "你好", ["hey"] = "你好", ["hi all"] = "大家好", ["hello all"] = "大家好",
    ["hi everyone"] = "大家好", ["hello everyone"] = "大家好", ["hi guys"] = "大家好",
    ["good morning"] = "早上好", ["good evening"] = "晚上好", ["good night"] = "晚安",
    ["bye"] = "拜拜", ["goodbye"] = "再见", ["bye all"] = "大家再见", ["see you"] = "回头见", ["cya"] = "回头见",
    ["see you later"] = "回头见", ["see you tomorrow"] = "明天见", ["have fun"] = "玩得开心", ["take care"] = "保重",
    ["how are you"] = "你好吗", ["wb"] = "欢迎回来", ["welcome back"] = "欢迎回来", ["welcome"] = "欢迎",
    -- manners
    ["thanks"] = "谢谢", ["thank you"] = "谢谢", ["thanks a lot"] = "非常感谢", ["thank you very much"] = "非常感谢",
    ["thank you all"] = "谢谢大家", ["thanks all"] = "谢谢大家", ["thanks everyone"] = "谢谢大家",
    ["thanks for the group"] = "谢谢组我", ["thanks for the run"] = "谢谢大家，辛苦了", ["thanks for the help"] = "谢谢帮忙",
    ["thanks for the summon"] = "谢谢拉我", ["thanks for the invite"] = "谢谢邀请",
    ["you're welcome"] = "不客气", ["no problem"] = "没问题", ["no worries"] = "没关系",
    ["sorry"] = "不好意思", ["my bad"] = "我的错", ["my mistake"] = "我的错", ["sorry about that"] = "不好意思",
    ["good job"] = "干得漂亮", ["gj"] = "干得漂亮", ["well played"] = "打得好", ["wp"] = "打得好", ["nice"] = "不错",
    ["gz"] = "恭喜", ["grats"] = "恭喜", ["gratz"] = "恭喜", ["congrats"] = "恭喜", ["congratulations"] = "恭喜",
    ["good luck"] = "祝好运", ["good luck everyone"] = "祝大家好运",
    -- yes, no
    ["yes"] = "是的", ["yeah"] = "是的", ["yep"] = "是的", ["no"] = "不", ["nope"] = "不", ["ok"] = "好的",
    ["okay"] = "好的", ["k"] = "好的", ["kk"] = "好的", ["sure"] = "可以", ["of course"] = "当然",
    ["maybe"] = "也许", ["i don't know"] = "我不知道", ["idk"] = "我不知道", ["i understand"] = "明白了",
    ["i don't understand"] = "我看不懂", ["no thanks"] = "不用了，谢谢", ["not now"] = "现在不行",
    ["i don't speak chinese"] = "我不会中文，用的是翻译插件", ["i am using a translator"] = "我用的是翻译插件",
    ["do you speak english"] = "你会英语吗",
    -- groups
    ["inv"] = "组我", ["invite"] = "组我", ["inv me"] = "组我", ["invite me"] = "组我", ["can i join"] = "我能进组吗",
    ["can you invite me"] = "能组我吗", ["can i get an invite"] = "能组我吗", ["can i come"] = "我能来吗",
    ["is there still a spot"] = "还有位置吗", ["any spots left"] = "还有位置吗", ["spots left"] = "还有位置吗",
    ["still need"] = "还缺人", ["still looking"] = "还缺人", ["still lfm"] = "还缺人",
    ["still need?"] = "还缺人吗", ["still looking?"] = "还缺人吗", ["still lfm?"] = "还缺人吗",
    ["do you need a tank"] = "缺坦克吗", ["do you need a healer"] = "缺奶妈吗", ["do you need dps"] = "缺输出吗",
    ["need a tank"] = "缺坦克", ["need a healer"] = "缺奶妈", ["last spot"] = "最后一个位置", ["group is full"] = "满了",
    ["we are full"] = "满了", ["full"] = "满了", ["one more and go"] = "再来一个就走", ["one more"] = "再来一个",
    ["can i join your guild"] = "我能加入你们公会吗", ["guild invite"] = "能拉我进公会吗", ["ginv"] = "能拉我进公会吗",
    ["what level are you"] = "你多少级", ["what class are you"] = "你是什么职业", ["what is your spec"] = "你什么天赋",
    ["what spec are you"] = "你什么天赋", ["can you tank"] = "你能坦吗", ["can you heal"] = "你能奶吗",
    ["i can tank"] = "我能坦", ["i can heal"] = "我能奶", ["i am tank"] = "我是坦克", ["i am healer"] = "我是奶妈",
    ["i am dps"] = "我是输出", ["who is tanking"] = "谁当坦克", ["who is healing"] = "谁来奶",
    ["add me"] = "加我好友", ["add me as friend"] = "加我好友", ["friend me"] = "加我好友",
    -- meeting up
    ["omw"] = "在路上了", ["on my way"] = "在路上了", ["coming"] = "来了", ["i am coming"] = "我来了",
    ["i am here"] = "我到了", ["here"] = "到了", ["where are you"] = "你在哪", ["where"] = "在哪",
    ["wait"] = "等一下", ["wait for me"] = "等等我", ["one sec"] = "稍等", ["1 sec"] = "稍等", ["one moment"] = "稍等",
    ["one minute"] = "等我一分钟", ["1 min"] = "等我一分钟", ["give me a minute"] = "等我一分钟", ["hold on"] = "稍等",
    ["summon me"] = "拉我一下", ["can you summon me"] = "能拉我一下吗", ["can someone summon me"] = "谁能拉我一下",
    ["need summon"] = "需要拉人", ["summon"] = "拉一下", ["click the portal"] = "点门", ["click portal"] = "点门",
    ["click the stone"] = "点石头", ["follow me"] = "跟着我", ["follow"] = "跟上", ["let's go"] = "走吧", ["lets go"] = "走吧",
    ["go"] = "走", ["ready"] = "准备好了", ["i am ready"] = "我准备好了", ["are you ready"] = "准备好了吗",
    ["ready?"] = "准备好了吗", ["rdy"] = "准备好了", ["everyone ready"] = "都准备好了吗", ["not ready"] = "还没好",
    ["can you open a portal"] = "能开个门吗", ["brb"] = "马上回来", ["back"] = "回来了", ["i am back"] = "我回来了",
    ["i have to go"] = "我得走了", ["i need to go"] = "我得走了", ["gtg"] = "我得走了", ["g2g"] = "我得走了",
    ["i am going to sleep"] = "我去睡觉了", ["time for bed"] = "该睡觉了",
    -- in the dungeon
    ["wait for mana"] = "等蓝", ["need mana"] = "等蓝", ["mana"] = "等蓝", ["low mana"] = "蓝不多了",
    ["i am oom"] = "我没蓝了", ["oom"] = "没蓝了", ["heal"] = "奶我", ["heal me"] = "奶我", ["heal the tank"] = "奶坦克",
    ["pull"] = "开怪", ["pulling"] = "开怪了", ["pull when ready"] = "准备好就开怪", ["don't pull"] = "别开怪",
    ["stop"] = "停", ["stop dps"] = "停手", ["stop attacking"] = "停手", ["run"] = "快跑", ["wipe"] = "灭了",
    ["wipe it"] = "灭了重来", ["release"] = "释放跑尸", ["don't release"] = "别释放", ["do not release"] = "别释放",
    ["res"] = "救我", ["rez"] = "救我", ["res me"] = "救我", ["rez me"] = "救我", ["res wipe"] = "救人",
    ["need buffs"] = "求BUFF", ["buff me"] = "给我上BUFF", ["buffs"] = "求BUFF", ["water"] = "求水",
    ["can i have water"] = "能给点水吗", ["skip it"] = "跳过", ["skip"] = "跳过", ["next"] = "下一个", ["again"] = "再来",
    ["let's do another run"] = "再来一次吧", ["lets do another run"] = "再来一次吧", ["one more run"] = "再来一次",
    ["again?"] = "再来一次吗", ["which way"] = "走哪边", ["this way"] = "走这边", ["who has the key"] = "谁有钥匙",
    ["careful"] = "小心", ["behind"] = "后面", ["patrol"] = "巡逻", ["cc this"] = "控住这个", ["kill this first"] = "先杀这个",
    -- loot
    ["roll"] = "Roll点", ["need"] = "需求", ["greed"] = "贪婪", ["pass"] = "放弃", ["can i roll"] = "我能Roll吗",
    ["can i have it"] = "能给我吗", ["do you need it"] = "你需要吗", ["i need it"] = "我需要", ["i don't need it"] = "我不需要",
    ["ms > os"] = "主天赋优先，副天赋其次", ["ms>os"] = "主天赋优先，副天赋其次", ["free roll"] = "自由Roll",
    -- trade
    ["how much"] = "多少钱", ["how much gold"] = "多少金", ["price"] = "什么价", ["too expensive"] = "太贵了",
    ["cheaper"] = "便宜点", ["deal"] = "成交", ["sold"] = "卖掉了", ["is it still available"] = "还在吗",
    ["still available"] = "还在吗", ["trade me"] = "交易我", ["open trade"] = "交易我", ["where do we meet"] = "在哪见",
    ["cod"] = "付款邮寄", ["can you mail it"] = "能邮寄吗", ["send it by mail"] = "邮寄给我",
    ["any enchanter around"] = "有附魔师在吗", ["any mage around"] = "有法师在吗", ["any warlock around"] = "有术士在吗",
    ["can you craft"] = "你能做吗", ["do you have mats"] = "你有材料吗", ["i have mats"] = "我有材料",
    ["pst"] = "私聊我", ["whisper me"] = "密我",
    ["i sent you the mats"] = "材料邮寄给你了", ["i sent it"] = "寄给你了", ["check your mail"] = "看一下邮箱",
    -- sentences the translator gets wrong
    ["lol"] = "哈哈", ["haha"] = "哈哈", ["lmao"] = "哈哈哈", ["what"] = "什么", ["why"] = "为什么", ["who"] = "谁",
    ["roll for loot"] = "Roll装备", ["repair"] = "修一下装备", ["repair your armor"] = "修一下装备", ["repair your gear"] = "修一下装备",
    ["i need to repair"] = "我得去修装备", ["kite the boss"] = "风筝BOSS", ["kite it"] = "风筝它", ["interrupt"] = "打断",
    ["interrupt the heal"] = "打断治疗", ["interrupt the boss"] = "打断BOSS", ["stay behind the boss"] = "站在BOSS背后",
    ["get behind the boss"] = "站到BOSS背后", ["move out of the fire"] = "别站在火里", ["don't stand in fire"] = "别站在火里",
    ["don't stand in the fire"] = "别站在火里", ["you have aggro"] = "你OT了", ["you pulled aggro"] = "你OT了",
    ["i have aggro"] = "我OT了", ["watch aggro"] = "注意仇恨", ["wait for aggro"] = "等仇恨", ["let me tank"] = "我来坦",
    ["i will tank"] = "我来坦", ["i will heal"] = "我来奶", ["you tank"] = "你来坦", ["you heal"] = "你来奶",
    ["i pulled by accident"] = "我误拉了", ["sorry i pulled by accident"] = "不好意思，我误拉了",
    ["let me drink"] = "我先喝口水", ["let me drink first"] = "我先喝口水", ["drinking"] = "喝水中",
    ["we wiped"] = "我们灭了", ["everyone run back"] = "大家跑尸回来", ["run back"] = "跑尸回来", ["running back"] = "跑尸中",
    ["give me buffs"] = "给我上BUFF", ["you play very well"] = "你打得很好", ["you play well"] = "你打得很好",
    ["well done"] = "干得漂亮", ["thanks for waiting"] = "谢谢你们等我", ["sorry i am late"] = "不好意思，我来晚了",
    ["i got disconnected"] = "我掉线了", ["i disconnected"] = "我掉线了", ["disconnected"] = "掉线了", ["dc"] = "掉线了", ["lag"] = "卡了",
    ["i am lagging"] = "我卡了", ["my internet is bad"] = "我网络不好", ["i have never done this dungeon"] = "我第一次打这个副本",
    ["i have never done this dungeon before"] = "我第一次打这个副本", ["first time here"] = "我第一次来", ["i am new"] = "我是新手",
    ["do you know the tactics"] = "你知道打法吗", ["who is the raid leader"] = "谁是团长", ["who is leader"] = "谁是队长",
    ["can you dispel me"] = "能驱散我吗", ["dispel me"] = "驱散我", ["is it soft reserved"] = "这个是软保留的吗",
    ["is this soft reserved"] = "这个是软保留的吗", ["is this item soft reserved"] = "这件是软保留的吗",
    ["one more to click"] = "再来一个点石头的", ["need one more to click the stone"] = "再来一个点石头的",
    ["i can summon"] = "我能拉人", ["i will summon"] = "我来拉人", ["we can summon"] = "我们能拉人", ["can you share the quest"] = "能共享任务吗",
    ["share quest"] = "共享任务", ["share the quest"] = "共享任务", ["where do i turn in this quest"] = "这个任务在哪交",
    ["do you want to join our guild"] = "想加入我们公会吗", ["do you want to join"] = "想来吗", ["want to join"] = "来吗",
    ["are you free"] = "你有空吗", ["switch target"] = "转火",
}

-- short forms the translator does not know; also cleans what it gets to read
local WORDS = {
    u = "you", ur = "your", r = "are", pls = "please", plz = "please", plx = "please", thx = "thanks", ty = "thanks",
    tyvm = "thank you very much", dont = "don't", cant = "can't", wont = "won't", doesnt = "doesn't", didnt = "didn't",
    im = "I am", ive = "I have", b4 = "before", rly = "really", ppl = "people", sry = "sorry",
    sec = "second", mins = "minutes", tmrw = "tomorrow", tmr = "tomorrow", tho = "though", coz = "because",
    cuz = "because", bc = "because", smth = "something", sb = "somebody", rn = "right now", wanna = "want to",
    gonna = "going to", gotta = "have to", lemme = "let me", ench = "enchant", prof = "profession", rdy = "ready",
    msg = "message", lvl = "level", lvls = "levels", atm = "at the moment", gz = "congratulations", grats = "congratulations",
}

local function expandWords(text)
    return (string.gsub(text, "([%a%d'>]+)", function(w)
        return WORDS[string.lower(w)] or w      -- Lua 5.0 deletes the word when nil is returned
    end))
end

-- Short forms written out. Links and tokens ("http://...") are left alone.
function WoWTranslate_ExpandShortForms(text)
    local out, pos = {}, 1
    while true do
        local s, e = string.find(text, "http://%S+", pos)
        if not s then break end
        table.insert(out, expandWords(string.sub(text, pos, s - 1)))
        table.insert(out, string.sub(text, s, e))
        pos = e + 1
    end
    table.insert(out, expandWords(string.sub(text, pos)))
    return table.concat(out)
end

local function normalize(clause)
    clause = string.lower(clause)
    clause = string.gsub(clause, "%s+", " ")
    clause = string.gsub(clause, "^[%s%-]+", "")
    clause = string.gsub(clause, "%s+$", "")
    clause = string.gsub(clause, "i'm", "i am")
    clause = string.gsub(clause, "i'll", "i will")
    clause = string.gsub(clause, "who's", "who is")
    clause = string.gsub(clause, "where's", "where is")
    clause = string.gsub(clause, "what's", "what is")
    clause = string.gsub(clause, "^please ", "")
    clause = string.gsub(clause, " please$", "")
    return clause
end

-- Sentence patterns. The slot is a known WoW term, an item link or a number.
-- %1 in the Chinese is the slot; "吗" sentences are asked, with or without "?".
local PATTERNS = {
    { "^i am an? (.+)$", "我是%1" }, { "^i am level (%d+)$", "我%1级" }, { "^i am lvl (%d+)$", "我%1级" }, { "^level (%d+)$", "%1级" },
    { "^any (.+) around$", "有%1在吗" }, { "^any (.+) here$", "有%1在吗" }, { "^is there an? (.+)$", "有%1吗" },
    { "^do you have (.+)$", "你有%1吗" }, { "^does anyone have (.+)$", "谁有%1" }, { "^who has (.+)$", "谁有%1" },
    { "^how much for (.+)$", "%1多少钱" }, { "^how much is (.+)$", "%1多少钱" }, { "^how much do you want for (.+)$", "%1你要多少钱" },
    { "^price for (.+)$", "%1什么价" }, { "^price of (.+)$", "%1什么价" }, { "^i will pay (.+)$", "我出%1", "price" },
    { "^i can pay (.+)$", "我能出%1", "price" }, { "^i have (.+)$", "我有%1" }, { "^i need (.+)$", "我需要%1" }, { "^we need (.+)$", "我们缺%1" },
    { "^i am selling (.+)$", "我出%1" }, { "^i want to buy (.+)$", "我想买%1" }, { "^i am looking for (.+)$", "我在找%1" },
    { "^can you craft (.+)$", "你能做%1吗" }, { "^can anyone craft (.+)$", "有人能做%1吗" }, { "^i can craft (.+)$", "我能做%1" },
    { "^can you trade me (.+)$", "能把%1交易给我吗" }, { "^can i have (.+)$", "能给我%1吗" }, { "^can i buy (.+)$", "我能买%1吗" },
    { "^where is (.+)$", "%1在哪" }, { "^i am in (.+)$", "我在%1" }, { "^i am at (.+)$", "我在%1" }, { "^go to (.+)$", "去%1" },
    { "^come to (.+)$", "来%1" }, { "^meet me in (.+)$", "在%1见" }, { "^meet me at (.+)$", "在%1见" }, { "^meet in (.+)$", "在%1见" },
    { "^can you port me to (.+)$", "能开门送我去%1吗" }, { "^port to (.+)$", "求去%1的门" }, { "^portal to (.+)$", "求去%1的门" },
    { "^(.+) only$", "只要%1" }, { "^wait for (.+)$", "等%1" }, { "^kill (.+) first$", "先杀%1" }, { "^heal (.+)$", "奶%1" },
    { "^brb (%d+) mins?$", "离开%1分钟" }, { "^brb (%d+) minutes?$", "离开%1分钟" }, { "^back in (%d+) mins?$", "%1分钟后回来" },
    { "^back in (%d+) minutes?$", "%1分钟后回来" }, { "^(%d+) mins?$", "%1分钟" }, { "^(%d+) minutes?$", "%1分钟" },
    { "^i will be there in (%d+) minutes?$", "我%1分钟后到" }, { "^gz on level (%d+)$", "恭喜升到%1级" },
}

local MONEY = { g = "金", gold = "金", silver = "银" }

-- the/a/some in front of a slot say nothing in Chinese, Russian or Korean
local function slotText(slot, kind, l)
    local term = l and l.terms[slot]
    slot = string.gsub(slot, "^the ", "")
    slot = string.gsub(slot, "^an? ", "")
    slot = string.gsub(slot, "^some ", "")
    local money = l and l.money or MONEY
    local _, _, amount, unit = string.find(slot, "^(%d[%d%.\2]*)%s?(%a+)$")
    if amount and money[unit] then return amount .. money[unit] end
    if kind == "price" then return nil end
    if string.find(slot, "^%d+$") then return slot end
    local _, _, link, each = string.find(slot, "^\1(%d+)\1(.*)$")
    if link and each == "" then return " http://ph.wt/" .. link .. " " end
    if l then return term or l.terms[slot] or l.terms[(string.gsub(slot, "s$", ""))] end
    return WoWTranslate_CheckOutGlossaryExact and (WoWTranslate_CheckOutGlossaryExact(slot)
        or string.find(slot, "s$") and WoWTranslate_CheckOutGlossaryExact(string.sub(slot, 1, -2))) or nil
end

-- second result: the sentence is a question by itself
local function fromPattern(clause, l)
    local patterns = l and l.patterns or PATTERNS
    for i = 1, table.getn(patterns) do
        local p = patterns[i]
        local _, _, slot = string.find(clause, p[1])
        if slot then
            local own = slotText(slot, p[3], l)
            local s, e = string.find(p[2], "%1", 1, true)
            if own and s then return string.sub(p[2], 1, s - 1) .. own .. string.sub(p[2], e + 1), p[4] end
        end
    end
    return nil
end

-- One clause in the other language, or nil. l: a table of
-- WoWTranslate_OutPhrases_Langs.lua, nil for Chinese.
local function lookup(clause, question, l)
    local phrases, mark = l and l.phrases or P, l and l.mark or "？"
    local plain = normalize(clause)
    local full = normalize(expandWords(clause))
    if question and phrases[plain .. "?"] then return phrases[plain .. "?"] .. mark end
    local hit, asks = phrases[plain] or phrases[full], false
    if not hit then hit, asks = fromPattern(plain, l) end
    if not hit then hit, asks = fromPattern(full, l) end
    if not hit and l then hit = l.advert(plain, l) or l.advert(full, l) or l.terms[plain] end
    if hit then return hit .. ((question or asks) and mark or "") end
    if question or l then return nil end
    return WoWTranslate_CheckOutGlossaryExact and WoWTranslate_CheckOutGlossaryExact(plain) or nil
end

local GREETING = { hi = true, hello = true, hey = true, ok = true, lol = true }
local NOT_BEHIND = { all = true, everyone = true, guys = true, there = true, everybody = true }

-- The message cut at its punctuation: { source, translation or nil }.
local function clauses(text, l)
    text = string.gsub(text, "http://ph%.wt/(%d+)", "\1%1\1")       -- item links
    if string.find(text, "http://", 1, true) or string.find(text, "[\128-\255]") then return nil end
    -- "hi can i join" is "hi, can i join"
    local _, _, first, second = string.find(text, "^%s*(%a+)%s+(%a+)")
    if first and GREETING[string.lower(first)] and not NOT_BEHIND[string.lower(second)] then
        text = string.gsub(text, "^%s*(%a+)%s+", "%1, ")
    end
    text = string.gsub(text, "(%d)%.(%d)", "%1\2%2")                -- "1.5g" is one number
    local list, pos, len = {}, 1, string.len(text)
    while pos <= len do
        local s, e = string.find(text, "[,;%.!%?]+", pos)
        local clause = string.sub(text, pos, (s or len + 1) - 1)
        local marks = s and string.sub(text, s, e) or ""
        if string.find(clause, "%S") then
            local hit = lookup(clause, string.find(marks, "?", 1, true) ~= nil, l)
            if hit then
                hit = string.gsub(hit, "\2", ".")
                local mark, bang = l and l.mark or "？", l and l.bang or "！"
                if string.find(marks, "!", 1, true) and not string.find(hit, mark, 1, true) then hit = hit .. bang end
            end
            local source = string.gsub(clause .. marks, "\1(%d+)\1", "http://ph.wt/%1")
            source = string.gsub(source, "\2", ".")
            table.insert(list, { source, hit })
        end
        pos = (e or len) + 1
    end
    return list
end

-- Two parts of a message put together, with a comma unless one ends a sentence.
function WoWTranslate_OutJoin(a, b, lang)
    if not a or a == "" then return b end
    if not b or b == "" then return a end
    a = string.gsub(a, "%s+$", "")
    b = string.gsub(b, "^%s+", "")
    local ends = string.find(a, "[!%?,]$") or string.find(a, "？$") or string.find(a, "！$") or string.find(a, "，$")
    if not ends then
        if string.sub(a, -3) == "。" then a = string.sub(a, 1, -4) end
        a = string.gsub(a, "%.+$", "")
    end
    if lang == "zh" then return a .. (ends and "" or "，") .. b end
    return a .. (ends and " " or ", ") .. b
end

-- The whole message translated when every clause of it is known, else nil.
function WoWTranslate_OutPhrase(text, lang)
    lang = lang or "zh"
    local l = lang ~= "zh" and WoWTranslate_OutLanguage(lang) or nil
    if not text or (lang ~= "zh" and not l) then return nil end
    local list = clauses(text, l)
    if not list or table.getn(list) == 0 then return nil end
    local out = nil
    for i = 1, table.getn(list) do
        if not list[i][2] then return nil end
        out = WoWTranslate_OutJoin(out, list[i][2], lang)
    end
    return out
end

-- For a message that is only partly known: the known start and end in the other
-- language and the English in between, which is all the server gets to see.
function WoWTranslate_OutSplit(text, lang)
    local l = lang ~= "zh" and WoWTranslate_OutLanguage(lang) or nil
    if lang ~= "zh" and not l then return nil, text, nil end
    local list = clauses(text, l)
    local n = list and table.getn(list) or 0
    if n < 2 then return nil, text, nil end
    local first, last = 1, n
    local head, tail = nil, nil
    while first <= n and list[first][2] do
        head = WoWTranslate_OutJoin(head, list[first][2], lang)
        first = first + 1
    end
    while last > first and list[last][2] do
        tail = tail and WoWTranslate_OutJoin(list[last][2], tail, lang) or list[last][2]
        last = last - 1
    end
    if first > n or (not head and not tail) then return nil, text, nil end
    local middle = ""
    for i = first, last do middle = middle .. list[i][1] end
    middle = string.gsub(middle, "^%s+", "")
    if tail then middle = string.gsub(middle, "[,;]+$", "") end
    return head, middle, tail
end

-- Small words between glossary terms of an advert: "LF tank and healer for MC".
local LINK = {
    ["for"] = " ", ["and"] = "和", ["or"] = "或", ["in"] = " ", ["at"] = " ", ["on"] = " ", ["then"] = "，",
    ["go"] = "走", ["now"] = "现在", ["each"] = "一个", ["ea"] = "一个", ["please"] = "", ["pls"] = "", ["plz"] = "",
    ["a"] = "", ["an"] = "", ["the"] = "", ["run"] = " ", ["need"] = "缺", ["lf"] = "求", ["more"] = " ",
    ["free"] = "免费", ["with"] = "带", ["selling"] = "出", ["buying"] = "收",
}

-- Finishes an advert without the server when nothing but terms, links, prices
-- and small words is in it. `protected` has the terms as http://gl.wt/N.
function WoWTranslate_OutAdvert(protected, terms)
    local out = {}
    if string.find(string.lower(" " .. protected .. " "), "%Wto%W") then return nil end     -- a sentence, no advert
    for word in string.gfind(protected, "%S+") do
        local _, _, n, tail = string.find(word, "^http://gl%.wt/(%d+)(.*)$")
        if n then
            table.insert(out, terms[tonumber(n)] .. tail)
        elseif string.find(word, "^http://") or not string.find(word, "%a") or string.find(word, "^%d+[GgYy][,%.]?$") then
            table.insert(out, " " .. word .. " ")
        else
            local _, _, bare, marks = string.find(word, "^([%a']+)([,%.!]*)$")
            local cn = bare and LINK[string.lower(bare)]
            if not cn then return nil end
            table.insert(out, cn .. marks)
        end
    end
    local text = table.concat(out)
    text = string.gsub(text, "%s+", " ")
    text = string.gsub(text, "^ ", "")
    text = string.gsub(text, " $", "")
    text = string.gsub(text, " ([,%.!%]])", "%1")
    text = string.gsub(text, "%[ ", "[")
    return text
end
