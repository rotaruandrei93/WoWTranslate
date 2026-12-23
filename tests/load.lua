-- Loads the pure-Lua modules the same way the .toc does (order matters).
-- Run from the addon folder with a Lua 5.0 interpreter:  lua tests/load.lua
WoWTranslateDB = WoWTranslateDB or {}
function GetLocale() return "enUS" end
function GetItemInfo() return nil end
local files = {
    "WoWTranslate_GlossaryData.lua", "WoWTranslate_GlossaryExtra.lua", "WoWTranslate_Names.data.lua",
    "WoWTranslate_Slang.data.lua", "WoWTranslate_Fixes.data.lua",
    "WoWTranslate_ItemData.lua", "WoWTranslate_ItemNames.lua",
    "WoWTranslate_Glossary.lua", "WoWTranslate_Names.lua",
    "WoWTranslate_Slang.lua", "WoWTranslate_Fixes.lua",
}
for _, f in ipairs(files) do dofile(f) end
