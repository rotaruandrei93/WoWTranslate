-- Loads the pure-Lua modules the same way the .toc does (order matters).
-- Run from the addon folder with a Lua 5.0 interpreter:  lua tests/load.lua
WoWTranslateDB = WoWTranslateDB or {}
function GetLocale() return "enUS" end
function GetItemInfo() return nil end
local files = {
    "Data/WoWTranslate_GlossaryData.lua", "Data/WoWTranslate_GlossaryExtra.lua", "Data/WoWTranslate_Names.data.lua",
    "Data/WoWTranslate_Slang.data.lua", "Data/WoWTranslate_Fixes.data.lua",
    "Data/WoWTranslate_ItemData.lua", "Core/WoWTranslate_ItemNames.lua",
    "Core/WoWTranslate_Glossary.lua", "Core/WoWTranslate_Names.lua",
    "Core/WoWTranslate_Slang.lua", "Core/WoWTranslate_Fixes.lua",
}
for _, f in ipairs(files) do dofile(f) end
