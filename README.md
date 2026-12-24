<p align="center">
  <a href="https://github.com/rotaruandrei93/WoWTranslate/releases/latest"><img src="docs/images/hero.png" alt="WoWTranslate: the same chat window without and with the addon. Chinese raid adverts, guild chat and whispers become English." width="100%"></a>
</p>

<h1 align="center">WoWTranslate</h1>
<h3 align="center">Join the raid. Answer the whisper. Even when it is in Chinese.</h3>
<p align="center">A free chat translator for World of Warcraft 1.12 and Turtle WoW, made for the way players really write.</p>

<p align="center">
  <a href="https://github.com/rotaruandrei93/WoWTranslate/releases/latest"><img src="https://img.shields.io/github/v/release/rotaruandrei93/WoWTranslate?label=Download&style=for-the-badge&color=d4a017" alt="Download the latest version"></a>
  <img src="https://img.shields.io/badge/WoW-1.12%20Vanilla-8b5a2b?style=for-the-badge" alt="For WoW 1.12">
  <img src="https://img.shields.io/badge/Account%20or%20key-not%20needed-3c8d5a?style=for-the-badge" alt="No account or key needed">
</p>

<p align="center">
  <a href="#install-in-4-steps">Install</a> &nbsp;•&nbsp; <a href="#using-it">Using it</a> &nbsp;•&nbsp; <a href="#what-is-sent-where">Privacy</a> &nbsp;•&nbsp; <a href="#troubleshooting">Help</a> &nbsp;•&nbsp; <a href="CHANGELOG.md">What's new</a>
</p>

## Why you will like it

| | |
|---|---|
| 💬 **Chat in English, as it arrives** | Chinese, Japanese, Korean and Russian. Spanish, German, French and others if you switch them on. Item links keep working. |
| ⚔️ **It knows the game** | About 4,000 WoW terms and 6,000 item names are built in: raids, bosses, classes, loot rules, enchants. |
| ⚡ **Often instant** | Adverts and common phrases are translated inside the addon, without asking a server. |
| ✍️ **You can answer** | Type English; the others read Chinese, Russian or Korean. |
| 🎓 **You can teach it** | Click a bad translation, write a better one, and it is used from then on. |
| 🎨 **It fits your chat** | Replace the original line or add one below it, pick the tag and colours, choose the channels. |

## Made for raid adverts

Ordinary translators turn a raid advert into nonsense. WoWTranslate knows the shorthand.

<p align="center">
  <img src="docs/images/advert.png" alt="A Chinese raid advert taken apart: forming group, soft reserve, full consumables, whisper spec, roles needed" width="90%">
</p>

## Talk back

Write as you always do. Your line is translated before it is sent. This is off until you turn on *Outgoing Chat*.

<p align="center">
  <img src="docs/images/reply.png" alt="You type: can you summon me please. The other player reads it in Chinese." width="90%">
</p>

## Trade and names too

Enchant price lists come out as stats and gold. Player names can be translated, or shown as they are pronounced.

<p align="center">
  <img src="docs/images/prices.png" alt="An enchanter's price list in English, and a player tooltip with the name as it is pronounced" width="90%">
</p>

## Install in 4 steps

1. **Download** the latest `WoWTranslate-vX.Y.Z.zip` from the **[Releases page](https://github.com/rotaruandrei93/WoWTranslate/releases/latest)**, *not* "Source code".
2. **Close the game and unzip** it into your WoW folder, the one with `WoW.exe`. You get `WoWTranslate.dll` next to `WoW.exe` and the addon in `Interface/AddOns/WoWTranslate`.
3. **Add the line** `WoWTranslate.dll` to `dlls.txt` in the same folder (only once) and start the game with [VanillaFixes](https://github.com/hannesmann/vanillafixes).
4. **Choose your chats**: type `/wt show`, open *Channels* and tick Guild, Party, Raid and "World and other channels" under *Incoming*. At first only say, yell and whispers are translated.

> [!TIP]
> **Updating?** Unzip over the old version, with the game closed. Your settings and corrections stay. If you come from 3.5.2 or older, delete the folder `Interface/AddOns/WoWTranslate` first: the files have moved into folders, and the old ones would be left over (harmless, but clutter).

> [!WARNING]
> Use only the `WoWTranslate.dll` from the same zip. The DLL of version 2 and those of other forks do not work with this addon.

## Using it

Type `/wt show` or right-click the minimap button. Changes apply at once.

<p align="center">
  <img src="docs/images/recent.png" alt="The Recent Lines page: what they wrote, what you saw, and a box for a better translation" width="85%">
</p>

| Page | What it is for |
|---|---|
| Incoming, Outgoing | Which languages are translated, and into which one |
| Channels | Which chats are translated, with rules for World and other channels |
| Chat Lines | Replace the original line, or add the translation below it; colours |
| Names | Player names, guild names, nameplates (only the names in tooltips are on at first) |
| Recent Lines, My Words | Correct translations and add your own words |
| Status | Is the server reachable? With a test button |

<details>
<summary><b>More pictures of the settings</b></summary>
<br>
<p align="center">
  <img src="docs/images/channels.png" alt="The Channels page" width="49%">
  <img src="docs/images/look.png" alt="The Chat Lines page with its preview" width="49%">
  <img src="docs/images/outgoing.png" alt="The Outgoing page" width="49%">
</p>
</details>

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

The addon translates what it can by itself. The rest of the text goes to one LibreTranslate server, `http://andrew.home.ro:5000`, over **plain HTTP (not encrypted)**. There is no other service and no fallback, and the server cannot be changed in the game. Do not translate anything private.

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
- `sh tests/run.sh` runs all tests (Lua 5.1; the game itself uses 5.0). `sh tools/package.sh` builds the zip. `dll/build.sh` builds the DLL with MinGW-w64.
- The README pictures are drawn by `docs/mockups/render.js`.
- **Folders**: `Core` (translation and chat), `Data` (word lists), `UI` (settings window, minimap button, tooltips), `dll` (source of the DLL), `docs`, `tests`, `tools`. The game loads the files in the order of `WoWTranslate.toc`.
- **Words** (in `Data`): Chinese to English in `WoWTranslate_GlossaryFixes.lua`, English to Chinese in `WoWTranslate_OutPhrases.lua` (whole lines) and `WoWTranslate_OutGlossary.lua` (terms), English to Russian and Korean in `WoWTranslate_OutPhrases_Langs.lua`, player names and whole lines in `WoWTranslate_SharedDict.lua`. Numbers and times are in `Core/WoWTranslate_Numbers.lua`. When these change, raise `LISTS_VERSION` in `Core/WoWTranslate.lua`, so that saved answers are looked up again.
- **Generated, do not edit**: `WoWTranslate_GlossaryData.lua`, `WoWTranslate_Names*.lua` and `WoWTranslate_Fixes*.lua` (`tools/sync_from_wrynnpost.py`, from the wrynnpost Discord bot), `WoWTranslate_Pinyin.data.lua` (`tools/make_pinyin.py`).
- **For other addons**: `WoWTranslate_ResolveOrQueue`, `WoWTranslate_LookupSync`, `WoWTranslate_PrepareOutgoing`.

</details>

<p align="center">
  <a href="https://github.com/rotaruandrei93/WoWTranslate/releases/latest"><b>⬇ Download WoWTranslate</b></a><br>
  <sub>Does it help you? A ⭐ on this page helps other players find it.<br>
  The pictures are mockups drawn from the addon's own code and output, not taken in the game: small details differ. The players in them are invented.</sub>
</p>

## Credits and licence

See [`LICENSE`](LICENSE). Contains code and data from [sanjaygbhat/wow-translate](https://github.com/sanjaygbhat/wow-translate) (MIT) and its fork [mycoursehqazsedc00-boop/WoWTranslate](https://github.com/mycoursehqazsedc00-boop/WoWTranslate). The DLL uses [MinHook](https://github.com/TsudaKageyu/minhook) (licence in `dll/minhook/`). Pronunciations come from [pypinyin](https://github.com/mozillazg/python-pinyin) (MIT, `Data/LICENSE-pypinyin.txt`).
