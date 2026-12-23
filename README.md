# Fixed server build

This build only talks to `http://andrew.home.ro:5000/translate` (LibreTranslate, plain HTTP).
The server cannot be changed in game: the provider and key commands are disabled and there is no fallback.
It needs the `WoWTranslate.dll` shipped with it. That DLL only speaks LibreTranslate: no Azure, Google or OpenAI, no API keys, no settings file and no log file. It sends chat text to the address the addon gives it and nowhere else.
Its source is in `dll/`; `dll/build.sh` builds it with MinGW-w64. It uses [MinHook](https://github.com/TsudaKageyu/minhook) (licence in `dll/minhook/`).

# WoWTranslate

**WoWTranslate** is a lightweight World of Warcraft addon that provides automatic chat translation directly inside the game.

It is designed to make communication easier in multilingual guilds, parties, and communities by translating chat messages without requiring users to manually copy and paste text into an external translator.

## Features

* 🌐 Automatic chat translation
* 💬 Translate supported in-game chat messages
* ⚡ Lightweight and unobtrusive
* 🔄 Translation directly within the WoW chat interface
* 🧩 Simple installation
* 🚫 No self-hosted server required
* 🔌 Uses a native DLL to communicate with the translation service

## Installation

1. Download the latest `WoWTranslate-vX.Y.Z.zip` from the [Releases page](https://github.com/rotaruandrei93/WoWTranslate/releases/latest), *not* "Source code".
2. Close the game and unzip it into your WoW folder, the one with `WoW.exe`. You get `WoWTranslate.dll` next to `WoW.exe` and the addon in `Interface/AddOns/WoWTranslate`.
3. Add the line `WoWTranslate.dll` to `dlls.txt` in the same folder (needed once) and start the game with [VanillaFixes](https://github.com/hannesmann/vanillafixes).

## New in 3.0

Merged from the WoWTranslate fork by belthazor / WoWTranslateTeam, still on the fixed server above:

- **More languages at once**: Chinese, Japanese, Korean and Russian are recognised by their script (tick them in `/wt show`). Korean and Spanish have their own glossaries.
- **700+ more Chinese terms and 5,800 item names**; your own glossary entries win where both have one. Party shorthand such as `38=2`, `XY+1` and `10人` is understood.
- **English item names in links**, including items your client has not seen yet.
- **Two display modes** (`/wt replace on|off`): replace the original line, or add the translation below it.
- **Corrected translations (3.2, 3.3)**: terms, prices, enchants, evening times and raid adverts fixed from real World chat. Add your own to `WoWTranslate_GlossaryFixes.lua` (words) or `WoWTranslate_SharedDict.lua` (whole lines and names).
- **New settings window (3.1)** in the look of BoW-EPGP: `/wt show`, or right-click the minimap button. Changes apply at once. It has a live chat preview, a list of recent lines you can correct with a click, your own words, and a server test.
- **Rules per channel** (`/wt chan`), including world and custom channels.
- **Corrections**: `/wt recent`, then `/wt fix <number> <English>`; `/wt dict` lists them.
- **Optional, off by default**: translation of sender names, guild names, nameplates and the group finder.
- **Fewer requests**: identical messages share one request, bursts are queued, results are cached, and after repeated failures the addon pauses (15 s, up to 2 min) and shows the originals.
- **Outgoing glossary**: WoW terms you type in English are sent with the usual Chinese term.
- **For other addons**: `WoWTranslate_ResolveOrQueue`, `WoWTranslate_LookupSync`, `WoWTranslate_PrepareOutgoing`.

Use only the `WoWTranslate.dll` that belongs to this build. The DLL of the other fork talks to Google and does not work with it.
If the addon cannot set the fixed server in the DLL, it sends nothing.

## Glossary, phrase fixes and auto-detect

These come from the wrynnpost Discord bot, so in-game and Discord translations behave the same.

- **Glossary** (`WoWTranslate_GlossaryData.lua`, 3,200+ Chinese WoW terms): known terms are taken from the glossary and the rest of the sentence goes to the translator.
- **WoW names** (`WoWTranslate_Names*.lua`): zones, dungeons, raids and bosses ("Gilneas", "Ventormenta") are kept out of the translator.
- **Phrase fixes** (`WoWTranslate_Fixes*.lua`): short greetings the translator gets wrong ("Ola", "buenos diasss", "jajaja"). Add your own with `/wt fix hola chicos = hey guys`, remove with `/wt unfix hola chicos`, and `/wt skip SomeName` to never translate a name.
- **Auto-detect** (`/wt auto on`, off by default): also translates non-Chinese foreign chat. Already-English text, chat slang ("gg wp", "lfg tank"), single unknown words and your own messages are left alone. The source language is sent to the provider as `auto`.

The data files are generated from the bot's Scala sources:
`python3 tools/sync_from_wrynnpost.py <folder with the .scala files> .`
Tests (need a Lua 5.0 interpreter, the version WoW 1.12 uses): `lua tests/modules_test.lua`, `lua tests/pipeline_test.lua` and `lua tests/window_test.lua`.

## Requirements

* A compatible **World of Warcraft 1.12.1 / Vanilla-based client**
* The WoWTranslate addon
* `wowtranslate.dll`
* A `dlls.txt` file containing:

```text
wowtranslate.dll
```

## How It Works

WoWTranslate consists of a standard WoW addon combined with a native DLL.

The addon handles the in-game interface and chat integration, while the DLL provides the functionality required to communicate with the translation service.

This approach allows WoWTranslate to provide automatic translation without requiring users to run their own server or additional external software.

## Translation Service

WoWTranslate uses an external translation service to process chat messages.

The translation backend may change between releases depending on availability, API limits, and compatibility. Users do not need to host or maintain their own translation server.

## Privacy

Messages submitted for translation are sent to the external translation service used by WoWTranslate.

Avoid using the addon to translate sensitive or private information that you would not want to send to a third-party service.

## Troubleshooting

### Translations are not working

Make sure:

1. The `WoWTranslate` folder is inside `Interface/AddOns`.
2. `wowtranslate.dll` is in the **main WoW game directory**, not the AddOns folder.
3. `dlls.txt` contains exactly:

```text
wowtranslate.dll
```

4. The WoWTranslate addon is enabled in the AddOns menu.
5. You are using a compatible WoW client.

### DLL is not loading

Check that the DLL filename is exactly:

```text
wowtranslate.dll
```

and that `dlls.txt` references the same filename.

## Contributing

Bug reports, suggestions, and contributions are welcome.

When reporting an issue, please include:

* WoW client/server version
* WoWTranslate version
* Steps to reproduce the issue
* Any error messages or screenshots
* Relevant information from the game or DLL logs

## License

See the [`LICENSE`](LICENSE) file. Version 3.0 contains code and data from [sanjaygbhat/wow-translate](https://github.com/sanjaygbhat/wow-translate) (MIT) and its fork [mycoursehqazsedc00-boop/WoWTranslate](https://github.com/mycoursehqazsedc00-boop/WoWTranslate).
