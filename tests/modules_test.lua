dofile("tests/load.lua")

local failures, total = 0, 0
local function eq(name, got, want)
    total = total + 1
    if got ~= want then
        failures = failures + 1
        print("FAIL " .. name .. "\n   got:  " .. tostring(got) .. "\n   want: " .. tostring(want))
    end
end

-- ------------------------------------------------------------------ Fixes
local F = WoWTranslate_Fixes
eq("fix ola", F.Lookup("Ola"), "Hello")
eq("fix lower", F.Lookup("ola"), "hello")
eq("fix stretched", F.Lookup("buenos diasss"), "good morning")
eq("fix accent", F.Lookup("Olá!"), "Hello")
eq("fix punctuation", F.Lookup("...salut!!"), "hi")
eq("fix czesc", F.Lookup("cześć"), "hi")
eq("fix tschuss", F.Lookup("Tschüss"), "Bye")
eq("fix unknown", F.Lookup("hello there my friend"), nil)
eq("laughter ja", F.Lookup("jajaja"), "haha")
eq("laughter Ja caps", F.Lookup("Jajajaja"), "Haha")
eq("laughter je", F.Lookup("jejeje"), "haha")
eq("laughter kkk", F.Lookup("kkkk"), "lol")
eq("laughter long k", F.Lookup("kkkkkkkkkkk"), "lol")
eq("laughter not 2 chars", F.Lookup("ja"), nil)
eq("laughter jaja no", F.Lookup("jaja no"), "haha no")
eq("lone word", F.IsLoneWord("Yayyy"), true)
eq("lone word punct", F.IsLoneWord("Hodor!!"), true)
eq("two words", F.IsLoneWord("hi there"), false)
eq("lone word non ascii", F.IsLoneWord("你好"), false)
eq("emoji codes", F.OnlyEmojiCodes(":sob::sob::joy:"), true)
eq("emoji + text", F.OnlyEmojiCodes(":sob: hola"), false)
eq("emoji chinese", F.OnlyEmojiCodes(":sob:你好"), false)
eq("tag zh", F.StripTranslatorTag("[由WoWTranslate翻译] 你好"), "你好")
eq("tag en", F.StripTranslatorTag("[Translated by WoWTranslate] 你好"), "你好")
eq("tag none", F.StripTranslatorTag("你好"), "你好")
eq("skip prefix", F.HasSkipPrefix("BoW-EPGP: (no bids, no DE)"), true)
eq("skip prefix no", F.HasSkipPrefix("hello"), false)
-- user entries
WoWTranslateDB.fixes = nil
F.Set("青云蔽月", "!skip")
eq("user skip", F.IsSkipped("青云蔽月"), true)
eq("user skip lookup", F.Lookup("青云蔽月"), nil)
F.Set("hola chicos", "hey guys!")
eq("user override", F.Lookup("Hola chicos"), "Hey guys!")
eq("remove", F.Remove("hola chicos"), true)
eq("after remove", F.Lookup("hola chicos"), "hey guys")
eq("count user", F.CountUser(), 1)

-- ------------------------------------------------------------------ Slang
local S = WoWTranslate_Slang
eq("slang gg wp", S.OnlyChatSlang("gg wp"), true)
eq("slang lfg tank", S.OnlyChatSlang("LFG tank"), true)
eq("slang numbers", S.OnlyChatSlang("wtb mats 20"), true)
eq("slang hellooo", S.OnlyChatSlang("hellooooo"), true)
eq("slang spanish", S.OnlyChatSlang("hola chicos"), false)
eq("slang non-ascii", S.OnlyChatSlang("gg 你好"), false)
eq("english sunken", S.LooksPlainEnglish("If u need help in sunken temple inv"), true)
eq("english wasnt", S.LooksPlainEnglish("it wasnt even on alt"), true)
eq("english bg pet", S.LooksPlainEnglish("can enemies in BG see my pet?"), true)
eq("english spanish", S.LooksPlainEnglish("hola a todos buenas noches"), false)
eq("english french", S.LooksPlainEnglish("omlette au fromage"), false)
eq("english german", S.LooksPlainEnglish("ich habe keine zeit heute"), false)
eq("bare word", S.IsBareChatWord("hi!"), true)
eq("bare word squeeze", S.IsBareChatWord("-ggg-"), true)
eq("bare word no", S.IsBareChatWord("hola"), false)

-- ------------------------------------------------------------------ Names
local N = WoWTranslate_Names
local p, ph, c = N.Protect("anyone for gilneas tonight?")
eq("names protected", p, "anyone for  http://tm.wt/1  tonight?")
eq("names count", c, 1)
eq("names restore", N.Restore("who wants to go to http://tm.wt/1 tonight?", ph), "who wants to go to Gilneas tonight?")
eq("names restore mangled space", N.Restore("who for http: //tm.wt/1 ?", ph), "who for Gilneas?")
eq("names restore lost", N.Restore("who wants to go tonight?", ph), nil)
local p2, ph2 = N.Protect("Ventormenta y Forjaz")
eq("alias stormwind", N.Restore(p2, ph2), "Stormwind y Ironforge")
local p3 = N.Protect("the molten core, MC and mc")
eq("names whole word only", N.Protect("smart sm"), "smart  http://tm.wt/1 ")
local nn = N.Protect("nothing here")
eq("names none", nn, "nothing here")
local p4, ph4 = N.Protect("去Stormwind吧")
eq("names next to chinese", N.Restore(p4, ph4), "去 Stormwind 吧")
local p5, ph5 = N.Protect("Stormwind and Stormwind again")
eq("names repeated", N.Restore(p5, ph5), "Stormwind and Stormwind again")
local p6, ph6 = N.Protect("Dire Maul East and Dire Maul")
eq("names longest first", N.Restore(p6, ph6), "Dire Maul East and Dire Maul")

-- --------------------------------------------------------------- Glossary
local function prep(t) return WoWTranslate_GlossaryPrepare(t) end
eq("looks chinese mixed", WoWTranslate_GlossaryLooksChinese("MC开团"), true)
eq("looks chinese latin only", WoWTranslate_GlossaryLooksChinese("MC raid"), false)
eq("looks chinese 2", WoWTranslate_GlossaryLooksChinese("熔火之心开团"), true)
eq("looks japanese", WoWTranslate_GlossaryLooksChinese("こんにちは漢字"), false)
eq("looks korean", WoWTranslate_GlossaryLooksChinese("안녕하세요 汉字"), false)
eq("exact", (WoWTranslate_CheckGlossaryExact("熔火之心")), "Molten Core")
eq("exact trims", (WoWTranslate_CheckGlossaryExact("  熔火之心 ")), "Molten Core")
eq("exact miss", (WoWTranslate_CheckGlossaryExact("今天天气不错")), nil)

local r = prep("熔火之心")
eq("only term done", r and r.done and r.text, "Molten Core")
r = prep("今天天气不错")
eq("no term", r, nil)
r = prep("MC 熔火之心了吧")
eq("filler dropped", r and r.done and r.text, "Molten Core, Molten Core")
r = prep("熔火之心，黑翼之巢。")
eq("punct between terms", r and r.done and r.text, "Molten Core, Blackwing Lair.")
r = prep("今晚熔火之心开团")
eq("needs translator", r and (not r.done), true)
eq("token text has token", r and string.find(r.tokenText, "http://gl.wt/1", 1, true) ~= nil, true)
eq("terms", r and r.terms[1], "Molten Core")
eq("term count", table.getn(r.terms), 2)
local resolved = WoWTranslate_GlossaryResolve("Tonight http://gl.wt/1 http://gl.wt/2", r.terms)
eq("resolve", resolved, "Tonight " .. r.terms[1] .. " " .. r.terms[2])
eq("resolve mangled", WoWTranslate_GlossaryResolve("Tonight http: // gl . wt / 1 https://GL.WT/2", r.terms), "Tonight " .. r.terms[1] .. " " .. r.terms[2])
eq("resolve lost one", WoWTranslate_GlossaryResolve("Tonight http://gl.wt/1", r.terms), nil)
-- ASCII keys only as whole words
r = prep("smartx 熔火之心")
local all = {}
for _, s in ipairs(WoWTranslate_GlossarySplit("smartx 熔火之心")) do table.insert(all, s.kind .. ":" .. s.text) end
eq("ascii whole word", table.concat(all, "|"), "raw:smartx |term:Molten Core")
-- placeholders from item links are untouched
local segs = WoWTranslate_GlossarySplit("http://ph.wt/1 熔火之心")
eq("placeholder raw", segs[1].kind .. segs[1].text, "rawhttp://ph.wt/1 ")
-- single-character entries are not used inside longer text
eq("single char entry exists", WoWTranslateGlossary["金"] ~= nil, true)
local s2 = WoWTranslate_GlossarySplit("金")
eq("single char ignored in split", s2[1] and s2[1].kind, "raw")
-- lone 收 = WTB
local s3 = WoWTranslate_GlossarySplit("收奥金锭")
local kinds = {}
for _, s in ipairs(s3) do table.insert(kinds, s.kind .. ":" .. s.text) end
eq("lone shou", s3[1] and s3[1].text, "WTB")
local s4 = WoWTranslate_GlossarySplit("收到")
eq("shou + dao is not WTB", s4[1] and s4[1].text ~= "WTB", true)
-- Join / Tidy
eq("join spaces words", WoWTranslate_GlossaryJoin({ "Molten Core", "time" }), "Molten Core time")
eq("join no space before punct", WoWTranslate_GlossaryJoin({ "Molten Core", "?" }), "Molten Core?")
eq("tidy", WoWTranslate_GlossaryTidy("a  b ,  c ?"), "a b, c?")

print(string.format("%d checks, %d failed", total, failures))
if failures > 0 then os.exit(1) end
