-- WoWTranslate_Kit.lua
-- The controls the settings window is made of, in the look of BoW-EPGP: dark
-- rounded boxes, gold accents. Drawn by hand, no UI templates, so it looks the
-- same with or without pfUI. Lua 5.0 / WoW 1.12.

WoWTranslate_Kit = {}
local K = WoWTranslate_Kit

local TEX = "Interface\\AddOns\\WoWTranslate\\UI\\Textures\\"
local WHITE = "Interface\\Buttons\\WHITE8X8"

K.GOLD = { 1, 0.82, 0 }
K.GREY = { 0.62, 0.62, 0.64 }
K.DIM = { 0.45, 0.45, 0.48 }
K.LIGHT = { 0.93, 0.93, 0.93 }
-- { background, border }
K.WINDOW = { { 0.03, 0.03, 0.04, 0.97 }, { 0.29, 0.29, 0.32 } }
K.PANEL = { { 0.045, 0.045, 0.055, 1 }, { 0.18, 0.18, 0.2 } }
K.PLAIN = { { 0.08, 0.08, 0.09, 1 }, { 0.2, 0.2, 0.22 } }
K.PLAIN_OVER = { { 0.13, 0.12, 0.1, 1 }, { 0.3, 0.27, 0.18 } }
K.ACCENT = { { 0.16, 0.14, 0.06, 1 }, { 0.42, 0.35, 0.12 } }
K.ACCENT_OVER = { { 0.27, 0.24, 0.1, 1 }, { 0.6, 0.5, 0.18 } }
K.DANGER = { { 0.16, 0.07, 0.07, 1 }, { 0.42, 0.16, 0.16 } }
K.DANGER_OVER = { { 0.3, 0.1, 0.1, 1 }, { 0.6, 0.22, 0.22 } }
K.INPUT = { { 0.02, 0.02, 0.03, 1 }, { 0.27, 0.27, 0.29 } }
K.INPUT_FOCUS = { { 0.02, 0.02, 0.03, 1 }, { 0.6, 0.5, 0.18 } }

-- ---------------------------------------------------------------------------
-- Rounded boxes
-- ---------------------------------------------------------------------------
-- Corner and outline are sized in screen pixels: one UI unit can be less than a
-- pixel, and a line that thin may not be drawn at all.
local boxes = {}

local function PixelOf(frame)
    local _, _, height = string.find(tostring(GetCVar and GetCVar("gxResolution") or ""), "%d+x(%d+)")
    height = tonumber(height)
    local scale = frame:GetEffectiveScale()
    if not height or height <= 0 or not scale or scale <= 0 then return 1 end
    return 768 / (height * scale)
end

local function Between(tx, frame, p1, x1, y1, p2, x2, y2)
    tx:ClearAllPoints()
    tx:SetPoint(p1, frame, p1, x1, y1)
    tx:SetPoint(p2, frame, p2, x2, y2)
end

local function FitBox(frame)
    local px = PixelOf(frame)
    if frame.boxPx and math.abs(frame.boxPx - px) < 0.001 then return end
    frame.boxPx = px
    local r = 6 * px
    for i = 1, 4 do
        frame.boxFill[i]:SetWidth(r) frame.boxFill[i]:SetHeight(r)
        frame.boxLine[i]:SetWidth(r) frame.boxLine[i]:SetHeight(r)
    end
    -- middle column, then the two sides between the corners
    Between(frame.boxFill[5], frame, "TOPLEFT", r, 0, "BOTTOMRIGHT", -r, 0)
    Between(frame.boxFill[6], frame, "TOPLEFT", 0, -r, "BOTTOMLEFT", 0, r)
    Between(frame.boxFill[7], frame, "TOPRIGHT", 0, -r, "BOTTOMRIGHT", 0, r)
    frame.boxFill[6]:SetWidth(r)
    frame.boxFill[7]:SetWidth(r)
    Between(frame.boxLine[5], frame, "TOPLEFT", r, 0, "TOPRIGHT", -r, 0)
    Between(frame.boxLine[6], frame, "BOTTOMLEFT", r, 0, "BOTTOMRIGHT", -r, 0)
    Between(frame.boxLine[7], frame, "TOPLEFT", 0, -r, "BOTTOMLEFT", 0, r)
    Between(frame.boxLine[8], frame, "TOPRIGHT", 0, -r, "BOTTOMRIGHT", 0, r)
    frame.boxLine[5]:SetHeight(px)
    frame.boxLine[6]:SetHeight(px)
    frame.boxLine[7]:SetWidth(px)
    frame.boxLine[8]:SetWidth(px)
end

-- After a scale change.
function K.FitBoxes()
    for i = 1, table.getn(boxes) do FitBox(boxes[i]) end
end

local CORNERS = {
    { "TOPLEFT", 0, 1, 0, 1 }, { "TOPRIGHT", 1, 0, 0, 1 },
    { "BOTTOMLEFT", 0, 1, 1, 0 }, { "BOTTOMRIGHT", 1, 0, 1, 0 },
}

-- Give a frame a rounded box; frame:Look(K.ACCENT) recolours it.
function K.Box(frame, look)
    frame.boxFill, frame.boxLine = {}, {}
    for i = 1, 4 do
        local c = CORNERS[i]
        local fill = frame:CreateTexture(nil, "BACKGROUND")
        fill:SetTexture(TEX .. "roundfill")
        fill:SetTexCoord((3 + i) / 8, (4 + i) / 8, 0, 1)
        fill:SetPoint(c[1], frame, c[1], 0, 0)
        frame.boxFill[i] = fill
        local line = frame:CreateTexture(nil, "BORDER")
        line:SetTexture(TEX .. "roundring")
        line:SetTexCoord(c[2], c[3], c[4], c[5])
        line:SetPoint(c[1], frame, c[1], 0, 0)
        frame.boxLine[i] = line
    end
    for i = 5, 7 do
        frame.boxFill[i] = frame:CreateTexture(nil, "BACKGROUND")
        frame.boxFill[i]:SetTexture(WHITE)
    end
    for i = 5, 8 do
        frame.boxLine[i] = frame:CreateTexture(nil, "BORDER")
        frame.boxLine[i]:SetTexture(WHITE)
    end
    function frame:Look(colors)
        local bg, line = colors[1], colors[2]
        for i = 1, 7 do self.boxFill[i]:SetVertexColor(bg[1], bg[2], bg[3], bg[4] or 1) end
        for i = 1, 8 do self.boxLine[i]:SetVertexColor(line[1], line[2], line[3], 1) end
    end
    FitBox(frame)
    table.insert(boxes, frame)
    frame:Look(look or K.PANEL)
    return frame
end

-- ---------------------------------------------------------------------------
-- Texts, icons, tooltips
-- ---------------------------------------------------------------------------
function K.Text(parent, x, y, text, color, font)
    local fs = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    if x then fs:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y) end
    fs:SetJustifyH("LEFT")
    color = color or K.LIGHT
    fs:SetTextColor(color[1], color[2], color[3])
    fs:SetText(text or "")
    return fs
end

-- One line of a given width; what does not fit is cut.
function K.Line(parent, x, y, width, color, font)
    local fs = K.Text(parent, x, y, "", color, font)
    fs:SetWidth(width)
    fs:SetHeight(13)
    return fs
end

-- Several lines, wrapped at width.
function K.Para(parent, x, y, width, height, text, color)
    local fs = K.Text(parent, x, y, text, color or K.GREY)
    fs:SetWidth(width)
    fs:SetHeight(height)
    fs:SetJustifyV("TOP")
    return fs
end

-- Small capitals above a group of controls, with a thin line after it.
function K.Section(parent, x, y, text, width)
    local fs = K.Text(parent, x, y, string.upper(text), K.DIM)
    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetTexture(1, 1, 1, 0.07)
    line:SetHeight(1)
    line:SetPoint("LEFT", fs, "RIGHT", 8, 0)
    line:SetPoint("RIGHT", parent, "TOPLEFT", x + width, y - 6)
    return fs
end

function K.Icon(parent, name, size)
    local icon = parent:CreateTexture(nil, "ARTWORK")
    icon:SetTexture("Interface\\Icons\\" .. name)
    icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    icon:SetWidth(size)
    icon:SetHeight(size)
    return icon
end

local function ShowTip(frame)
    if not frame.tip then return end
    GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
    GameTooltip:SetText(frame.tipTitle or "", 1, 0.82, 0)
    GameTooltip:AddLine(frame.tip, 0.93, 0.93, 0.93, 1)
    GameTooltip:Show()
end

local function HideTip(frame)
    if frame.tip then GameTooltip:Hide() end
end

-- ---------------------------------------------------------------------------
-- Buttons
-- ---------------------------------------------------------------------------
function K.Button(parent, label, width, onClick, look, over)
    local b = CreateFrame("Button", nil, parent)
    b:SetWidth(width)
    b:SetHeight(22)
    b.look, b.over = look or K.ACCENT, over or K.ACCENT_OVER
    K.Box(b, b.look)
    b.label = K.Text(b, nil, nil, label, look == K.DANGER and { 1, 0.55, 0.55 } or K.GOLD)
    b.label:SetPoint("CENTER", b, "CENTER", 0, 0)
    b:SetScript("OnEnter", function() this:Look(this.over) ShowTip(this) end)
    b:SetScript("OnLeave", function() this:Look(this.look) HideTip(this) end)
    b:SetScript("OnClick", function() if onClick then onClick(this) end end)
    return b
end

function K.CloseButton(parent, onClick)
    local b = K.Button(parent, "X", 18, onClick, K.DANGER, K.DANGER_OVER)
    b:SetHeight(18)
    return b
end

-- A row of joined choices: { { value, label, width }, ... }
function K.Segments(parent, choices, get, set)
    local s = CreateFrame("Frame", nil, parent)
    s:SetHeight(22)
    s.buttons = {}
    local x = 0
    for i = 1, table.getn(choices) do
        local value = choices[i][1]
        local b = K.Button(s, choices[i][2], choices[i][3], function() set(value) end, K.PLAIN, K.PLAIN_OVER)
        b:SetPoint("LEFT", s, "LEFT", x, 0)
        b.value = value
        x = x + choices[i][3] + 4
        s.buttons[i] = b
    end
    s:SetWidth(x)
    function s:Paint()
        local now = get()
        for i = 1, table.getn(self.buttons) do
            local b = self.buttons[i]
            local on = b.value == now
            b.look, b.over = on and K.ACCENT or K.PLAIN, on and K.ACCENT_OVER or K.PLAIN_OVER
            b:Look(b.look)
            local c = on and K.GOLD or K.GREY
            b.label:SetTextColor(c[1], c[2], c[3])
        end
    end
    return s
end

-- ---------------------------------------------------------------------------
-- Tick box
-- ---------------------------------------------------------------------------
function K.Check(parent, label, get, set, tip)
    local c = CreateFrame("CheckButton", nil, parent)
    c:SetWidth(18)
    c:SetHeight(18)
    local rim = c:CreateTexture(nil, "ARTWORK")
    rim:SetTexture(WHITE)
    rim:SetWidth(14) rim:SetHeight(14)
    rim:SetPoint("LEFT", c, "LEFT", 0, 0)
    local inner = c:CreateTexture(nil, "OVERLAY")
    inner:SetTexture(WHITE)
    inner:SetVertexColor(0.1, 0.09, 0.05, 1)
    inner:SetWidth(12) inner:SetHeight(12)
    inner:SetPoint("CENTER", rim, "CENTER", 0, 0)
    -- on a child frame: which of two textures in one layer is on top is not
    -- defined in 1.12
    local top = CreateFrame("Frame", nil, c)
    top:SetAllPoints(c)
    c.tick = top:CreateTexture(nil, "OVERLAY")
    c.tick:SetTexture(TEX .. "tick")
    c.tick:SetVertexColor(1, 0.82, 0)
    c.tick:SetWidth(14) c.tick:SetHeight(14)
    c.tick:SetPoint("CENTER", rim, "CENTER", 0, 0)

    c.text = K.Text(c, nil, nil, label or "")
    c.text:SetPoint("LEFT", c, "RIGHT", 3, 0)
    -- the label can be clicked too
    if label and label ~= "" then
        c:SetHitRectInsets(0, -((c.text:GetStringWidth() or 0) + 5), 0, 0)
    end
    c.tipTitle, c.tip = label, tip

    local function Rim(over)
        if c.locked then rim:SetVertexColor(0.35, 0.33, 0.28, 1) return end
        rim:SetVertexColor(1, over and 0.92 or 0.78, over and 0.6 or 0.35, over and 1 or 0.9)
    end
    Rim(false)
    c.get, c.set = get, set
    function c:Paint()
        local on = self.get() and true or false
        self:SetChecked(on and 1 or nil)
        if on then self.tick:Show() else self.tick:Hide() end
    end
    -- greyed out and not clickable while another setting makes it pointless
    function c:Allow(on)
        self.locked = not on
        if on then self:Enable() else self:Disable() end
        local color = on and K.LIGHT or K.DIM
        self.text:SetTextColor(color[1], color[2], color[3])
        self.tick:SetVertexColor(on and 1 or 0.45, on and 0.82 or 0.42, on and 0 or 0.35)
        Rim(false)
    end
    c:SetScript("OnClick", function()
        this.set(this:GetChecked() and true or false)
        this:Paint()
    end)
    c:SetScript("OnEnter", function() Rim(true) ShowTip(this) end)
    c:SetScript("OnLeave", function() Rim(false) HideTip(this) end)
    return c
end

-- ---------------------------------------------------------------------------
-- Text field
-- ---------------------------------------------------------------------------
-- onChange(text) while typing, onEnter(text) on Enter. get (optional) fills it
-- on Paint, unless the player is typing in it.
function K.Edit(parent, width, onChange, onEnter, get)
    local e = CreateFrame("EditBox", nil, parent)
    e:SetWidth(width)
    e:SetHeight(22)
    e:SetAutoFocus(false)
    e:SetFontObject(GameFontHighlightSmall)
    e:SetTextInsets(7, 7, 0, 0)
    e:SetMaxLetters(240)
    K.Box(e, K.INPUT)
    e:SetScript("OnEscapePressed", function() this:ClearFocus() end)
    e:SetScript("OnEnterPressed", function()
        this:ClearFocus()
        if onEnter then onEnter(this:GetText() or "") end
    end)
    e:SetScript("OnEditFocusGained", function() this.typing = true this:Look(K.INPUT_FOCUS) end)
    e:SetScript("OnEditFocusLost", function() this.typing = nil this:Look(K.INPUT) end)
    e:SetScript("OnTextChanged", function()
        if onChange and this.typing then onChange(this:GetText() or "") end
    end)
    K.ChatFont(e)
    function e:Paint()
        if get and not self.typing then self:SetText(get() or "") end
    end
    return e
end

-- The font the player's chat uses: it is the one that can show Chinese,
-- Japanese or Korean, if any can.
-- Chat addons set it at login, so it is looked up each time the window opens.
local chatTexts = {}
function K.ChatFont(object, size)
    table.insert(chatTexts, { object, size or 11 })
end
function K.ApplyChatFont()
    local file = DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.GetFont and DEFAULT_CHAT_FRAME:GetFont()
    if type(file) ~= "string" or file == "" then return end
    for i = 1, table.getn(chatTexts) do chatTexts[i][1]:SetFont(file, chatTexts[i][2]) end
end

-- ---------------------------------------------------------------------------
-- Drop-down
-- ---------------------------------------------------------------------------
local menu, catcher

function K.CloseMenu()
    if menu then menu:Hide() catcher:Hide() end
end

local function OpenMenu(owner, choices, current, pick)
    if not menu then
        -- a click anywhere else closes the list
        catcher = CreateFrame("Button", nil, UIParent)
        catcher:SetFrameStrata("FULLSCREEN")
        catcher:SetAllPoints(UIParent)
        catcher:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        catcher:SetScript("OnClick", K.CloseMenu)
        menu = CreateFrame("Frame", nil, UIParent)
        menu:SetFrameStrata("FULLSCREEN_DIALOG")
        menu:EnableMouse(true)
        K.Box(menu, K.WINDOW)
        menu.rows = {}
    end
    menu.owner = owner
    menu:SetScale(owner:GetEffectiveScale() / UIParent:GetEffectiveScale())
    local count = table.getn(choices)
    for i = 1, math.max(count, table.getn(menu.rows)) do
        local row = menu.rows[i]
        if not row then
            row = CreateFrame("Button", nil, menu)
            row:SetHeight(19)
            row:SetPoint("TOPLEFT", menu, "TOPLEFT", 3, -4 - (i - 1) * 19)
            row:SetPoint("RIGHT", menu, "RIGHT", -3, 0)
            row.over = row:CreateTexture(nil, "BACKGROUND")
            row.over:SetTexture(1, 0.82, 0, 0.14)
            row.over:SetAllPoints(row)
            row.over:Hide()
            row.label = K.Text(row, nil, nil, "")
            row.label:SetPoint("LEFT", row, "LEFT", 7, 0)
            row:SetScript("OnEnter", function() this.over:Show() end)
            row:SetScript("OnLeave", function() this.over:Hide() end)
            row:SetScript("OnClick", function()
                local value, onPick = this.value, menu.pick
                K.CloseMenu()
                onPick(value)
            end)
            menu.rows[i] = row
        end
        if choices[i] then
            row.value = choices[i][1]
            row.label:SetText(choices[i][2])
            local c = row.value == current and K.GOLD or K.LIGHT
            row.label:SetTextColor(c[1], c[2], c[3])
            row.over:Hide()
            row:Show()
        else
            row:Hide()
        end
    end
    menu.pick = pick
    menu:SetWidth(owner:GetWidth())
    menu:SetHeight(count * 19 + 8)
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT", owner, "BOTTOMLEFT", 0, -2)
    catcher:Show()
    menu:Show()
    K.FitBoxes()
end

-- choices: { { value, label }, ... }
function K.Dropdown(parent, width, choices, get, set)
    local b
    b = K.Button(parent, "", width, function()
        OpenMenu(b, choices, get(), function(value) set(value) b:Paint() end)
    end)
    b.label:ClearAllPoints()
    b.label:SetPoint("LEFT", b, "LEFT", 9, 0)
    b.label:SetTextColor(K.LIGHT[1], K.LIGHT[2], K.LIGHT[3])
    local arrow = b:CreateTexture(nil, "OVERLAY")
    arrow:SetTexture(TEX .. "caret")
    arrow:SetVertexColor(1, 0.78, 0.35)
    arrow:SetWidth(14) arrow:SetHeight(14)
    arrow:SetPoint("RIGHT", b, "RIGHT", -4, 0)
    function b:Paint()
        local now = get()
        for i = 1, table.getn(choices) do
            if choices[i][1] == now then self.label:SetText(choices[i][2]) return end
        end
        self.label:SetText(tostring(now or ""))
    end
    return b
end

-- ---------------------------------------------------------------------------
-- Colour field
-- ---------------------------------------------------------------------------
function K.HexToRGB(hex)
    if type(hex) ~= "string" or not string.find(hex, "^%x%x%x%x%x%x$") then return nil end
    return tonumber(string.sub(hex, 1, 2), 16) / 255,
        tonumber(string.sub(hex, 3, 4), 16) / 255,
        tonumber(string.sub(hex, 5, 6), 16) / 255
end

-- get() returns "RRGGBB", or "" for "no colour of its own" (then none is shown).
function K.Color(parent, none, get, set)
    local b
    b = K.Button(parent, "", 108, function()
        local before = get()
        local r, g, bl = K.HexToRGB(before)
        if not r then r, g, bl = 1, 1, 1 end
        local pick = ColorPickerFrame
        pick.hasOpacity = false
        pick.func, pick.cancelFunc = nil, nil      -- not while the start colour is set
        pick.previousValues = { r, g, bl }
        pick:SetColorRGB(r, g, bl)
        pick.func = function()
            local nr, ng, nb = ColorPickerFrame:GetColorRGB()
            set(string.format("%02X%02X%02X", math.floor(nr * 255 + 0.5), math.floor(ng * 255 + 0.5), math.floor(nb * 255 + 0.5)))
        end
        pick.cancelFunc = function() set(before) end
        pick:SetFrameStrata("FULLSCREEN_DIALOG")
        ShowUIPanel(pick)
    end, K.PLAIN, K.PLAIN_OVER)
    b.swatch = b:CreateTexture(nil, "ARTWORK")
    b.swatch:SetWidth(14) b.swatch:SetHeight(12)
    b.swatch:SetPoint("LEFT", b, "LEFT", 7, 0)
    b.label:ClearAllPoints()
    b.label:SetPoint("LEFT", b, "LEFT", 28, 0)
    b.label:SetTextColor(K.LIGHT[1], K.LIGHT[2], K.LIGHT[3])
    function b:Paint()
        local hex = get()
        local r, g, bl = K.HexToRGB(hex)
        if r then
            self.swatch:SetTexture(r, g, bl, 1)
            self.label:SetText("#" .. string.upper(hex))
        else
            self.swatch:SetTexture(0.3, 0.3, 0.32, 1)
            self.label:SetText(none)
        end
    end
    return b
end

-- ---------------------------------------------------------------------------
-- List
-- ---------------------------------------------------------------------------
-- A fixed number of rows over any number of items, with mouse wheel and a slim
-- bar. build(row) makes a row's parts once, fill(row, item) shows an item.
function K.List(parent, x, y, width, count, rowHeight, build, fill)
    local L = CreateFrame("Frame", nil, parent)
    L:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    L:SetWidth(width)
    L:SetHeight(count * rowHeight)
    L.items, L.offset, L.rows = {}, 0, {}

    for i = 1, count do
        local row = CreateFrame("Button", nil, L)
        row:SetHeight(rowHeight)
        row:SetPoint("TOPLEFT", L, "TOPLEFT", 0, -(i - 1) * rowHeight)
        row:SetWidth(width - 12)
        row.back = row:CreateTexture(nil, "BACKGROUND")
        row.back:SetAllPoints(row)
        row.stripe = math.mod(i, 2) == 0 and 0.025 or 0
        row:SetScript("OnEnter", function() this.back:SetTexture(1, 0.82, 0, 0.08) end)
        row:SetScript("OnLeave", function() this:PaintBack() end)
        function row:PaintBack()
            if self.picked then self.back:SetTexture(1, 0.82, 0, 0.16)
            else self.back:SetTexture(1, 1, 1, self.stripe) end
        end
        build(row)
        L.rows[i] = row
    end

    local track = CreateFrame("Button", nil, L)
    track:SetWidth(8)
    track:SetHeight(count * rowHeight)
    track:SetPoint("TOPRIGHT", L, "TOPRIGHT", 0, 0)
    local trackTex = track:CreateTexture(nil, "BACKGROUND")
    trackTex:SetTexture(1, 1, 1, 0.06)
    trackTex:SetWidth(4)
    trackTex:SetHeight(count * rowHeight)
    trackTex:SetPoint("TOP", track, "TOP", 0, 0)
    local thumb = CreateFrame("Button", nil, track)
    thumb:SetWidth(8)
    local thumbTex = thumb:CreateTexture(nil, "ARTWORK")
    thumbTex:SetTexture(1, 0.78, 0.35, 0.6)
    thumbTex:SetWidth(4)
    thumbTex:SetPoint("TOP", thumb, "TOP", 0, 0)
    thumbTex:SetPoint("BOTTOM", thumb, "BOTTOM", 0, 0)
    local full = count * rowHeight

    local function Most() return math.max(0, table.getn(L.items) - count) end
    local function CursorY()
        local _, cy = GetCursorPosition()
        return cy / L:GetEffectiveScale()
    end

    function L:Paint()
        if self.offset > Most() then self.offset = Most() end
        for i = 1, count do
            local item, row = self.items[i + self.offset], self.rows[i]
            if item then
                row.item, row.picked = item, nil
                fill(row, item)
                row:PaintBack()
                row:Show()
            else
                row.item = nil
                row:Hide()
            end
        end
        if Most() > 0 then
            local size = math.max(18, full * count / table.getn(self.items))
            thumb.span = full - size
            thumb:SetHeight(size)
            thumb:ClearAllPoints()
            thumb:SetPoint("TOP", track, "TOP", 0, -thumb.span * self.offset / Most())
            track:Show()
        else
            track:Hide()
        end
    end
    function L:Set(items)
        self.items = items
        self:Paint()
    end
    function L:Scroll(offset)
        offset = math.max(0, math.min(Most(), offset))
        if offset ~= self.offset then
            self.offset = offset
            self:Paint()
        end
    end

    L:EnableMouseWheel(true)
    L:SetScript("OnMouseWheel", function() L:Scroll(L.offset - arg1 * 3) end)
    track:SetScript("OnClick", function()
        L:Scroll(L.offset + (CursorY() > (thumb:GetTop() or 0) and -count or count))
    end)
    thumb:SetScript("OnMouseDown", function() this.fromY, this.fromOffset = CursorY(), L.offset end)
    thumb:SetScript("OnMouseUp", function() this.fromY = nil end)
    thumb:SetScript("OnHide", function() this.fromY = nil end)
    thumb:SetScript("OnUpdate", function()
        if this.fromY and this.span > 0 then
            L:Scroll(math.floor(this.fromOffset + (this.fromY - CursorY()) / this.span * Most() + 0.5))
        end
    end)
    return L
end
