-- WoWTranslate_OutPhrases_Langs.lua
-- English -> Russian and Korean, for what you type. Same idea as
-- WoWTranslate_OutPhrases.lua (Chinese): the translator is poor at short chat
-- lines (Korean "hi" came back as "fat bear"), so the usual ones are listed.
-- Edit by hand: { English in lower case, Russian, Korean }.

local LINES = {
    { "hi", "привет", "안녕하세요" }, { "hello", "привет", "안녕하세요" }, { "hey", "привет", "안녕하세요" },
    { "hi all", "всем привет", "모두 안녕하세요" }, { "hello all", "всем привет", "모두 안녕하세요" },
    { "hi everyone", "всем привет", "모두 안녕하세요" }, { "hello everyone", "всем привет", "모두 안녕하세요" },
    { "good morning", "доброе утро", "좋은 아침이에요" }, { "good evening", "добрый вечер", "좋은 저녁이에요" },
    { "good night", "спокойной ночи", "안녕히 주무세요" }, { "gn", "спокойной ночи", "안녕히 주무세요" },
    { "bye", "пока", "안녕히 계세요" }, { "bye all", "всем пока", "모두 안녕히 계세요" }, { "cya", "увидимся", "또 봐요" },
    { "see you", "увидимся", "또 봐요" }, { "see you later", "увидимся", "나중에 봐요" }, { "see you tomorrow", "до завтра", "내일 봐요" },
    { "wb", "с возвращением", "어서 오세요" }, { "welcome back", "с возвращением", "어서 오세요" }, { "welcome", "добро пожаловать", "환영합니다" },
    { "thanks", "спасибо", "감사합니다" }, { "thank you", "спасибо", "감사합니다" }, { "thank you very much", "большое спасибо", "정말 감사합니다" },
    { "thanks a lot", "большое спасибо", "정말 감사합니다" }, { "thanks all", "всем спасибо", "모두 감사합니다" },
    { "thanks everyone", "всем спасибо", "모두 감사합니다" }, { "thanks for the group", "спасибо за группу", "파티 감사합니다" },
    { "thanks for the run", "спасибо за поход", "수고하셨습니다" }, { "thanks for the help", "спасибо за помощь", "도와주셔서 감사합니다" },
    { "thanks for the summon", "спасибо за призыв", "소환 감사합니다" }, { "thanks for the invite", "спасибо за приглашение", "초대 감사합니다" },
    { "you're welcome", "пожалуйста", "천만에요" }, { "np", "не за что", "괜찮아요" }, { "no problem", "не проблема", "괜찮아요" },
    { "sorry", "извините", "죄송합니다" }, { "my bad", "моя ошибка", "제 실수예요" }, { "my mistake", "моя ошибка", "제 실수예요" },
    { "good job", "отличная работа", "잘했어요" }, { "gj", "отличная работа", "잘했어요" }, { "well played", "хорошо сыграно", "잘했어요" },
    { "nice", "круто", "좋아요" }, { "gg", "хорошо поиграли", "수고하셨습니다" }, { "gz", "поздравляю", "축하합니다" },
    { "grats", "поздравляю", "축하합니다" }, { "congratulations", "поздравляю", "축하합니다" }, { "good luck", "удачи", "행운을 빌어요" },
    { "lol", "ахах", "ㅋㅋㅋ" }, { "haha", "ахах", "ㅋㅋㅋ" },
    { "yes", "да", "네" }, { "yeah", "да", "네" }, { "no", "нет", "아니요" }, { "ok", "ок", "네" }, { "okay", "ок", "네" }, { "k", "ок", "네" },
    { "sure", "конечно", "그럼요" }, { "of course", "конечно", "물론이죠" }, { "maybe", "может быть", "아마도요" },
    { "i don't know", "не знаю", "모르겠어요" }, { "idk", "не знаю", "모르겠어요" }, { "i understand", "понятно", "알겠습니다" },
    { "i don't understand", "не понимаю", "이해가 안 돼요" }, { "no thanks", "нет, спасибо", "괜찮습니다" }, { "not now", "не сейчас", "지금은 안 돼요" },
    { "i am using a translator", "я пишу через переводчик", "번역기를 쓰고 있어요" }, { "do you speak english", "вы говорите по-английски", "영어 할 줄 아세요" },
    -- groups
    { "inv", "инвайт, пожалуйста", "초대해 주세요" }, { "invite", "инвайт, пожалуйста", "초대해 주세요" }, { "inv me", "пригласите меня", "초대해 주세요" },
    { "invite me", "пригласите меня", "초대해 주세요" }, { "can i join", "можно к вам", "참가해도 되나요" }, { "can i come", "можно с вами", "같이 가도 되나요" },
    { "can you invite me", "можете пригласить", "초대해 주실 수 있나요" }, { "is there still a spot", "ещё есть место", "자리 있나요" },
    { "any spots left", "ещё есть место", "자리 있나요" }, { "still need?", "ещё кто-то нужен", "아직 구하시나요" }, { "still need", "ещё нужны люди", "아직 구합니다" },
    { "still lfm?", "ещё набираете", "아직 구하시나요" }, { "still lfm", "ещё набираем", "아직 구합니다" }, { "last spot", "последнее место", "한 자리 남았어요" },
    { "one more", "ещё один", "한 명 더" }, { "full", "группа собрана", "꽉 찼어요" }, { "group is full", "группа собрана", "파티가 꽉 찼어요" }, { "we are full", "группа собрана", "꽉 찼어요" },
    { "can i join your guild", "можно к вам в гильдию", "길드에 가입할 수 있나요" }, { "ginv", "можно в гильдию", "길드 초대 부탁드려요" },
    { "do you want to join our guild", "хотите к нам в гильдию", "저희 길드에 들어오실래요" }, { "do you want to join", "хотите с нами", "같이 하실래요" },
    { "what level are you", "какой у вас уровень", "레벨이 몇이세요" }, { "what class are you", "какой у вас класс", "직업이 뭐예요" },
    { "what spec are you", "какая у вас специализация", "특성이 뭐예요" }, { "can you tank", "можете танковать", "탱커 가능하세요" },
    { "can you heal", "можете хилить", "힐 가능하세요" }, { "i can tank", "могу танковать", "탱커 가능해요" }, { "i can heal", "могу хилить", "힐 가능해요" },
    { "i will tank", "я танкую", "제가 탱할게요" }, { "i will heal", "я хилю", "제가 힐할게요" }, { "you tank", "вы танкуете", "탱 부탁드려요" }, { "you heal", "вы хилите", "힐 부탁드려요" },
    { "add me", "добавьте в друзья", "친구 추가해 주세요" }, { "whisper me", "пишите в личку", "귓말 주세요" }, { "pst", "пишите в личку", "귓말 주세요" },
    { "who is the raid leader", "кто рейд-лидер", "공대장이 누구예요" },
    -- meeting up
    { "omw", "уже иду", "가는 중이에요" }, { "on my way", "уже иду", "가는 중이에요" }, { "coming", "иду", "가요" }, { "i am here", "я на месте", "도착했어요" },
    { "where are you", "вы где", "어디세요" }, { "where", "где", "어디요" }, { "wait", "подождите", "잠깐만요" }, { "wait for me", "подождите меня", "기다려 주세요" },
    { "one sec", "секунду", "잠시만요" }, { "1 sec", "секунду", "잠시만요" }, { "one moment", "секунду", "잠시만요" }, { "one minute", "минуту", "1분만요" }, { "hold on", "подождите", "잠깐만요" },
    { "summon me", "призовите меня", "소환해 주세요" }, { "can you summon me", "можете меня призвать", "소환해 주실 수 있나요" },
    { "can someone summon me", "кто-нибудь может меня призвать", "누가 소환해 주실 수 있나요" }, { "need summon", "нужен призыв", "소환 부탁드려요" },
    { "click the portal", "кликните портал", "차원문 클릭해 주세요" }, { "click the stone", "кликните камень", "소환석 클릭해 주세요" }, { "follow me", "за мной", "따라오세요" },
    { "let's go", "поехали", "갑시다" }, { "lets go", "поехали", "갑시다" }, { "go", "поехали", "가요" }, { "ready?", "готовы", "준비됐나요" },
    { "ready", "готово", "준비됐어요" }, { "i am ready", "я готов(а)", "준비됐어요" }, { "not ready", "не готов(а)", "아직이에요" }, { "rdy", "готово", "준비됐어요" },
    { "brb", "сейчас вернусь", "금방 올게요" }, { "afk", "афк", "잠수" }, { "back", "я снова тут", "돌아왔어요" }, { "i am back", "я снова тут", "돌아왔어요" },
    { "i have to go", "мне пора", "가 봐야 해요" }, { "gtg", "мне пора", "가 봐야 해요" }, { "are you free", "вы свободны", "시간 있으세요" },
    -- in the dungeon
    { "wait for mana", "ждём ману", "마나 채울게요" }, { "need mana", "ждём ману", "마나 채울게요" }, { "oom", "нет маны", "마나 없어요" }, { "i am oom", "у меня нет маны", "마나 없어요" },
    { "heal me", "похильте меня", "힐 주세요" }, { "heal", "хил", "힐 주세요" }, { "pull", "пулл", "풀링하세요" }, { "pull when ready", "пулл по готовности", "준비되면 풀링하세요" },
    { "don't pull", "не пулльте", "풀링하지 마세요" }, { "stop", "стоп", "멈춰요" }, { "stop dps", "стоп дпс", "딜 중지" }, { "stop attacking", "не бейте", "공격 중지" }, { "run", "бегите", "도망쳐요" },
    { "wipe", "вайп", "전멸" }, { "wipe it", "вайпаемся", "전멸하고 다시 해요" }, { "we wiped", "вайпнулись", "전멸했어요" }, { "don't release", "не отпускайте дух", "무덤으로 가지 마세요" },
    { "do not release", "не отпускайте дух", "무덤으로 가지 마세요" }, { "res me", "ресните меня", "부활해 주세요" }, { "rez me", "ресните меня", "부활해 주세요" }, { "rez", "ресните", "부활해 주세요" }, { "res", "ресните", "부활해 주세요" },
    { "need buffs", "нужны баффы", "버프 부탁드려요" }, { "give me buffs", "дайте баффы", "버프 부탁드려요" }, { "buff me", "баффните меня", "버프 부탁드려요" }, { "can i have water", "можно воды", "물 좀 주시겠어요" },
    { "again", "ещё раз", "다시 해요" }, { "one more run", "ещё один заход", "한 번 더 가요" }, { "skip it", "пропускаем", "넘어가요" }, { "next", "дальше", "다음" }, { "which way", "куда идти", "어느 쪽이에요" },
    { "you have aggro", "агро на вас", "어그로 튀었어요" }, { "watch aggro", "следите за агро", "어그로 조심하세요" }, { "stay behind the boss", "стойте за боссом", "보스 뒤에 서세요" },
    { "move out of the fire", "выйдите из огня", "불에서 나오세요" }, { "let me drink", "дайте попить", "물 좀 마실게요" }, { "let me drink first", "дайте сначала попить", "먼저 물 좀 마실게요" },
    { "i got disconnected", "меня выкинуло", "접속이 끊겼어요" }, { "lag", "лагает", "렉이에요" }, { "i am new", "я новичок", "초보예요" }, { "who has the key", "у кого есть ключ", "열쇠 누가 있어요" },
    -- loot and trade
    { "need", "нид", "필요" }, { "greed", "грид", "차비" }, { "pass", "пас", "패스" }, { "roll", "ролл", "주사위" }, { "can i have it", "можно мне", "제가 가져도 되나요" },
    { "do you need it", "вам нужно", "필요하세요" }, { "i need it", "мне нужно", "필요해요" }, { "i don't need it", "мне не нужно", "필요 없어요" }, { "ms > os", "мейн спек, потом офф спек", "주특성 우선" },
    { "how much", "сколько", "얼마예요" }, { "price", "цена", "가격이요" }, { "too expensive", "слишком дорого", "너무 비싸요" }, { "deal", "по рукам", "거래해요" }, { "sold", "продано", "팔렸어요" },
    { "still available", "ещё есть", "아직 있나요" }, { "is it still available", "ещё есть", "아직 있나요" }, { "trade me", "киньте трейд", "거래 걸어 주세요" }, { "open trade", "киньте трейд", "거래 걸어 주세요" },
    { "can you mail it", "можете по почте", "우편으로 보내 주실 수 있나요" }, { "where do we meet", "где встретимся", "어디서 만날까요" }, { "i have mats", "материалы есть", "재료 있어요" }, { "do you have mats", "материалы есть", "재료 있으세요" },
}

-- WoW words that can fill a pattern below: { English, Russian, Korean }
local TERMS = {
    { "tank", "танк", "탱커" }, { "healer", "хил", "힐러" }, { "dps", "дд", "딜러" }, { "warrior", "воин", "전사" }, { "paladin", "паладин", "성기사" },
    { "hunter", "охотник", "사냥꾼" }, { "rogue", "разбойник", "도적" }, { "priest", "жрец", "사제" }, { "shaman", "шаман", "주술사" }, { "mage", "маг", "마법사" },
    { "warlock", "чернокнижник", "흑마법사" }, { "druid", "друид", "드루이드" }, { "resto druid", "рестор друид", "회드" }, { "feral druid", "ферал друид", "야드" },
    { "holy paladin", "холи паладин", "신기" }, { "ret paladin", "ретри паладин", "징기" }, { "holy priest", "холи жрец", "신사" }, { "shadow priest", "шп", "암사" },
    { "resto shaman", "рестор шаман", "복술" }, { "prot warrior", "прот воин", "방전" }, { "fury warrior", "фури воин", "분전" }, { "enchanter", "зачарователь", "마부사" },
    { "blacksmith", "кузнец", "대장장이" }, { "alchemist", "алхимик", "연금술사" }, { "tailor", "портной", "재봉사" }, { "leatherworker", "кожевник", "가죽세공사" }, { "engineer", "инженер", "기계공학자" },
    { "guild", "гильдия", "길드" }, { "water", "вода", "물" }, { "mats", "материалы", "재료" }, { "black lotus", "Черный лотос", "검은 연꽃" }, { "arcanite bar", "слиток арканита", "아케이나이트 주괴" },
    { "molten core", "Огненные Недра", "화산 심장부" }, { "mc", "Огненные Недра", "화산 심장부" }, { "blackwing lair", "Логово Крыла Тьмы", "검은날개 둥지" }, { "bwl", "Логово Крыла Тьмы", "검은날개 둥지" },
    { "onyxia", "Ониксия", "오닉시아" }, { "ony", "Ониксия", "오닉시아" }, { "naxxramas", "Наксрамас", "낙스라마스" }, { "naxx", "Наксрамас", "낙스라마스" }, { "zul'gurub", "Зул'Гуруб", "줄구룹" }, { "zg", "Зул'Гуруб", "줄구룹" },
    { "karazhan", "Каражан", "카라잔" }, { "scholomance", "Некроситет", "스칼로맨스" }, { "scholo", "Некроситет", "스칼로맨스" }, { "stratholme", "Стратхольм", "스트라솔름" }, { "strat", "Стратхольм", "스트라솔름" },
    { "ubrs", "верх ЧГ", "검은바위 첨탑 상층" }, { "lbrs", "низ ЧГ", "검은바위 첨탑 하층" }, { "brd", "Глубины Черной горы", "검은바위 나락" }, { "scarlet monastery", "Монастырь Алого ордена", "붉은십자군 수도원" },
    { "sm", "Монастырь Алого ордена", "붉은십자군 수도원" }, { "deadmines", "Мертвые копи", "죽음의 폐광" }, { "dire maul", "Забытый Город", "혈투의 전장" }, { "maraudon", "Мародон", "마라우돈" }, { "sunken temple", "Затонувший храм", "가라앉은 사원" },
    { "stormwind", "Штормград", "스톰윈드" }, { "ironforge", "Стальгорн", "아이언포지" }, { "darnassus", "Дарнас", "다르나서스" }, { "orgrimmar", "Оргриммар", "오그리마" }, { "undercity", "Подгород", "언더시티" },
    { "thunder bluff", "Громовой Утес", "썬더 블러프" }, { "booty bay", "Пиратская Бухта", "무법항" }, { "the bank", "банк", "은행" }, { "the mailbox", "почтовый ящик", "우체통" }, { "the entrance", "вход", "입구" },
}

-- %1 is the slot. Russian is worded so that the noun stays in its basic form.
local PATTERNS = {
    { "^i am an? (.+)$", "я %1", "저는 %1입니다" }, { "^i am level (%d+)$", "у меня %1 уровень", "%1레벨이에요" }, { "^level (%d+)$", "%1 уровень", "%1레벨" },
    { "^any (.+) around$", "%1 есть?", "%1 계신가요?" }, { "^any (.+) here$", "%1 есть?", "%1 계신가요?" }, { "^do you need an? (.+)$", "%1 нужен?", "%1 필요하세요?" },
    { "^do you have (.+)$", "есть %1?", "%1 있으세요?" }, { "^how much for (.+)$", "%1 - сколько?", "%1 얼마예요?" }, { "^how much is (.+)$", "%1 - сколько?", "%1 얼마예요?" },
    { "^price for (.+)$", "%1 - какая цена?", "%1 가격이 얼마예요?" }, { "^i will pay (.+)$", "заплачу %1", "%1 드릴게요", "price" }, { "^i can pay (.+)$", "могу заплатить %1", "%1 드릴 수 있어요", "price" },
    
    { "^can you craft (.+)$", "можете сделать %1?", "%1 제작 가능하세요?" }, { "^where is (.+)$", "%1 - где это?", "%1 어디예요?" },
    { "^meet me at (.+)$", "встречаемся тут: %1", "%1에서 만나요" }, { "^meet me in (.+)$", "встречаемся тут: %1", "%1에서 만나요" }, { "^i am in (.+)$", "я тут: %1", "%1에 있어요" }, { "^i am at (.+)$", "я тут: %1", "%1에 있어요" },
    { "^can you port me to (.+)$", "можно портал? (%1)", "%1 차원문 열어 주실 수 있나요?" }, { "^brb (%d+) mins?$", "отойду на %1 мин", "%1분만 다녀올게요" }, { "^brb (%d+) minutes?$", "отойду на %1 мин", "%1분만 다녀올게요" },
    { "^back in (%d+) mins?$", "вернусь через %1 мин", "%1분 후에 올게요" }, { "^back in (%d+) minutes?$", "вернусь через %1 мин", "%1분 후에 올게요" }, { "^i will be there in (%d+) minutes?$", "буду через %1 мин", "%1분 후에 도착해요" },
    { "^(%d+) mins?$", "%1 мин", "%1분" }, { "^(%d+) minutes?$", "%1 мин", "%1분" }, { "^(.+) only$", "только %1", "%1만" }, { "^one more and go$", "ещё один и едем", "한 명 더 오면 출발" },
}

-- Written out for the translator, which does not know chat English.
local WORDS = {
    { "lf%d?m", "looking for people" }, { "lf", "looking for" }, { "lfg", "looking for a group" }, { "wtb", "I am buying" }, { "wts", "I am selling" }, { "wtt", "want to trade" },
    { "pst", "whisper me" }, { "oom", "out of mana" }, { "omw", "on my way" }, { "inv", "invite" }, { "brb", "be right back" }, { "afk", "away" }, { "mats", "materials" }, { "ah", "auction house" },
}

local LANG = {
    ru = { col = 2, money = { g = "г", gold = "г", silver = "с" }, comma = ", ", mark = "?", bang = "!", need = "ищем: ", needEnd = "", place = " (", placeEnd = ")", more = "ещё %1, ",
        sell = "продам: %1", buy = "куплю: %1", each = "/шт" },
    ko = { col = 3, money = { g = "골드", gold = "골드", silver = "실버" }, comma = ", ", mark = "?", bang = "!", need = "", needEnd = " 구합니다", place = " (", placeEnd = ")", more = "%1명 더: ",
        sell = "%1 팝니다", buy = "%1 삽니다", each = "/개" },
}

for _, l in pairs(LANG) do
    l.phrases, l.terms, l.patterns = {}, {}, {}
    for _, r in ipairs(LINES) do l.phrases[r[1]] = r[l.col] end
    for _, r in ipairs(TERMS) do l.terms[r[1]] = r[l.col] end
    for _, r in ipairs(PATTERNS) do
        -- the question is asked by the pattern itself
        table.insert(l.patterns, { r[1], (string.gsub(r[l.col], "%?$", "")), r[4], string.find(r[l.col], "%?$") ~= nil })
    end
end

local ROLE = { tank = "tank", tanks = "tank", healer = "healer", healers = "healer", heal = "healer", heals = "healer", dps = "dps", dd = "dps" }
for _, class in ipairs({ "warrior", "paladin", "hunter", "rogue", "priest", "shaman", "mage", "warlock", "druid" }) do
    ROLE[class], ROLE[class .. "s"] = class, class
end
local FILLER = { a = true, an = true, ["and"] = true, more = true, ["or"] = true }

-- "wts arcanite bar 20g each". The translator turned selling into buying, so
-- this never goes to the server; an unknown item keeps its English name.
local TRADE = { wts = "sell", selling = "sell", ["i am selling"] = "sell", wtb = "buy", buying = "buy", ["i am buying"] = "buy", ["i want to buy"] = "buy", ["i want to sell"] = "sell" }
local function trade(clause, l)
    local kind, item
    for lead, what in pairs(TRADE) do
        if string.sub(clause, 1, string.len(lead) + 1) == lead .. " " then
            kind, item = what, string.sub(clause, string.len(lead) + 2)
        end
    end
    if not kind then return nil end
    local price, each = "", ""
    local s, _, amount, unit, rest = string.find(item, " (%d[%d\2]*)%s?(%a+)(.*)$")
    if s and l.money[unit] and (rest == "" or rest == " each" or rest == " ea") then
        price = " " .. amount .. l.money[unit] .. (rest ~= "" and l.each or "")
        item = string.gsub(string.sub(item, 1, s - 1), " for$", "")
    end
    local _, spaces = string.gsub(item, " ", " ")
    if item == "" or spaces > 4 then return nil end
    item = l.terms[item] or string.gsub(item, "\1(%d+)\1", " http://ph.wt/%1 ")
    return (string.gsub(l[kind], "%%1", function() return item .. price end))
end

-- "lf1m healer for molten core", "need 2 dps": nil unless every word is understood
local function advert(clause, l)
    local offer = trade(clause, l)
    if offer then return offer end
    local text = clause
    local _, e, count = string.find(text, "^lf(%d*)m? ")
    if not e then _, e = string.find(text, "^we need ") end
    if not e then _, e = string.find(text, "^need ") end
    if not e then _, e = string.find(text, "^looking for ") end
    if not e then return nil end
    text = string.sub(text, e + 1)
    local place = nil
    local s, pe = string.find(text, " for ", 1, true)
    if not s then s, pe = string.find(text, " in ", 1, true) end
    if s then
        place = l.terms[string.sub(text, pe + 1)]
        if not place then return nil end
        text = string.sub(text, 1, s - 1)
    end
    local list, number = {}, nil
    for word in string.gfind(string.gsub(text, "[/&%+]", " "), "%S+") do
        if string.find(word, "^%d+$") then number = word
        elseif ROLE[word] then
            table.insert(list, (number and number .. " " or "") .. l.terms[ROLE[word]])
            number = nil
        elseif not FILLER[word] then return nil end
    end
    if table.getn(list) == 0 or number then return nil end
    local lead = count and count ~= "" and (string.gsub(l.more, "%%1", count)) or ""
    return lead .. l.need .. table.concat(list, ", ") .. l.needEnd .. (place and l.place .. place .. l.placeEnd or "")
end

-- What WoWTranslate_OutPhrases.lua needs to know about a language, or nil.
function WoWTranslate_OutLanguage(code)
    local l = LANG[code]
    if l then l.advert = advert end
    return l
end

-- Chat English written out, for the lines the server has to translate.
function WoWTranslate_OutPlainEnglish(text)
    text = " " .. text .. " "
    for i = 1, table.getn(WORDS) do
        local from = string.gsub(WORDS[i][1], "%a", function(c) return "[" .. string.upper(c) .. c .. "]" end)
        -- "%d" is a pattern class, not a letter
        from = string.gsub(from, "%%%[Dd%]", "%%d")
        text = string.gsub(text, "([^%w'/])" .. from .. "([^%w'/])", "%1" .. WORDS[i][2] .. "%2")
    end
    text = string.gsub(text, "(%d)[Gg]([^%w])", "%1 gold%2")
    text = string.gsub(text, "^ ", "")
    return (string.gsub(text, " $", ""))
end
