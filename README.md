<p align="center">
  <a href="https://github.com/rotaruandrei93/WoWTranslate/releases/latest"><img src="https://img.shields.io/github/v/release/rotaruandrei93/WoWTranslate?label=Download&style=for-the-badge&color=d4a017" alt="Download the latest version"></a>
  <img src="https://img.shields.io/badge/WoW-1.12%20Vanilla-8b5a2b?style=for-the-badge" alt="For WoW 1.12">
</p>

<h1 align="center">WoWTranslate</h1>
<h3 align="center">Read and write Chinese chat in World of Warcraft 1.12, without leaving the game.</h3>

<p align="center">
  <img src="docs/images/recent.png" alt="The Recent Lines page: what they wrote, what you saw" width="85%">
</p>
<p align="center"><sub>The pictures here are drawn from the addon's window code, not taken in the game: small details differ.</sub></p>

## In 10 seconds

- **Foreign chat becomes English** as it arrives: Chinese, Japanese, Korean and Russian. Item links keep working.
- **It knows the game.** Thousands of Chinese WoW terms, item names, boss names, group adverts, enchant price lists, times and prices.
- **You can answer.** Type English, and Chinese, Russian or Korean players read their own language (off until you turn it on).
- **You can teach it.** Click a bad translation and write a better one.
- **Nothing to set up.** No account, no key, no server of your own.

## Install in 3 steps

1. **Download** the latest `WoWTranslate-vX.Y.Z.zip` from the **[Releases page](https://github.com/rotaruandrei93/WoWTranslate/releases/latest)**, *not* "Source code".
2. **Close the game and unzip** it into your WoW folder, the one with `WoW.exe`. You get `WoWTranslate.dll` next to `WoW.exe` and the addon in `Interface/AddOns/WoWTranslate`.
3. **Add the line** `WoWTranslate.dll` to `dlls.txt` in the same folder (only once) and start the game with [VanillaFixes](https://github.com/hannesmann/vanillafixes).

> [!TIP]
> **Updating?** Unzip over the old version, with the game closed. Your settings and corrections stay.

> [!WARNING]
> Use only the `WoWTranslate.dll` from the same zip. The DLL of version 2 and those of other forks do not work with this addon.

## Using it

Type `/wt show` or right-click the minimap button. Changes apply at once.

| Page | What it is for |
|---|---|
| Incoming, Outgoing | Which chats are translated, and from or to which language |
| Channels | Rules for World and other custom channels |
| Chat Lines | Replace the original line, or add the translation below it; colours |
| Names | Player names, guild names, nameplates (all off by default) |
| Recent Lines, My Words | Correct translations and add your own words |
| Status | Is the server reachable? With a test button |

<p align="center">
  <img src="docs/images/look.png" alt="The Chat Lines page with its preview" width="49%">
  <img src="docs/images/outgoing.png" alt="The Outgoing page" width="49%">
</p>

Handy commands:

| Command | |
|---|---|
| `/wt recent`, then `/wt fix 3 let's go` | Correct line 3 of the recent lines |
| `/wt fix hola chicos = hey guys` | Always translate a phrase this way (`/wt unfix` removes it) |
| `/wt skip SomeName` | Never translate this |
| `/wt auto on` | Also translate Spanish, German and other languages |
| `/wt replace off` | Keep the original line, add the translation below |

**Names**: Shift+right-click a name in chat to translate it. A name with no sensible translation is shown as it is pronounced: 萱萱 is "Xuanxuan".

## What is sent where

The addon translates what it can by itself. The rest of the text goes to one server, `http://andrew.home.ro:5000`, over **plain HTTP (not encrypted)**. It runs LibreTranslate and, for Chinese chat, the model Hy-MT3 when that is switched on. No other service is used, and the server cannot be changed in the game. Do not translate anything private.

The DLL sends text only to the address the addon gives it. It has no keys, no settings file and no log file. Its source is in [`dll/`](dll).

## Troubleshooting

**Nothing is translated**
1. `/wt show`: is *Incoming Chat* on, and is that chat ticked under *Incoming* or *Channels*?
2. Open *Status* and press *Test the Server*. "No answer" or "Paused" means the server cannot be reached right now: you see the original lines, and the addon tries again by itself.

**"DLL not loaded"**
- `WoWTranslate.dll` must be next to `WoW.exe`, not in the AddOns folder.
- `dlls.txt` must have the line `WoWTranslate.dll`, and the game must be started with VanillaFixes.
- Some virus scanners remove unknown DLLs: look in the quarantine.

**Something else?** [Open an issue](https://github.com/rotaruandrei93/WoWTranslate/issues) with the version (`/wt show`, top left), the original line and what you saw.

<details>
<summary><b>For developers</b></summary>

- Work happens on `dev`. A push to `main`, or *Run workflow* on the Release action, tests, tags and publishes the version in `WoWTranslate.toc`; it needs a section in `CHANGELOG.md`.
- `sh tests/run.sh` runs all tests (Lua 5.1; the game itself uses 5.0). `sh scripts/package.sh` builds the zip. `dll/build.sh` builds the DLL with MinGW-w64.
- **Server**: `server/` has the program that puts Hy-MT3 in front of LibreTranslate, and how to set it up.
- **Words**: Chinese to English in `WoWTranslate_GlossaryFixes.lua`, English to Chinese in `WoWTranslate_OutPhrases.lua` (whole lines) and `WoWTranslate_OutGlossary.lua` (terms), English to Russian and Korean in `WoWTranslate_OutPhrases_Langs.lua`, player names and whole lines in `WoWTranslate_SharedDict.lua`. Numbers and times are in `WoWTranslate_Numbers.lua`. When these change, raise `LISTS_VERSION` in `WoWTranslate.lua`, so that saved answers are looked up again.
- **Generated, do not edit**: `WoWTranslate_GlossaryData.lua`, `WoWTranslate_Names*.lua` and `WoWTranslate_Fixes*.lua` (`tools/sync_from_wrynnpost.py`, from the wrynnpost Discord bot), `WoWTranslate_Pinyin.data.lua` (`tools/make_pinyin.py`).
- **For other addons**: `WoWTranslate_ResolveOrQueue`, `WoWTranslate_LookupSync`, `WoWTranslate_PrepareOutgoing`.

</details>

## Credits and licence

See [`LICENSE`](LICENSE). Contains code and data from [sanjaygbhat/wow-translate](https://github.com/sanjaygbhat/wow-translate) (MIT) and its fork [mycoursehqazsedc00-boop/WoWTranslate](https://github.com/mycoursehqazsedc00-boop/WoWTranslate). The DLL uses [MinHook](https://github.com/TsudaKageyu/minhook) (licence in `dll/minhook/`). Pronunciations come from [pypinyin](https://github.com/mozillazg/python-pinyin) (MIT, `LICENSE-pypinyin.txt`).
