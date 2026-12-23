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
    clause = string.gsub(clause, "what's", "what is")
    clause = string.gsub(clause, "^please ", "")
    clause = string.gsub(clause, " please$", "")
    return clause
end

local function lookup(clause, question)
    local plain = normalize(clause)
    local full = normalize(expandWords(clause))
    if question and P[plain .. "?"] then return P[plain .. "?"] .. "？" end
    local hit = P[plain] or P[full]
    if hit then return hit .. (question and "？" or "") end
    if question then return nil end
    return WoWTranslate_CheckOutGlossaryExact and WoWTranslate_CheckOutGlossaryExact(plain) or nil
end

-- The whole message in Chinese when every clause of it is known, else nil.
function WoWTranslate_OutPhrase(text)
    if not text or string.find(text, "http://", 1, true) or string.find(text, "[\128-\255]") then return nil end
    local whole = not string.find(text, "?", 1, true) and lookup(text, false)
    if whole then return whole end
    local out, pos, len = {}, 1, string.len(text)
    while pos <= len do
        local s, e = string.find(text, "[,;%.!%?]+", pos)
        local clause = string.sub(text, pos, (s or len + 1) - 1)
        local marks = s and string.sub(text, s, e) or ""
        if string.find(clause, "%S") then
            local hit = lookup(clause, string.find(marks, "?", 1, true) ~= nil)
            if not hit then return nil end
            if string.find(marks, "!", 1, true) and not string.find(hit, "？", 1, true) then hit = hit .. "！" end
            table.insert(out, hit)
        end
        pos = (e or len) + 1
    end
    if table.getn(out) == 0 then return nil end
    local text2 = out[1]
    for i = 2, table.getn(out) do
        local endsClause = string.find(out[i - 1], "？$") or string.find(out[i - 1], "！$")
        text2 = text2 .. (endsClause and "" or "，") .. out[i]
    end
    return text2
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
