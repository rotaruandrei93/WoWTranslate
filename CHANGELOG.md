# Changelog

New versions are released from here: see `.github/workflows/release.yml`.

## 3.6
- **A much better model for Chinese chat**, when the server has it. The addon now sends the whole sentence together with the game words it knows, and the model Hy-MT3 writes the English: 我还差两千经验就升级了 is "I just need two thousand XP to level up", not "2,000 years of experience, and I'm up". If the model is off, LibreTranslate translates as before.
- Lines translated while the model was off are translated again once it is back.
- The program for the server is in `server/`, with a guide.
- The DLL did not change.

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
