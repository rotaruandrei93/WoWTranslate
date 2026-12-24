-- The settings window without the game: works out where every part lands from
-- its anchors, checks that nothing sticks out or overlaps, and clicks things.
-- Run from the addon folder with Lua 5.0:  lua tests/window_test.lua [dump folder]
-- With a folder it also writes one position list per page.
local DUMP = arg and arg[1]

-- ------------------------------------------------- frames with real positions
local SIZE = { GameFontNormalLarge = 16, GameFontHighlightSmall = 10 }
local function textWidth(text, size)
    text = string.gsub(text or "", "|c%x%x%x%x%x%x%x%x", "")
    text = string.gsub(string.gsub(text, "|H.-|h", ""), "|[hr]", "")
    local w, i = 0, 1
    while i <= string.len(text) do
        local b = string.byte(text, i)
        if b >= 224 then w = w + 1 i = i + 3
        elseif b >= 192 then w = w + 0.6 i = i + 2
        else
            local c = string.char(b)
            if string.find(c, "[iljtf%.,:;'!| ]") then w = w + 0.32
            elseif string.find(c, "[%umw]") then w = w + 0.72 else w = w + 0.56 end
            i = i + 1
        end
    end
    return w * size
end

local all, updates = {}, {}
local FX = { LEFT = 0, TOPLEFT = 0, BOTTOMLEFT = 0, RIGHT = 1, TOPRIGHT = 1, BOTTOMRIGHT = 1 }
local FY = { TOP = 1, TOPLEFT = 1, TOPRIGHT = 1, BOTTOM = 0, BOTTOMLEFT = 0, BOTTOMRIGHT = 0 }
local O = {}
O.__index = function(t, k)
    if O[k] then return O[k] end
    if type(k) == "string" and string.find(k, "^%u") and not string.find(k, "^WoWTranslate") then
        return function() end
    end
end
local function new(kind, parent)
    local o = { kind = kind, parent = parent, points = {}, scripts = {}, shown = true, alpha = 1, size = 10, scale = 1 }
    setmetatable(o, O)
    table.insert(all, o)
    return o
end
function CreateFrame(kind, name, parent)
    local f = new(kind, parent)
    if name then _G[name] = f end
    return f
end
function O:CreateTexture(_, layer) local o = new("Texture", self) o.layer = layer return o end
function O:CreateFontString(_, layer, font)
    local o = new("Text", self)
    o.layer, o.size, o.font = layer, SIZE[font] or 12, font
    return o
end
function O:SetPoint(p, rel, rp, x, y)
    if type(rel) == "number" then rel, rp, x, y = nil, nil, rel, rp end
    if type(rp) == "number" then rp, x, y = nil, rp, x end
    for i = 1, table.getn(self.points) do
        if self.points[i][1] == p then table.remove(self.points, i) break end
    end
    table.insert(self.points, { p, rel or self.parent, rp or p, x or 0, y or 0 })
end
function O:ClearAllPoints() self.points = {} end
function O:SetAllPoints(rel)
    self.points = {}
    self:SetPoint("TOPLEFT", rel, "TOPLEFT", 0, 0)
    self:SetPoint("BOTTOMRIGHT", rel, "BOTTOMRIGHT", 0, 0)
end
function O:SetWidth(w) self.w = w end
function O:SetHeight(h) self.h = h end
function O:GetStringWidth() return textWidth(self.text, self.size) end
function O:Rect()
    if self.root then return 0, 0, self.w, self.h end
    local w = self.w or (self.kind == "Text" and self:GetStringWidth()) or 0
    local h = self.h or (self.kind == "Text" and self.size + 2) or 0
    local x0, x1, xm, y0, y1, ym
    for i = 1, table.getn(self.points) do
        local p = self.points[i]
        local l, b, r, t = p[2]:Rect()
        local x = l + (r - l) * (FX[p[3]] or 0.5) + p[4]
        local y = b + (t - b) * (FY[p[3]] or 0.5) + p[5]
        local fx, fy = FX[p[1]], FY[p[1]]
        if fx == 0 then x0 = x elseif fx == 1 then x1 = x else xm = xm or x end
        if fy == 0 then y0 = y elseif fy == 1 then y1 = y else ym = ym or y end
    end
    if x0 and x1 then else
        if x0 then x1 = x0 + w elseif x1 then x0 = x1 - w else x0 = (xm or 0) - w / 2 x1 = x0 + w end
    end
    if y0 and y1 then else
        if y0 then y1 = y0 + h elseif y1 then y0 = y1 - h else y0 = (ym or 0) - h / 2 y1 = y0 + h end
    end
    return x0, y0, x1, y1
end
function O:GetWidth() local l, _, r = self:Rect() return r - l end
function O:GetHeight() local _, b, _, t = self:Rect() return t - b end
function O:GetTop() local _, _, _, t = self:Rect() return t end
function O:GetBottom() local _, b = self:Rect() return b end
function O:GetLeft() return (self:Rect()) end
function O:GetScale() return self.scale end
function O:SetScale(v) self.scale = v end
function O:GetEffectiveScale() return self.scale * (self.parent and self.parent:GetEffectiveScale() or 1) end
function O:GetParent() return self.parent end
function O:SetScript(n, f) self.scripts[n] = f if n == "OnUpdate" then updates[self] = f end end
function O:GetScript(n) return self.scripts[n] end
function O:Show() self.shown = true end
function O:Hide()
    local was = self.shown
    self.shown = false
    if was and self.scripts.OnHide then this = self self.scripts.OnHide() end
end
function O:IsShown() return self.shown end
function O:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function O:SetText(t) self.text = t end
function O:GetText() return self.text end
function O:SetFont(_, s) self.size = s end
function O:SetAlpha(a) self.alpha = a end
function O:SetTextColor(r, g, b) self.color = { r, g, b, 1 } end
function O:SetVertexColor(r, g, b, a) self.color = { r, g, b, a or 1 } end
function O:SetTexture(a, b, c, d)
    if type(a) == "number" then self.color, self.tex = { a, b, c, d or 1 }, "" else self.tex = a end
end
function O:SetTexCoord(a, b, c, d) self.coord = a .. "," .. b .. "," .. c .. "," .. d end
function O:SetJustifyH(j) self.just = j end
function O:SetJustifyV(j) self.vjust = j end
function O:SetChecked(v) self.checked = v end
function O:GetChecked() return self.checked end
function O:Enable() self.off = nil end
function O:Disable() self.off = true end
function O:GetFont() return "Fonts\\ARIALN.TTF", 12 end
function O:GetNumMessages() return 0 end
function O:GetColorRGB() return 1, 0.5, 0 end
function O:SetFocus() self.focus = true self.typing = true end
function O:ClearFocus() self.focus = nil self.typing = nil end

-- ------------------------------------------------------------------ the client
local now = 1000
function GetTime() return now end
function getglobal(n) return _G[n] end
function setglobal(n, v) _G[n] = v end
tinsert = table.insert
UISpecialFrames, SlashCmdList, RAID_CLASS_COLORS, ChatTypeInfo = {}, {}, {}, {}
UIParent = new("Frame")
UIParent.root, UIParent.w, UIParent.h = true, 1024, 768
for _, n in ipairs({ "WorldFrame", "GameTooltip", "ItemRefTooltip", "Minimap", "ColorPickerFrame", "ChatFrame1", "ChatFrame2" }) do
    _G[n] = new("Frame", UIParent)
    _G[n].SetOwner = function() end
end
GameTooltip.SetText = function() end
NUM_CHAT_WINDOWS, DEFAULT_CHAT_FRAME = 2, ChatFrame1
local chat = {}
ChatFrame1.AddMessage = function(_, t) table.insert(chat, t) end
function time() return 1700000000 end
function UnitName() return "Me" end
function UnitExists() end
function GetNumRaidMembers() return 0 end
function GetNumPartyMembers() return 0 end
function GetNumFriends() return 0 end
function GetNumGuildMembers() return 0 end
function GetLocale() return "enUS" end
function GetItemInfo() end
function GetChannelList() end
function GetChannelName(n)
    local names = { "General - Stormwind City", "Trade - City", "LocalDefense", "World", "China" }
    if names[n] then return n, names[n] end
    return 0
end
function GetCursorPosition() return 0, 0 end
function GetCVar() return "1920x1080" end
function GetAddOnMetadata() return "3.1" end
function IsShiftKeyDown() end
function ShowUIPanel() end
local sent = {}
function SendChatMessage(m) table.insert(sent, m) end
function ChatFrame_OnHyperlinkShow() end
local answers, dll, reply = {}, true, nil
function UnitXP(ns, cmd, id, text)
    if not dll then error("no such function") end
    if cmd == "ping" then return "pong" end
    if cmd == "provider_status" then return '{"lastHttpStatus":200}' end
    if cmd == "last_error" then return "" end
    if cmd == "translate_async" then
        table.insert(answers, '{"id":"' .. id .. '","translation":"' .. (reply or "Nice weather today") .. '","error":""}')
        return "ok"
    end
    if cmd == "poll" then return table.remove(answers, 1) or "" end
    return "ok"
end

for line in io.lines("WoWTranslate.toc") do
    line = string.gsub(line, "%s+$", "")
    if line ~= "" and not string.find(line, "^#") then dofile((string.gsub(line, "\\", "/"))) end
end

local total, failed = 0, 0
local function check(name, got, want)
    total = total + 1
    if got ~= want then
        failed = failed + 1
        print("FAIL " .. name .. "\n   got:  " .. tostring(got) .. "\n   want: " .. tostring(want))
    end
end
local function tick(n)
    for i = 1, n or 3 do
        now = now + 0.5
        local list = {}
        for f, fn in pairs(updates) do if f:IsVisible() then list[f] = fn end end
        for f, fn in pairs(list) do this, arg1 = f, 0.5 fn() end
    end
end
local function click(o, button)
    if o.off then return end
    this, arg1 = o, button or "LeftButton"
    if o.kind == "CheckButton" then if o.checked then o.checked = nil else o.checked = 1 end end
    o.scripts.OnClick()
end
for _, o in ipairs(all) do
    if o.scripts.OnEvent and o.kind == "Frame" then
        for _, ev in ipairs({ "ADDON_LOADED", "PLAYER_LOGIN" }) do event, arg1, this = ev, "WoWTranslate", o o.scripts.OnEvent() end
    end
end
tick(4)

-- something to show
WoWTranslateDict = { ["今天打什么本"] = "which dungeon today?" }
local samples = {
    { "38=2，来个治疗", "38/40 (need 2), a healer please" },
    { "收 http://ph.wt/1 有的密我", "Buying http://ph.wt/1, whisper me" },
    { "안녕하세요 여러분", "Hello everyone" }, { "谢谢大家，明天见", "Thanks everyone, see you tomorrow" },
    { "Привет, кто на ЛК?", "Hi, anyone for LK?" }, { "黑石塔上层，来T和奶", "Upper Blackrock Spire, need a tank and a healer" },
    { "vamos a hacer la mazmorra", "let's do the dungeon" }, { "今晚熔火之心开团", "Molten Core raid tonight" },
}
for _, s in ipairs(samples) do WoWTranslate_CacheSave(s[1], s[2]) end
WoWTranslate_Fixes.Set("hola chicos", "hey guys")
WoWTranslate_Fixes.Set("牛逼", "awesome")
WoWTranslate_Fixes.Set("Sombra", "!skip")
WoWTranslate_SetCustomChannel("China", true, true)

-- --------------------------------------------------------------------- opening
local W = WoWTranslateConfigFrame
WoWTranslate_ToggleConfig()
check("opens", W:IsVisible(), true)
tick(2)
check("faded in", W.alpha, 1)
check("not scaled on a normal screen", W.scale, 1)

local function under(o, root)
    while o do if o == root then return true end o = o.parent end
    return false
end
local function name(o) return o.kind .. " '" .. tostring(o.text or (o.label and o.label.text) or o.tex or "") .. "'" end

local function inspect(key)
    WoWTranslate_ShowConfig(key)
    tick(2)
    local wl, wb, wr, wt = W:Rect()
    local page = W.pages[key]
    local pl, pb, pr, pt = page.panel:Rect()
    local texts = {}
    for _, o in ipairs(all) do
        if under(o, W) and o:IsVisible() then
            local l, b, r, t = o:Rect()
            if l < wl - 2 or r > wr + 2 or b < wb - 2 or t > wt + 2 then
                check(key .. ": inside the window: " .. name(o), string.format("%d %d %d %d", l - wl, b - wb, r - wl, t - wb), "inside")
            end
            if under(o, page.panel) and (l < pl - 1 or r > pr + 1 or b < pb - 1 or t > pt + 1) then
                check(key .. ": inside the panel: " .. name(o), string.format("%d %d %d %d", l - pl, b - pb, r - pl, t - pb), "inside")
            end
            if o.kind == "Text" and o.text and o.text ~= "" then
                table.insert(texts, { o, l, b, math.min(r, l + o:GetStringWidth() + 1), t })
            elseif o.kind == "EditBox" then table.insert(texts, { o, l, b, r, t }) end
            -- a button's text must fit
            if o.label and o.kind == "Button" and type(o.label) == "table" and o.label.text then
                local bl, _, br = o:Rect()
                local tl, _, tr = o.label:Rect()
                if tl < bl or tr > br then check(key .. ": text fits: " .. name(o), tr - tl, br - bl) end
            end
        end
    end
    for i = 1, table.getn(texts) do
        for j = i + 1, table.getn(texts) do
            local a, b = texts[i], texts[j]
            if a[2] < b[4] - 1 and b[2] < a[4] - 1 and a[3] < b[5] - 2 and b[3] < a[5] - 2 then
                check(key .. ": texts apart", name(a[1]) .. " / " .. name(b[1]), "no overlap")
            end
        end
    end
    total = total + 1
end

local function dump(key)
    if not DUMP then return end
    local f = io.open(DUMP .. "/" .. key .. ".txt", "w")
    local l, b, r, t = W:Rect()
    f:write(string.format("WINDOW\t%f\t%f\t%f\t%f\n", l, b, r, t))
    local ORDER = { BACKGROUND = 1, BORDER = 2, ARTWORK = 3, OVERLAY = 4 }
    local function alpha(o) local a = 1 while o do a = a * o.alpha o = o.parent end return a end
    local function walk(frame)
        if not frame.shown then return end
        for layer = 1, 4 do
            for _, o in ipairs(all) do
                if o.parent == frame and o.shown and ORDER[o.layer] == layer then
                    local ol, ob, orr, ot = o:Rect()
                    local c = o.color or { 1, 1, 1, 1 }
                    f:write(string.format("%s\t%f\t%f\t%f\t%f\t%f,%f,%f,%f\t%s\t%s\t%s\t%d\t%s\t%s\n", o.kind, ol, ob, orr, ot,
                        c[1], c[2], c[3], (c[4] or 1) * alpha(o), o.tex or "", o.coord or "", o.just or "CENTER", o.size,
                        o.vjust or "", string.gsub(o.text or "", "\n", " ")))
                end
            end
        end
        if frame.kind == "EditBox" and frame.text then
            local ol, ob, orr, ot = frame:Rect()
            f:write(string.format("Text\t%f\t%f\t%f\t%f\t1,1,1,1\t\t\tLEFT\t10\t\t%s\n", ol + 7, ob, orr - 7, ot, frame.text))
        end
        for _, o in ipairs(all) do if o.parent == frame and not o.layer then walk(o) end end
    end
    walk(W)
    f:close()
end

local KEYS = { "incoming", "outgoing", "channels", "look", "names", "recent", "words", "status" }
WoWTranslate_SetOutgoingEnabled(true)
for _, key in ipairs(KEYS) do inspect(key) dump(key) end

-- -------------------------------------------------------------------- settings
local E, D = W.elements, WoWTranslateDB
local function flips(element, read)
    local before = read()
    click(E[element])
    check(element .. " changes", (read() and true or false), not before)
    click(E[element])
    check(element .. " changes back", (read() and true or false), before and true or false)
end
for _, key in ipairs({ "enabled", "autoDetect", "translateSystemMessages", "disableWhileAfk", "outgoingEnabled", "outgoingPrefixEnabled",
    "showOutgoingButton", "translationColorFollow", "translatePlayerNames", "nameTooltips", "translateGuildNames",
    "playerNameClassColor", "translateGroupFinder", "translateNameplates" }) do
    flips(key, function() return D[key] end)
end
flips("srcKO", function() return D.enabledSourceLangs.ko end)
flips("srcEN", function() return D.enabledSourceLangs.en end)

WoWTranslate_ShowConfig("names")
D.translateNameplates = false
WoWTranslate_RefreshConfigUI()
check("nameplate details need nameplates", E.nameplateGuildOOC.off, true)

-- drop-down
WoWTranslate_ShowConfig("incoming")
click(E.incomingToLang)
local german
for _, o in ipairs(all) do if o.kind == "Button" and o.value == "de" and o:IsVisible() then german = o end end
check("the list opens", german ~= nil, true)
click(german)
check("language chosen", D.incomingToLang .. E.incomingToLang.label.text, "deGerman")
check("the list closes", german:IsVisible() and true or false, false)
D.incomingToLang = "en"

-- look and preview
WoWTranslate_ShowConfig("look")
local lines = W.pages.look.lines
D.replaceMode = true WoWTranslate_RefreshConfigUI()
check("preview: replaced", lines[1].text, "|cFF00FFFF[WT]|r[Guild] |Hplayer:Meilin|h[Meilin]|h: Molten Core raid tonight")
check("preview: three lines", lines[4].text, "")
click(E.replaceMode.buttons[2])
check("line below", D.replaceMode, false)
check("preview: original and translation", lines[1].text, "[Guild] |Hplayer:Meilin|h[Meilin]|h: 今晚熔火之心开团")
dump("look-below")
click(E.replaceMode.buttons[1])
click(E.translationColor) ColorPickerFrame.func()
check("colour picked", D.translationColor, "FF8000")
ColorPickerFrame.cancelFunc()
check("colour cancelled", D.translationColor, "")

-- channels
WoWTranslate_ShowConfig("channels")
local L = W.pages.channels.list
check("channels listed", table.getn(L.items), 15)
click(L.rows[4].incoming)
check("party on", D.incomingChannels.PARTY, true)
click(L.rows[4].incoming)
this, arg1 = L, -1 L.scripts.OnMouseWheel()
check("scrolled to the end", L.offset, 3)
local china = L.rows[12]
check("own rule shown", china.item.name .. tostring(china.reset.shown), "Chinatrue")
click(china.outgoing)
check("own rule changed", WoWTranslate_GetCustomChannel("China").outgoing, false)
click(china.reset)
check("own rule reset", WoWTranslate_GetCustomChannel("China"), nil)
W.pages.channels.add.text = "  Hardcore Chat "
click(W.pages.channels.addButton)
check("channel added", WoWTranslate_GetCustomChannel("hardcore chat") ~= nil, true)

-- recent lines
WoWTranslate_ShowConfig("recent")
local R = W.pages.recent
check("newest first", R.list.items[1][2], "Molten Core raid tonight")
click(R.list.rows[1])
check("line goes to the field", R.edit.text, "Molten Core raid tonight")
WoWTranslate_CacheSave("新的一句", "a new line")          -- arrives while typing
R.edit.text = "MC tonight, come!"
click(R.save)
check("saved for the clicked line", WoWTranslateDict["今晚熔火之心开团"], "MC tonight, come!")
check("used from now on", (WoWTranslate_LookupSync("今晚熔火之心开团")), "MC tonight, come!")

-- my words
WoWTranslate_ShowConfig("words")
local M = W.pages.words
local before = table.getn(M.list.items)
M.from.text, M.to.text = "bom dia", "good morning"
click(M.add)
check("word added", table.getn(M.list.items), before + 1)
D.autoDetect = false
check("own word works in any language", (WoWTranslate_LookupSync("Bom dia!")), "Good morning")
M.from.text, M.to.text = "Schatten", ""
click(M.never)
check("never translated", D.fixes[WoWTranslate_Fixes.Normalize("Schatten")], "!skip")
local label
for i, item in ipairs(M.list.items) do if item.label == "bom dia" then label = i end end
check("shown as typed", label ~= nil, true)
click(M.list.rows[label].remove)
check("removed", (WoWTranslate_LookupSync("Bom dia!")), nil)

-- outgoing test, status
WoWTranslate_ShowConfig("outgoing")
reply = "你好"
W.pages.outgoing.try.text = "hello friend"
click(W.pages.outgoing.tryButton)
tick(4)
check("try it", string.find(W.pages.outgoing.result.text, "你好", 1, true) ~= nil, true)
check("nothing sent to chat", table.getn(sent), 0)
WoWTranslate_ShowConfig("status")
reply = nil
click(W.pages.status.test)
tick(4)
check("server test", string.find(W.pages.status.result.text, "Nice weather today", 1, true) ~= nil, true)
dump("status-tested")
click(W.pages.status.clear)
check("cleared", next(WoWTranslateCache), nil)
check("own words kept", WoWTranslateDict["今晚熔火之心开团"], "MC tonight, come!")
dll = false
click(W.pages.status.reconnect)
check("DLL missing is said", string.find(W.pages.status.rows.dll.text, "Not loaded", 1, true) ~= nil, true)
inspect("status")
dll = true
click(W.pages.status.reconnect)

-- every button and box once, on every page: no errors
for _, key in ipairs(KEYS) do
    WoWTranslate_ShowConfig(key)
    local list = {}
    for _, o in ipairs(all) do if under(o, W.pages[key]) and o:IsVisible() and (o.scripts.OnClick) then table.insert(list, o) end end
    for _, o in ipairs(list) do
        if o.scripts.OnEnter then this = o o.scripts.OnEnter() end
        if o:IsVisible() then local ok, err = pcall(click, o) if not ok then check(key .. ": click " .. name(o), err, nil) end end
        if o.scripts.OnLeave then this = o o.scripts.OnLeave() end
    end
end

-- small screen, slash commands, minimap, close
WoWTranslate_HideConfig()
UIParent.h = 480
SlashCmdList["WOWTRANSLATE"]("chan")
check("/wt chan opens the page", W:IsVisible() and W.pages.channels:IsVisible(), true)
check("fits a small screen", W.scale * 540 <= 480, true)
click(WoWTranslateMinimapButton, "RightButton")
check("minimap closes it", W:IsVisible() and true or false, false)
D.showOutgoingButton = true
WoWTranslate_SetOutgoingButtonVisible(true)
local was = D.outgoingEnabled
click(WoWTranslateOutgoingButton)
check("on-screen button", D.outgoingEnabled, not was)

print(string.format("%d checks, %d failed", total, failed))
if failed > 0 then os.exit(1) end
