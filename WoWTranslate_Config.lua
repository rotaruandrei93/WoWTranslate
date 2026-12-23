-- WoWTranslate_Config.lua
-- The settings window: /wt show, or right-click the minimap button.
-- Every change applies at once; there is nothing to save.

local K = WoWTranslate_Kit

local WIDTH, HEIGHT = 760, 540
local SIDE = 134                     -- width of the page list on the left
local PANEL_W = WIDTH - SIDE - 38    -- width of a page's panel

local LANGUAGES = {
    { "zh", "Chinese" }, { "en", "English" }, { "ko", "Korean" }, { "ja", "Japanese" },
    { "ru", "Russian" }, { "de", "German" }, { "fr", "French" }, { "es", "Spanish" }, { "pt", "Portuguese" },
}

local UI = { pages = {}, elements = {} }

local function DB() return WoWTranslateDB or {} end

-- ============================================================================
-- READING AND CHANGING SETTINGS
-- ============================================================================
-- Settings that need more than a changed value: hooks, frames, icons.
local SETTERS = {
    enabled = "WoWTranslate_SetIncomingEnabled",
    outgoingEnabled = "WoWTranslate_SetOutgoingEnabled",
    showOutgoingButton = "WoWTranslate_SetOutgoingButtonVisible",
    translateNameplates = "WoWTranslate_SetTranslateNameplates",
    translatePlayerNames = "WoWTranslate_SetTranslatePlayerNames",
    translateGuildNames = "WoWTranslate_SetTranslateGuildNames",
    translateGroupFinder = "WoWTranslate_SetTranslateGroupFinder",
}

local function Change(key, value, sub)
    if not WoWTranslateDB then return end
    if sub then
        if type(WoWTranslateDB[key]) ~= "table" then WoWTranslateDB[key] = {} end
        WoWTranslateDB[key][sub] = value
    elseif SETTERS[key] and getglobal(SETTERS[key]) then
        getglobal(SETTERS[key])(value)
    else
        WoWTranslateDB[key] = value
    end
    if WoWTranslate_InvalidateBurstMemo then WoWTranslate_InvalidateBurstMemo() end
    UI.Repaint()
end

local function Read(key, sub)
    local value = DB()[key]
    if sub then return type(value) == "table" and value[sub] end
    return value
end

-- ============================================================================
-- WINDOW
-- ============================================================================
local window = CreateFrame("Frame", "WoWTranslateConfigFrame", UIParent)
window:Hide()
window:SetWidth(WIDTH)
window:SetHeight(HEIGHT)
window:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
window:SetMovable(true)
window:EnableMouse(true)
window:SetClampedToScreen(true)
window:SetFrameStrata("DIALOG")
window.elements = UI.elements
K.Box(window, K.WINDOW)
tinsert(UISpecialFrames, "WoWTranslateConfigFrame")

window:RegisterForDrag("LeftButton")
window:SetScript("OnDragStart", function() K.CloseMenu() this:StartMoving() end)
window:SetScript("OnDragStop", function() this:StopMovingOrSizing() end)
window:SetScript("OnHide", function() K.CloseMenu() this:StopMovingOrSizing() end)

local title = K.Text(window, 14, -13, "WoW|cFF3399FFTranslate|r", K.GOLD, "GameFontNormalLarge")
local version = K.Text(window, nil, nil, "", K.GREY)
version:SetPoint("LEFT", title, "RIGHT", 10, -1)
version:SetText("Version " .. ((GetAddOnMetadata and GetAddOnMetadata("WoWTranslate", "Version")) or "?"))

local closeButton = K.CloseButton(window, function() window:Hide() end)
closeButton:SetPoint("TOPRIGHT", window, "TOPRIGHT", -8, -8)

local connection = K.Text(window, nil, nil, "", K.GREY)
connection:SetPoint("RIGHT", closeButton, "LEFT", -10, 0)
connection:SetJustifyH("RIGHT")

local rule = window:CreateTexture(nil, "ARTWORK")
rule:SetTexture(1, 1, 1, 0.16)
rule:SetHeight(1)
rule:SetPoint("TOPLEFT", window, "TOPLEFT", 1, -70)
rule:SetPoint("TOPRIGHT", window, "TOPRIGHT", -1, -70)

local footLeft = K.Text(window, nil, nil, "", K.GREY)
footLeft:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 14, 10)
local footRight = K.Text(window, nil, nil, "/wt show  -  Drag the window to move it", K.GREY)
footRight:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -14, 10)

-- The two main switches, always in reach
local function BigSwitch(x, iconName, label, key, tip)
    local b = K.Button(window, "", 168, function() Change(key, not Read(key)) end, K.PLAIN, K.PLAIN_OVER)
    b:SetHeight(27)
    b:SetPoint("TOPLEFT", window, "TOPLEFT", x, -40)
    b.icon = K.Icon(b, iconName, 18)
    b.icon:SetPoint("LEFT", b, "LEFT", 6, 0)
    b.label:ClearAllPoints()
    b.label:SetPoint("LEFT", b, "LEFT", 31, 0)
    b.state = K.Text(b, nil, nil, "")
    b.state:SetPoint("RIGHT", b, "RIGHT", -9, 0)
    b.under = b:CreateTexture(nil, "OVERLAY")
    b.under:SetTexture(1, 0.82, 0, 1)
    b.under:SetHeight(2)
    b.under:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 3, -1)
    b.under:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -3, -1)
    b.tipTitle, b.tip = label, tip
    function b:Paint()
        local on = Read(key) and true or false
        self.look, self.over = on and K.ACCENT or K.PLAIN, on and K.ACCENT_OVER or K.PLAIN_OVER
        self:Look(self.look)
        self.label:SetText(on and "|cFFFFD100" .. label .. "|r" or "|cFF9E9EA3" .. label .. "|r")
        self.state:SetText(on and "|cFF7FE08AOn|r" or "|cFFFF7070Off|r")
        if on then self.under:Show() else self.under:Hide() end
        self.icon:SetAlpha(on and 1 or 0.4)
    end
    return b
end
local switches = {
    BigSwitch(14, "INV_Letter_15", "Incoming Chat", "enabled", "Translate what other players write."),
    BigSwitch(188, "INV_Misc_Note_01", "Outgoing Chat", "outgoingEnabled", "Translate what you write before it is sent."),
}

-- ============================================================================
-- PAGES
-- ============================================================================
local navY = -80

local function NavGroup(text)
    K.Text(window, 16, navY - 3, text, K.DIM)
    navY = navY - 19
end

-- page:Add(name, control, x, y) places a control and repaints it with the page.
local function Page(key, name, iconName, about)
    local page = CreateFrame("Frame", nil, window)
    page:SetPoint("TOPLEFT", window, "TOPLEFT", SIDE + 24, -80)
    page:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -14, 32)
    page:Hide()
    page.key, page.controls = key, {}

    local iconBox = CreateFrame("Frame", nil, page)
    iconBox:SetWidth(36)
    iconBox:SetHeight(36)
    iconBox:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0)
    K.Box(iconBox, { { 0, 0, 0, 1 }, { 0.42, 0.35, 0.12 } })
    K.Icon(iconBox, iconName, 30):SetPoint("CENTER", iconBox, "CENTER", 0, 0)
    K.Text(page, 46, -3, name, K.GOLD, "GameFontNormalLarge")
    page.about = K.Text(page, 46, -22, about, K.GREY)

    page.panel = CreateFrame("Frame", nil, page)
    page.panel:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -44)
    page.panel:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", 0, 0)
    K.Box(page.panel, K.PANEL)

    function page:Add(control, x, y, element)
        control:SetPoint("TOPLEFT", self.panel, "TOPLEFT", x, y)
        table.insert(self.controls, control)
        if element then UI.elements[element] = control end
        return control
    end
    function page:Check(label, x, y, setting, sub, tip, element)
        return self:Add(K.Check(self.panel, label,
            function() return Read(setting, sub) end,
            function(on) Change(setting, on, sub) end, tip), x, y, element or setting)
    end

    local nav = K.Button(window, "", SIDE, function() UI.Show(key) end, K.PLAIN, K.PLAIN_OVER)
    nav:SetHeight(26)
    nav:SetPoint("TOPLEFT", window, "TOPLEFT", 14, navY)
    navY = navY - 28
    nav.icon = K.Icon(nav, iconName, 17)
    nav.icon:SetPoint("LEFT", nav, "LEFT", 8, 0)
    nav.label:ClearAllPoints()
    nav.label:SetPoint("LEFT", nav, "LEFT", 31, 0)
    nav.label:SetText(name)
    nav.mark = nav:CreateTexture(nil, "OVERLAY")
    nav.mark:SetTexture(1, 0.82, 0, 1)
    nav.mark:SetWidth(3)
    nav.mark:SetHeight(20)
    nav.mark:SetPoint("LEFT", nav, "LEFT", 2, 0)
    page.nav = nav

    table.insert(UI.pages, page)
    UI.pages[key] = page
    return page
end

function UI.Repaint()
    if not window:IsVisible() then return end
    for i = 1, table.getn(switches) do switches[i]:Paint() end
    UI.PaintConnection()
    for i = 1, table.getn(UI.pages) do
        local page = UI.pages[i]
        local on = page.key == UI.current
        local nav = page.nav
        nav.look, nav.over = on and K.ACCENT or K.PLAIN, on and K.ACCENT_OVER or K.PLAIN_OVER
        nav:Look(nav.look)
        local c = on and K.GOLD or { 0.8, 0.8, 0.8 }
        nav.label:SetTextColor(c[1], c[2], c[3])
        if on then nav.mark:Show() else nav.mark:Hide() end
    end
    local page = UI.pages[UI.current]
    for i = 1, table.getn(page.controls) do page.controls[i]:Paint() end
    if page.OnPaint then page:OnPaint() end
end

function UI.Show(key)
    K.CloseMenu()
    if UI.current and UI.current ~= key then UI.pages[UI.current]:Hide() end
    UI.current = key
    UI.pages[key]:Show()
    UI.Repaint()
end

-- "ok" | "paused" | "refused" | "none", seconds left of a pause
function UI.State()
    local API = WoWTranslate_API
    if not API.IsDLLLoaded() then return "none" end
    if not API.IsAvailable() then return "refused" end
    local paused, left = API.GetRateLimitInfo()
    if paused then return "paused", left end
    return "ok"
end

function UI.PaintConnection()
    local state, left = UI.State()
    if state == "ok" then connection:SetText("Translator: |cFF7FE08AConnected|r")
    elseif state == "paused" then connection:SetText("Translator: |cFFFFC050Paused, " .. math.ceil(left or 0) .. " s|r")
    elseif state == "refused" then connection:SetText("Translator: |cFFFF7070Server refused|r")
    else connection:SetText("Translator: |cFFFF7070DLL not loaded|r") end
    local waiting = WoWTranslate_API.GetPendingCount()
    footLeft:SetText(waiting > 0 and (waiting .. " waiting for a translation") or "Nothing waiting")
end

-- ============================================================================
-- INCOMING
-- ============================================================================
NavGroup("TRANSLATION")
do
    local p = Page("incoming", "Incoming", "INV_Letter_15", "What other players write, shown in your language")
    local f = p.panel
    p:Check("Translate messages from other players", 16, -16, "enabled")
    K.Text(f, 16, -54, "Translate into")
    p:Add(K.Dropdown(f, 150, LANGUAGES, function() return Read("incomingToLang") or "en" end,
        function(v) Change("incomingToLang", v) end), 120, -49, "incomingToLang")

    K.Section(f, 16, -92, "Languages to translate", PANEL_W - 32)
    p:Check("Chinese", 16, -112, "enabledSourceLangs", "zh", nil, "srcZH")
    p:Check("Japanese", 122, -112, "enabledSourceLangs", "ja", nil, "srcJA")
    p:Check("Korean", 234, -112, "enabledSourceLangs", "ko", nil, "srcKO")
    p:Check("Russian", 340, -112, "enabledSourceLangs", "ru", nil, "srcRU")
    p:Check("English", 446, -112, "enabledSourceLangs", "en", nil, "srcEN")
    p:Check("Other languages too: French, Spanish, German...", 16, -142, "autoDetect")
    K.Para(f, 37, -162, 520, 26, "Finds foreign messages by their words. English lines, chat slang and your own messages are left alone.", K.DIM)

    K.Section(f, 16, -206, "When", PANEL_W - 32)
    p:Check("System messages, emotes and NPC speech as well", 16, -226, "translateSystemMessages")
    p:Check("Pause while I am away (AFK)", 16, -252, "disableWhileAfk", nil,
        "Pauses incoming and outgoing translation.")

    K.Section(f, 16, -292, "Chinese shorthand", PANEL_W - 32)
    K.Para(f, 16, -312, 540, 30, "|cFF33FF33T|r tank    |cFF33FF33N|r healer    |cFF33FF33D|r damage    |cFFFF66FFM, MM, MMM|r whisper me    |cFFFFD100=1|r one more needed", K.GREY)
end

-- ============================================================================
-- OUTGOING
-- ============================================================================
do
    local p = Page("outgoing", "Outgoing", "INV_Misc_Note_01", "What you write, translated before it is sent")
    local f = p.panel
    p:Check("Translate what I write", 16, -16, "outgoingEnabled")
    K.Text(f, 16, -54, "I write in")
    p:Add(K.Dropdown(f, 150, LANGUAGES, function() return Read("outgoingFromLang") or "en" end,
        function(v) Change("outgoingFromLang", v) end), 86, -49, "outgoingFromLang")
    K.Text(f, 254, -54, "Translate into")
    p:Add(K.Dropdown(f, 150, LANGUAGES, function() return Read("outgoingToLang") or "zh" end,
        function(v) Change("outgoingToLang", v) end), 340, -49, "outgoingToLang")

    K.Section(f, 16, -92, "Note in front", PANEL_W - 32)
    p:Check("Tell others the message was translated", 16, -112, "outgoingPrefixEnabled")
    p.prefix = p:Add(K.Edit(f, 330, function(text)
        if text ~= "" then WoWTranslateDB.outgoingPrefix = text end
    end, nil, function() return Read("outgoingPrefix") end), 37, -136, "outgoingPrefix")
    p.standard = K.Button(f, "Standard Text", 100, function()
        p.prefix:ClearFocus()
        Change("outgoingPrefix", "[Translated by WoWTranslate]")
    end)
    p.standard:SetPoint("LEFT", p.prefix, "RIGHT", 6, 0)
    K.Text(f, 37, -163, "The standard text is sent in the language you translate into.", K.DIM)

    K.Section(f, 16, -194, "Quick switch", PANEL_W - 32)
    p:Check("Show a small on/off button on the screen", 16, -214, "showOutgoingButton", nil,
        "Drag it where you like. Left-clicking the minimap button does the same.")

    K.Section(f, 16, -254, "Try it", PANEL_W - 32)
    local result
    local function Try(text)
        if text == "" then return end
        result:SetText("|cFF9E9EA3Translating...|r")
        WoWTranslate_PrepareOutgoing(text, function(translated, err)
            if translated then result:SetText(translated)
            else result:SetText("|cFFFF7070No translation: " .. tostring(err or "unknown") .. "|r") end
        end)
    end
    p.try = K.Edit(f, 440, nil, Try)
    p.try:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -274)
    p.tryButton = K.Button(f, "Translate", 100, function() p.try:ClearFocus() Try(p.try:GetText() or "") end)
    p.tryButton:SetPoint("LEFT", p.try, "RIGHT", 6, 0)
    result = K.Para(f, 20, -306, 540, 44, "Type a message to see what others would get. Nothing is sent to chat.", K.LIGHT)
    K.ChatFont(result)
    p.result = result
end

-- ============================================================================
-- CHANNELS
-- ============================================================================
do
    local STANDARD = {
        { "SAY", "Say" }, { "YELL", "Yell" }, { "WHISPER", "Whisper" }, { "PARTY", "Party" },
        { "GUILD", "Guild" }, { "RAID", "Raid" }, { "BATTLEGROUND", "Battleground" }, { "HARDCORE", "Hardcore" },
        { "CHANNEL", "World and other channels" }, { "ENGLISH", "Channels named English..." },
    }
    local p = Page("channels", "Channels", "INV_Misc_Horn_01", "Where to translate, for reading and for writing")
    local f = p.panel
    local X_IN, X_OUT, X_RULE = 270, 350, 440
    K.Text(f, 16, -12, "Channel", { 1, 0.78, 0.35 })
    K.Text(f, X_IN, -12, "Incoming", { 1, 0.78, 0.35 })
    K.Text(f, X_OUT, -12, "Outgoing", { 1, 0.78, 0.35 })

    local function Values(item)
        if item.kind then return Read("incomingChannels", item.kind), Read("outgoingChannels", item.kind) end
        local own = WoWTranslate_GetCustomChannel(item.name)
        if own then return own.incoming, own.outgoing, true end
        return WoWTranslate_GetChannelDefaults(item.name)
    end

    local function Build(row)
        row.name = K.Line(row, 8, -6, 240)
        local function Box(x, direction)
            local c = K.Check(row, "", function()
                local a, b = Values(row.item)
                if direction == "in" then return a end
                return b
            end, function(on)
                local item = row.item
                if item.kind then
                    Change(direction == "in" and "incomingChannels" or "outgoingChannels", on, item.kind)
                elseif direction == "in" then WoWTranslate_SetCustomChannel(item.name, on, nil)
                else WoWTranslate_SetCustomChannel(item.name, nil, on) end
                UI.Repaint()
            end)
            c:SetPoint("TOPLEFT", row, "TOPLEFT", x - 8 + 18, -3)
            return c
        end
        row.incoming, row.outgoing = Box(X_IN - 8, "in"), Box(X_OUT - 8, "out")
        row.note = K.Text(row, X_RULE - 8, -6, "", K.DIM)
        row.reset = K.Button(row, "Reset", 60, function()
            local _, key = WoWTranslate_GetCustomChannel(row.item.name)
            WoWTranslate_RemoveCustomChannel(key or row.item.name)
            UI.Repaint()
        end)
        row.reset:SetHeight(18)
        row.reset:SetPoint("TOPLEFT", row, "TOPLEFT", X_RULE - 8, -3)
    end

    local function Fill(row, item)
        row.name:SetText(item.label)
        row.incoming:Paint()
        row.outgoing:Paint()
        local _, _, own = Values(item)
        if own then row.reset:Show() row.note:SetText("")
        else
            row.reset:Hide()
            row.note:SetText(item.kind and "" or "As above")
        end
    end

    p.list = K.List(f, 8, -30, PANEL_W - 14, 12, 24, Build, Fill)

    function p:OnPaint()
        local items, seen = {}, {}
        for i = 1, table.getn(STANDARD) do
            table.insert(items, { kind = STANDARD[i][1], label = STANDARD[i][2] })
        end
        local joined = WoWTranslate_GetJoinedChannels()
        for i = 1, table.getn(joined) do
            local name = joined[i].name
            local _, key = WoWTranslate_GetCustomChannel(name)
            seen[key or string.lower(name)] = true
            table.insert(items, { name = name, label = "|cFFFFC0C0" .. joined[i].id .. ". " .. name .. "|r" })
        end
        local others = {}
        for key, own in pairs(Read("customChannels") or {}) do
            if not seen[key] then table.insert(others, own.displayName or key) end
        end
        table.sort(others)
        for i = 1, table.getn(others) do
            table.insert(items, { name = others[i], label = "|cFF9E9EA3" .. others[i] .. " (not joined)|r" })
        end
        self.list:Set(items)
    end

    local add
    local function AddChannel(text)
        text = string.gsub(string.gsub(text, "^%s+", ""), "%s+$", "")
        if text == "" then return end
        WoWTranslate_SetCustomChannel(text, nil, nil)
        add:SetText("")
        UI.Repaint()
        p.list:Scroll(1000)
    end
    K.Text(f, 16, -340, "Add a channel by name")
    add = K.Edit(f, 180, nil, AddChannel)
    add:SetPoint("TOPLEFT", f, "TOPLEFT", 150, -335)
    p.add = add
    p.addButton = K.Button(f, "Add", 60, function() add:ClearFocus() AddChannel(add:GetText() or "") end)
    p.addButton:SetPoint("LEFT", add, "RIGHT", 6, 0)
end

-- ============================================================================
-- CHAT LOOK
-- ============================================================================
NavGroup("LOOK")
do
    local p = Page("look", "Chat Lines", "INV_Enchant_ShardBrilliantLarge", "How a translated message looks in your chat window")
    local f = p.panel
    K.Text(f, 16, -21, "A translation")
    p:Add(K.Segments(f, { { true, "Replaces the Line", 130 }, { false, "Adds a Line Below", 130 } },
        function() return Read("replaceMode") and true or false end,
        function(v) Change("replaceMode", v) end), 130, -16, "replaceMode")

    K.Text(f, 16, -55, "Tag in front")
    p:Add(K.Edit(f, 130, function(text) Change("incomingPrefix", text) end, nil,
        function() return Read("incomingPrefix") or "[WT]" end), 130, -50, "incomingPrefix")
    p:Add(K.Color(f, "Standard", function() return Read("incomingTagColor") or "00FFFF" end,
        function(hex) Change("incomingTagColor", hex) end), 266, -50, "incomingTagColor")

    K.Text(f, 16, -89, "Text colour")
    p.color = p:Add(K.Color(f, "Chat Colour", function() return Read("translationColor") or "" end,
        function(hex) Change("translationColor", hex) end), 130, -84, "translationColor")
    p.plain = K.Button(f, "Use Chat Colour", 116, function() Change("translationColor", "") end)
    p.plain:SetPoint("LEFT", p.color, "RIGHT", 6, 0)
    p:Check("Lines added below: in the colour of their channel", 130, -114, "translationColorFollow")

    K.Section(f, 16, -152, "Preview", PANEL_W - 32)
    local screen = CreateFrame("Frame", nil, f)
    screen:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -172)
    screen:SetWidth(PANEL_W - 32)
    screen:SetHeight(126)
    K.Box(screen, { { 0, 0, 0, 1 }, { 0.2, 0.2, 0.22 } })
    p.lines = {}
    for i = 1, 6 do
        p.lines[i] = K.Line(screen, 10, -10 - (i - 1) * 18, PANEL_W - 52)
        p.lines[i]:SetHeight(16)
        K.ChatFont(p.lines[i], 12)
    end
    K.Text(f, 16, -308, "The tag is only shown to you.", K.DIM)

    function p:OnPaint()
        if K.HexToRGB(Read("translationColor")) then self.plain:Show() else self.plain:Hide() end
        local lines = WoWTranslate_PreviewLines()
        for i = 1, table.getn(self.lines) do
            local line = lines[i]
            self.lines[i]:SetText(line and line[1] or "")
            if line then self.lines[i]:SetTextColor(line[2], line[3], line[4]) end
        end
    end
end

-- ============================================================================
-- NAMES
-- ============================================================================
do
    local p = Page("names", "Names", "INV_Shirt_GuildTabard_01", "Player and guild names, group finder, nameplates")
    local f = p.panel
    K.Section(f, 16, -16, "Names", PANEL_W - 32)
    p:Check("Sender names, in chat and tooltips", 16, -36, "translatePlayerNames")
    p.tooltipNames = p:Check("Player names, in tooltips only", 16, -62, "nameTooltips")
    p:Check("Guild names, in tooltips", 16, -88, "translateGuildNames")
    p:Check("Colour names by class", 16, -114, "playerNameClassColor")
    K.Section(f, 16, -154, "Group finder", PANEL_W - 32)
    p:Check("Translate groups in the group finder", 16, -174, "translateGroupFinder")
    K.Section(f, 16, -214, "Nameplates (ShaguPlates)", PANEL_W - 32)
    p.plates = p:Check("Translate names on nameplates", 16, -234, "translateNameplates")
    p.plateGuild = p:Check("Show guild names out of combat", 16, -260, "nameplateGuildOOC")
    p.plateHealth = p:Check("Hide health bars out of combat", 16, -286, "nameplateHideHealthOOC")
    K.Text(f, 16, -326, "Names are only translated for you. Whispering and inviting work as before.", K.DIM)
    function p:OnPaint()
        self.tooltipNames:Allow(not Read("translatePlayerNames"))
        self.plateGuild:Allow(Read("translateNameplates"))
        self.plateHealth:Allow(Read("translateNameplates"))
    end
end

-- ============================================================================
-- RECENT LINES
-- ============================================================================
NavGroup("WORDS")

-- Entries are stored per target language, links as numbered placeholders.
local function ShowKey(text)
    local _, stop = string.find(text, "^%l%l\2")
    if stop then text = string.sub(text, stop + 1) end
    return (string.gsub(text, "http://ph%.wt/%d+", "|cFF9E9EA3[link]|r"))
end

do
    local p = Page("recent", "Recent Lines", "INV_Misc_PocketWatch_01", "A bad translation? Click the line and write a better one")
    local f = p.panel
    K.Text(f, 16, -12, "They wrote", { 1, 0.78, 0.35 })
    K.Text(f, 292, -12, "You saw", { 1, 0.78, 0.35 })
    local picked = nil
    local edit, message

    p.list = K.List(f, 8, -30, PANEL_W - 14, 11, 22, function(row)
        row.from = K.Line(row, 8, -5, 266, K.GREY)
        row.to = K.Line(row, 284, -5, 266)
        K.ChatFont(row.from)
        K.ChatFont(row.to)
        row:SetScript("OnClick", function()
            picked = this.item[1]
            edit:SetText(this.item[2])
            message:SetText("")
            UI.Repaint()
            edit:SetFocus()
        end)
    end, function(row, item)
        row.from:SetText(ShowKey(item[1]))
        row.to:SetText(ShowKey(item[2]))
        row.picked = item[1] == picked
    end)

    p.empty = K.Text(f, 16, -40, "No translations yet. They appear here as people talk.", K.DIM)
    K.Section(f, 16, -286, "Better translation", PANEL_W - 32)

    local function Save(text)
        if not picked then message:SetText("|cFFFFC050Click a line above first.|r") return end
        if text == "" then return end
        local list = WoWTranslate_RecentList()
        local done = false
        for i = 1, table.getn(list) do
            if list[i][1] == picked and not done then done = WoWTranslate_FixRecent(i, text) end
        end
        if not done then WoWTranslate_DictSet(picked, text) end
        WoWTranslate_InvalidateBurstMemo()
        message:SetText("|cFF7FE08ASaved. Used from now on; see My Words.|r")
        UI.Repaint()
    end
    edit = K.Edit(f, PANEL_W - 110, nil, Save)
    edit:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -306)
    p.edit = edit
    p.save = K.Button(f, "Save", 72, function() edit:ClearFocus() Save(edit:GetText() or "") end)
    p.save:SetPoint("LEFT", edit, "RIGHT", 6, 0)
    message = K.Text(f, 18, -338, "", K.GREY)

    function p:OnPaint()
        local list, items = WoWTranslate_RecentList(), {}
        for i = 1, table.getn(list) do
            -- names have keys of their own
            if string.byte(list[i][1], 1) ~= 1 then table.insert(items, list[i]) end
        end
        if table.getn(items) == 0 then self.empty:Show() else self.empty:Hide() end
        self.list:Set(items)
    end
    p.live = true
end

-- ============================================================================
-- MY WORDS
-- ============================================================================
do
    local p = Page("words", "My Words", "INV_Misc_Book_09", "Your own translations. They come before everything else")
    local f = p.panel
    K.Text(f, 16, -12, "When someone writes", { 1, 0.78, 0.35 })
    K.Text(f, 262, -12, "Show", { 1, 0.78, 0.35 })
    local from, to, message

    p.list = K.List(f, 8, -30, PANEL_W - 14, 11, 22, function(row)
        row.from = K.Line(row, 8, -5, 236)
        row.to = K.Line(row, 254, -5, 264)
        K.ChatFont(row.from)
        K.ChatFont(row.to)
        row.remove = K.CloseButton(row, function()
            if row.item.phrase then WoWTranslate_Fixes.Remove(row.item.key)
            else WoWTranslate_DictDel(row.item.key) end
            WoWTranslate_InvalidateBurstMemo()
            UI.Repaint()
        end)
        row.remove:SetHeight(16)
        row.remove:SetPoint("RIGHT", row, "RIGHT", -6, 0)
        row:SetScript("OnClick", function()
            from:SetText(this.item.label)
            to:SetText(this.item.text == "!skip" and "" or this.item.text)
        end)
    end, function(row, item)
        row.from:SetText(ShowKey(item.label))
        row.to:SetText(item.text == "!skip" and "|cFF9E9EA3Never translated|r" or ShowKey(item.text))
    end)

    p.empty = K.Text(f, 16, -40, "Nothing here yet. Add a phrase below, or correct a line under Recent Lines.", K.DIM)
    K.Section(f, 16, -286, "Add", PANEL_W - 32)

    local function Trimmed(box)
        return (string.gsub(string.gsub(box:GetText() or "", "^%s+", ""), "%s+$", ""))
    end
    local function Add(skip)
        local phrase, text = Trimmed(from), skip and "!skip" or Trimmed(to)
        if phrase == "" or text == "" then
            message:SetText(skip and "|cFFFFC050Write the text on the left first.|r" or "|cFFFFC050Fill in both fields.|r")
            return
        end
        from:ClearFocus()
        to:ClearFocus()
        local target = Read("incomingToLang") or "en"
        local ok
        if skip or target == "en" then
            ok = WoWTranslate_Fixes.Set(phrase, text)
            -- a line corrected earlier would still win over the phrase
            if ok then WoWTranslate_DictDel(phrase) end
        else
            ok = WoWTranslate_DictSet(WoWTranslate_GetCacheKeyForTarget(phrase, target), text)
        end
        if not ok then message:SetText("|cFFFF7070That needs letters or numbers.|r") return end
        WoWTranslate_InvalidateBurstMemo()
        from:SetText("")
        to:SetText("")
        message:SetText("|cFF7FE08ASaved.|r")
        UI.Repaint()
    end
    from = K.Edit(f, 170, nil, function() to:SetFocus() end)
    from:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -306)
    to = K.Edit(f, 170, nil, function() Add() end)
    to:SetPoint("LEFT", from, "RIGHT", 6, 0)
    p.from, p.to = from, to
    p.add = K.Button(f, "Add", 60, function() Add() end)
    p.add:SetPoint("LEFT", to, "RIGHT", 6, 0)
    p.never = K.Button(f, "Never Translate", 116, function() Add(true) end, K.PLAIN, K.PLAIN_OVER)
    p.never:SetPoint("LEFT", p.add, "RIGHT", 6, 0)
    message = K.Text(f, 18, -338, "", K.GREY)

    function p:OnPaint()
        local items = {}
        local shown = Read("fixNames") or {}
        for key, text in pairs(Read("fixes") or {}) do
            table.insert(items, { key = key, label = shown[key] or key, text = text, phrase = true })
        end
        for key, text in pairs(WoWTranslateDict or {}) do
            if type(text) == "string" then table.insert(items, { key = key, label = ShowKey(key), text = text }) end
        end
        table.sort(items, function(a, b)
            if a.label == b.label then return a.key < b.key end
            return a.label < b.label
        end)
        if table.getn(items) == 0 then self.empty:Show() else self.empty:Hide() end
        self.list:Set(items)
    end
end

-- ============================================================================
-- STATUS
-- ============================================================================
NavGroup("OTHER")
do
    local p = Page("status", "Status", "INV_Misc_Gear_01", "Is everything working?")
    local f = p.panel
    local rows = {}
    local function Row(key, y, label)
        K.Text(f, 16, y, label, K.GREY)
        rows[key] = K.Line(f, 170, y, PANEL_W - 190)
    end
    p.rows = rows
    K.Section(f, 16, -16, "Translator", PANEL_W - 32)
    Row("dll", -36, "WoWTranslate.dll")
    Row("server", -56, "Server")
    Row("error", -76, "Last problem")
    K.Section(f, 16, -108, "This session", PANEL_W - 32)
    Row("waiting", -128, "Waiting for the server")
    Row("cache", -148, "Remembered translations")
    Row("hits", -168, "Answered from memory")
    Row("glossary", -188, "WoW terms built in")
    K.Section(f, 16, -220, "Tools", PANEL_W - 32)

    local result
    local function Button(x, label, width, onClick, tip)
        local b = K.Button(f, label, width, onClick)
        b:SetPoint("TOPLEFT", f, "TOPLEFT", x, -240)
        b.tipTitle, b.tip = label, tip
        return b
    end
    p.test = Button(16, "Test the Server", 124, function()
        result:SetText("|cFF9E9EA3Asking the server...|r")
        local start = GetTime()
        WoWTranslate_API.HasModel(true)
        local function Failed(why)
            result:SetText("|cFFFF7070No answer: " .. tostring(why or "unknown") .. "|r")
        end
        local ok, why = WoWTranslate_API.Translate("今天天气不错", function(text, err)
            if text then
                result:SetText(string.format("|cFF7FE08AWorks.|r The server answered \"%s\" in %.1f s.", text, GetTime() - start))
            else
                Failed(err)
            end
            UI.Repaint()
        end, "zh", "HIGH")
        if not ok then Failed(why) end
    end, "Sends one short Chinese sentence.")
    p.reconnect = Button(146, "Reconnect", 100, function()
        SlashCmdList["WOWTRANSLATE"]("reset")
        result:SetText(UI.State() == "ok" and "|cFF7FE08AConnected again.|r" or "|cFFFF7070Still not connected. Try /reload.|r")
        UI.Repaint()
    end, "Use this if translations stop.")
    p.clear = Button(252, "Forget Translations", 140, function()
        WoWTranslate_CacheClear()
        if WoWTranslate_ItemNamesClear then WoWTranslate_ItemNamesClear() end
        result:SetText("Remembered translations cleared. My Words are kept.")
        UI.Repaint()
    end, "Clears remembered translations and item names. Your own words are kept.")
    result = K.Para(f, 18, -276, 540, 40, "", K.LIGHT)
    p.result = result
    K.Text(f, 16, -340, "More commands: type /wt in chat.", K.DIM)

    function p:OnPaint()
        local API = WoWTranslate_API
        local state, left = UI.State()
        rows.dll:SetText(state == "none" and "|cFFFF7070Not loaded. Is it listed in dlls.txt?|r" or "|cFF7FE08ALoaded|r")
        local server = API.GetServer()
        if state == "refused" then server = "|cFFFF7070The DLL does not accept|r " .. server
        elseif state == "paused" then server = "|cFFFFC050Paused for " .. math.ceil(left or 0) .. " s|r  " .. server end
        if state == "ok" and API.HasModel() then server = server .. "  |cFF7FE08Awith the better model|r" end
        rows.server:SetText(server)
        local problem = API.GetLastError()
        rows.error:SetText(problem and problem ~= "" and ("|cFFFF7070" .. tostring(problem) .. "|r") or "None")
        rows.waiting:SetText(tostring(API.GetPendingCount()))
        local stats = WoWTranslate_CacheStats()
        rows.cache:SetText(stats.entries .. ", and " .. (stats.dictEntries + WoWTranslate_Fixes.CountUser()) .. " of your own")
        rows.hits:SetText(string.format("%.0f %%", stats.hitRate))
        self.terms = self.terms or WoWTranslate_GetGlossaryCount()
        rows.glossary:SetText(tostring(self.terms))
    end
    p.live = true
end

-- Status, waiting requests and recent lines change by themselves.
local sinceTick = 0
window:SetScript("OnUpdate", function()
    sinceTick = sinceTick + arg1
    if this.fade then
        this.fade = this.fade + arg1 / 0.15
        this:SetAlpha(math.min(1, this.fade))
        if this.fade >= 1 then this.fade = nil end
    end
    if sinceTick < 1 then return end
    sinceTick = 0
    UI.PaintConnection()
    local page = UI.pages[UI.current]
    if page and page.live then page:OnPaint() end
end)

-- ============================================================================
-- PUBLIC API
-- ============================================================================
window.pages = UI.pages

function WoWTranslate_ShowConfig(key)
    -- must fit on the smallest screens and largest UI scales
    local room = UIParent:GetHeight()
    window:SetScale(room and room > 0 and room < HEIGHT + 20 and room / (HEIGHT + 20) or 1)
    if not window:IsVisible() then
        window.fade = 0
        window:SetAlpha(0)
        window:Show()
    end
    K.FitBoxes()
    K.ApplyChatFont()
    UI.Show(key and UI.pages[key] and key or UI.current or "incoming")
end

function WoWTranslate_HideConfig()
    window:Hide()
end

function WoWTranslate_ToggleConfig()
    if window:IsVisible() then window:Hide() else WoWTranslate_ShowConfig() end
end

-- A setting changed somewhere else (minimap button, slash command).
function WoWTranslate_RefreshConfigUI()
    UI.Repaint()
end

function WoWTranslate_ShowChannelRules()
    WoWTranslate_ShowConfig("channels")
end

function WoWTranslate_RefreshChannelRules()
    UI.Repaint()
end
