# Changelog

New versions are released from here: see `.github/workflows/release.yml`.

## 3.5.3
- **Tidier addon folder.** The files are now in `Core`, `Data` and `UI`; translations and settings are unchanged. When updating, delete the old `Interface/AddOns/WoWTranslate` folder first, or its old files are left over (harmless). Settings are saved elsewhere and stay.

## 3.5.2
- **Lines with an item link no longer come out empty.** When the server gave back only the link, the addon showed "<[Unadorned Filo]>"; now the text around the link is translated on its own.
- **Lines written in both languages** ("7 秒后下一个恐惧 (Next Fear in 7 Secs)", from boss addons) show their own English.
- **Adverts**: guild adverts of daytime raids, 许克印 is "SR Mark of C'Thun", 药剂齐全 is "full consumables", 来SM is "LF Shaman", 打黑上 is "for UBRS", 许愿+4 is a short "SR +4".
- **Messages**: experience gained and the lines of trade addons.
- Over 60 more player names corrected.

## 3.5.1
- **Over 100 player names corrected** ("Suneo Who Beats Up Gian", not "Fat Tiger's little man"). Names decorated with 丿, 乄 or 乂 are recognized, and more answers that are sentences instead of names are replaced by the pronunciation.
- **Quest messages**: "Quest accepted: Metzen the Reindeer", "Quest progress: Gingerbread Cookie: 4/5", and the Winter Veil quests by their real names.
- **Price lists**: 10暗炕 is "+10 Shadow Resist" (it was "10 shape"), 2格挡 is "+2% block", +1急速 no longer has two plus signs.
- Onyxia adverts: 包不过4 is "max 4 SR on the bag", 来奶=2 is "LF Healer (need 2)".

## 3.5
- **You can write to Russian and Korean players.** About 200 everyday lines, group adverts and buying and selling lines are ready-made in both languages, and the rest goes to the server in plain English. Before, Korean "hi" came out as "fat bear".
- **Long messages piece by piece.** The parts of a line the addon knows are translated by the addon, and only the unknown part between them goes to the server.
- **Incoming Chinese was checked against LibreTranslate's own model.** About 190 set phrases were added ("我被控了" is "I'm crowd-controlled", not "I'm being charged"), everyday words no longer break up sentences, and numbers inside a sentence survive ("level 35" came back as "Love 35").
- "差奶和T" is "need healer, tank", "5金一组" is "5g per stack", "我四十二级" is "I'm level 42".

## 3.4
- **Your messages read better in Chinese.** About 300 everyday lines ("inv pls", "omw", "can you summon me"), common sentences ("how much for [item]", "I am a resto druid") and simple adverts are sent the way Chinese players write them, without asking the server. Prices are protected: the translator turned "I will pay 50g" into fifty thousand. Wrong terms were removed, and a term is never replaced inside another word any more.
- **Numbers, times and group places**: 两千五 is 2500, 缺一个坦两个奶 is "need 1 tank, 2 healers", 每周三 is "every Wednesday", 今晚八点半 is "tonight 8:30 pm", 一个半小时 is "1.5 hours".
- **Names by sound**: a name with no sensible translation is shown as it is pronounced (萱萱 is "Xuanxuan"). The tooltip shows both, "Bench (Bandeng)".
- Settings of the old translation services (Azure, Google, OpenAI) are removed from your saved file.
- New README.

## 3.3.2
- **New DLL, LibreTranslate only.** No Azure, Google or OpenAI, no API keys, no settings file, no log file. Its source is in `dll/`. Replace the DLL of version 2 with it.
- **New settings window** (`/wt show`), with rules per channel.
- **Better translations**: a much larger word list, enchant price lists, crafter requests, raid adverts and evening times, item names, corrected player names.
- **Teach it**: `/wt recent`, then `/wt fix <number> <English>`.
- Fewer requests to the server: identical lines share one, and known phrases need none.

## 2.3
- See the [release page](https://github.com/rotaruandrei93/WoWTranslate/releases/tag/v2.3).
