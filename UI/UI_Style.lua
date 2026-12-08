-- ============================================================
-- GearSetImprover - UI_Style.lua (WoW Forever)
-- The two looks of GSI's windows:
--   Flat      GSI's own (UI_Shared.lua): flat panels, switches, the
--             class colour.
--   Blizzard  the game's: its panel buttons, check boxes, slider and
--             window border, neutral greys and the game's gold.
-- The style is saved in GearSetImproverDB.windowStyle and takes effect at
-- login (GSI_UI:ApplyStyle): frames are skinned when they are built, so a
-- change shows after the interface reloads. The Settings tab's page for
-- it (GSI_UI:BuildStylePage) draws a sample of each style to choose from.
--
-- The skin functions of UI_Shared.lua ask GSI_UI:GetStyle() and call the
-- Blizz* functions here for what the Blizzard style draws differently;
-- frames and cards differ by their colours only (GSI_UI.THEMES).
-- ============================================================

GSI_UI = GSI_UI or {}
local L = GSI_L

local BACKDROP_TEMPLATE = GSI_UI.BACKDROP_TEMPLATE

-- ------------------------------------------------------------
-- Palettes
-- ------------------------------------------------------------

local function Copy(t)
    local c = {}
    for k, v in pairs(t) do c[k] = (type(v) == "table") and Copy(v) or v end
    return c
end

-- Flat is what UI_Shared.lua defines; kept apart from GSI_UI.THEME, which
-- takes the colours of the style in effect
local FLAT = Copy(GSI_UI.THEME)

local BLIZZARD = Copy(GSI_UI.THEME)
do
    local B = BLIZZARD
    B.bgCanvas        = { 0.05, 0.05, 0.05, 0.95 }
    B.bgSidebar       = { 0.00, 0.00, 0.00, 0.35 }
    B.bgHeader        = { 0.00, 0.00, 0.00, 0.45 }
    B.bgCardTop       = { 0.17, 0.17, 0.17, 0.90 }
    B.bgCardBottom    = { 0.10, 0.10, 0.10, 0.90 }
    B.bgCardHoverTop  = { 0.26, 0.23, 0.14, 0.94 }
    B.bgCardHoverBot  = { 0.17, 0.15, 0.09, 0.92 }
    B.bgInput         = { 0.00, 0.00, 0.00, 0.60 }

    B.borderSubtle    = { 0.50, 0.50, 0.50, 0.50 }
    B.borderSpecular  = { 0.65, 0.65, 0.65, 0.60 }
    B.borderHover     = { 1.00, 0.82, 0.00, 0.80 }

    -- The game's gold (NORMAL_FONT_COLOR) in place of the class colour
    B.accent          = { 1.00, 0.82, 0.00, 1.00 }
    B.accentBright    = { 1.00, 0.90, 0.40, 1.00 }
    B.accentGlow      = { 1.00, 0.82, 0.00, 0.42 }
    B.accentSurface   = { 1.00, 0.82, 0.00, 0.16 }
    B.accentMuted     = { 1.00, 0.82, 0.00, 0.08 }

    B.success         = { 0.10, 1.00, 0.10, 1.00 }
    B.successSurface  = { 0.10, 1.00, 0.10, 0.14 }
    B.successBorder   = { 0.10, 1.00, 0.10, 0.40 }
    B.warning         = { 1.00, 0.50, 0.25, 1.00 }
    B.warningSurface  = { 1.00, 0.50, 0.25, 0.16 }
    B.danger          = { 1.00, 0.20, 0.20, 1.00 }
    B.dangerSurface   = { 1.00, 0.20, 0.20, 0.16 }

    B.textPrimary     = { 1.00, 1.00, 1.00, 1.00 }
    B.textSecondary   = { 0.85, 0.85, 0.85, 1.00 }
    B.textMuted       = { 0.62, 0.62, 0.62, 1.00 }
    -- Headings (CreateText: TITLE, LARGE, CARD_TITLE); Flat has no colour of its own for them
    B.textTitle       = { 1.00, 0.82, 0.00, 1.00 }
end

GSI_UI.THEMES = { flat = FLAT, blizzard = BLIZZARD }
GSI_UI.STYLES = { "flat", "blizzard" }

-- ------------------------------------------------------------
-- The saved style and the one in effect
-- ------------------------------------------------------------

function GSI_UI:GetSavedStyle()
    local s = GearSetImproverDB and GearSetImproverDB.windowStyle
    return (s == "blizzard") and "blizzard" or "flat"
end

function GSI_UI:SetSavedStyle(style)
    if not GearSetImproverDB then GearSetImproverDB = {} end
    GearSetImproverDB.windowStyle = (style == "blizzard") and "blizzard" or nil
end

-- Once, at login (GSI_UI:Initialize): the saved style becomes the one in
-- effect. GSI_UI.THEME takes its colours in place, because every file
-- holds that table; what was skinned Flat before login is skinned again.
function GSI_UI:ApplyStyle()
    if self._styleSettled then return end
    self._styleSettled = true
    local style = self:GetSavedStyle()
    self.style = style
    local restyle = (style ~= "flat")
    if restyle then
        local T = self.THEME
        for key, col in pairs(self.THEMES[style]) do
            local cur = T[key]
            if key ~= "quality" and type(col) == "table" then
                if type(cur) == "table" then
                    cur[1], cur[2], cur[3], cur[4] = col[1], col[2], col[3], col[4]
                else
                    T[key] = Copy(col)
                end
            end
        end
        if self.FontNormal then self.FontNormal:SetTextColor(unpack(T.textSecondary)) end
        if self.FontHighlight then self.FontHighlight:SetTextColor(unpack(T.textPrimary)) end
        if self.FontDisabled then self.FontDisabled:SetTextColor(unpack(T.textMuted)) end
        if self.FontTitle then self.FontTitle:SetTextColor(unpack(T.textTitle or T.textPrimary)) end
        if self.FontLarge then self.FontLarge:SetTextColor(unpack(T.textTitle or T.textPrimary)) end
        if self.FontSmall then self.FontSmall:SetTextColor(unpack(T.textMuted)) end
    end
    self:SettleEarlySkins(restyle)
    -- What the window's shell coloured itself (UI.lua)
    if restyle and self.RestyleShell then self:RestyleShell() end
end

-- Runs fn with `style` as the one the skin functions draw: the samples on
-- the settings page. What is built inside keeps that style afterwards (the
-- skin functions take their colours when they are called).
function GSI_UI:WithStyle(style, fn, ...)
    local before = self._styleOverride
    self._styleOverride = style
    local ok, err = pcall(fn, ...)
    self._styleOverride = before
    if not ok then error(err, 0) end
end

-- ------------------------------------------------------------
-- Blizzard: window border
-- ------------------------------------------------------------

local EDGE_DIALOG = { edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", edgeSize = 32 }
local EDGE_TOOLTIP = { edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 16 }

-- The game's border around a window: the dialog box's around a large one,
-- the tooltip's around a small one (a menu, or a frame whose size is not
-- set yet). It lies outside the frame, so the frame's contents stay where
-- they are; the thin lines of the Flat look go.
function GSI_UI:BlizzWindowBorder(frame)
    if frame.borders then
        for _, tex in pairs(frame.borders) do tex:SetVertexColor(0, 0, 0, 0) end
    end
    frame.SetBorderColor = function() end
    if frame._gsiEdge then return end
    local edge = CreateFrame("Frame", nil, frame, BACKDROP_TEMPLATE)
    if not edge.SetBackdrop then return end
    local big = (frame:GetWidth() or 0) >= 280 and (frame:GetHeight() or 0) >= 150
    local out = big and 9 or 3
    edge:SetPoint("TOPLEFT", frame, "TOPLEFT", -out, out)
    edge:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", out, -out)
    -- over the bars a window lays along its edges (the main window's header and sidebar)
    edge:SetFrameLevel(frame:GetFrameLevel() + 8)
    edge:SetBackdrop(big and EDGE_DIALOG or EDGE_TOOLTIP)
    if not big then edge:SetBackdropBorderColor(0.8, 0.8, 0.8, 1) end
    frame._gsiEdge = edge
end

-- ------------------------------------------------------------
-- Blizzard: buttons
-- ------------------------------------------------------------

-- The part of the 128x32 panel button textures that holds the button
local PANEL_L, PANEL_R, PANEL_T, PANEL_B = 0, 0.625, 0, 0.6875

local function PanelArt(btn, setter, getter, path, grey, blend)
    if not btn[setter] then return end
    if blend then btn[setter](btn, path, blend) else btn[setter](btn, path) end
    local tex = btn[getter] and btn[getter](btn)
    if tex and tex.SetTexCoord then
        tex:SetTexCoord(PANEL_L, PANEL_R, PANEL_T, PANEL_B)
        if tex.SetDesaturated then tex:SetDesaturated(grey and true or false) end
    end
end

-- The game's panel button on any button; grey: without its red, for the
-- buttons that are not the main action
function GSI_UI:BlizzButtonArt(btn, grey)
    PanelArt(btn, "SetNormalTexture", "GetNormalTexture", "Interface\\Buttons\\UI-Panel-Button-Up", grey)
    PanelArt(btn, "SetPushedTexture", "GetPushedTexture", "Interface\\Buttons\\UI-Panel-Button-Down", grey)
    PanelArt(btn, "SetDisabledTexture", "GetDisabledTexture", "Interface\\Buttons\\UI-Panel-Button-Disabled", grey)
    PanelArt(btn, "SetHighlightTexture", "GetHighlightTexture", "Interface\\Buttons\\UI-Panel-Button-Highlight", false, "ADD")
end

-- What SkinButton calls for a button's state (NORMAL, HOVER, PUSHED): the
-- art shows the state, so only the text changes colour
function GSI_UI:BlizzButtonVisual(btn, isRed)
    return function(state)
        -- callers tint the Flat background on hover; it stays unseen here
        if btn.bg then btn.bg:SetVertexColor(0, 0, 0, 0) end
        local fs = btn.GetFontString and btn:GetFontString()
        if not fs then return end
        if btn.IsEnabled and not btn:IsEnabled() then
            fs:SetTextColor(0.5, 0.5, 0.5)
        elseif state == "HOVER" or state == "PUSHED" then
            fs:SetTextColor(1, 1, 1)
        elseif isRed then
            fs:SetTextColor(1, 0.6, 0.6)
        else
            fs:SetTextColor(1, 0.82, 0)
        end
    end
end

-- ------------------------------------------------------------
-- Blizzard: check box and slider
-- ------------------------------------------------------------

function GSI_UI:BlizzSkinCheckbox(cb)
    cb._gsiSkinned = true
    cb:SetSize(24, 24)
    if cb.SetNormalTexture then cb:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up") end
    if cb.SetPushedTexture then cb:SetPushedTexture("Interface\\Buttons\\UI-CheckBox-Down") end
    if cb.SetHighlightTexture then cb:SetHighlightTexture("Interface\\Buttons\\UI-CheckBox-Highlight", "ADD") end
    if cb.SetCheckedTexture then cb:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check") end
    if cb.SetDisabledCheckedTexture then cb:SetDisabledCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check-Disabled") end
    return cb
end

local SLIDER_BAR = {
    bgFile = "Interface\\Buttons\\UI-SliderBar-Background",
    edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
    tile = true, tileSize = 8, edgeSize = 8,
    insets = { left = 3, right = 3, top = 6, bottom = 6 },
}

-- The game's slider bar and thumb. The bar is drawn by the frame the caller
-- made for the Flat track when that frame can hold a backdrop (it already
-- sits behind the slider), else by a frame of its own under the slider.
function GSI_UI:BlizzSkinSlider(slider, sliderBg, width, height)
    slider:SetSize(width, 18)
    slider:SetOrientation("HORIZONTAL")
    slider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    local thumb = slider:GetThumbTexture()
    if thumb and type(thumb) == "table" then
        thumb:SetSize(32, 32)
        thumb:SetVertexColor(1, 1, 1, 1)
    end

    local bar = slider._gsiBar
    if not bar then
        if sliderBg and sliderBg.SetBackdrop then
            bar = sliderBg
            -- what the Flat look drew on it before login
            if bar.bg then bar.bg:SetVertexColor(0, 0, 0, 0) end
            if bar.borders then
                for _, tex in pairs(bar.borders) do tex:SetVertexColor(0, 0, 0, 0) end
            end
            if bar._gsiFill then bar._gsiFill:Hide() end
        else
            if sliderBg then
                sliderBg:SetSize(width, height)
                sliderBg:SetAlpha(0)
            end
            bar = CreateFrame("Frame", nil, slider, BACKDROP_TEMPLATE)
            bar:SetFrameLevel(math.max(0, slider:GetFrameLevel() - 1))
        end
        slider._gsiBar = bar
    end
    bar:ClearAllPoints()
    bar:SetPoint("TOPLEFT", slider, "TOPLEFT", 0, 0)
    bar:SetPoint("BOTTOMRIGHT", slider, "BOTTOMRIGHT", 0, 0)
    if bar.SetBackdrop then bar:SetBackdrop(SLIDER_BAR) end
end

-- ------------------------------------------------------------
-- The settings page: a sample of each style, and the choice
-- ------------------------------------------------------------

local STYLE_INFO = {
    flat = {
        name = L["Flat"],
        text = L["GSI's own look: flat panels, switches, your class colour."],
    },
    blizzard = {
        name = L["Blizzard"],
        text = L["The game's look: its buttons, check boxes and borders."],
    },
}

-- The page is the Settings tab under its title, 748 wide; its content keeps the margins of the other pages
local PAGE_X, PAGE_Y = 18, 2
local CARD_W, CARD_H, CARD_TOP = 344, 330, 34
local SAMPLE_W, SAMPLE_H = 300, 176

-- A small window with one of each control, drawn in `style`. The controls
-- answer the mouse like the real ones and change nothing.
local function BuildSample(parent, style)
    local win = CreateFrame("Frame", nil, parent, BACKDROP_TEMPLATE)
    win:SetSize(SAMPLE_W, SAMPLE_H)
    GSI_UI:WithStyle(style, function()
        GSI_UI:SkinFrame(win, "dialog", true)

        local title = GSI_UI:CreateText(win, "TITLE", L["Gear"], "LEFT")
        title:SetPoint("TOPLEFT", 14, -12)
        local sub = GSI_UI:CreateText(win, "SMALL", L["Worn gear and bags"], "LEFT")
        sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)

        local main = CreateFrame("Button", nil, win, BACKDROP_TEMPLATE)
        main:SetSize(130, 24)
        main:SetPoint("TOPLEFT", sub, "BOTTOMLEFT", 0, -10)
        GSI_UI:SkinButton(main, L["Equip All"], "PRIMARY")
        local other = CreateFrame("Button", nil, win, BACKDROP_TEMPLATE)
        other:SetSize(130, 24)
        other:SetPoint("LEFT", main, "RIGHT", 8, 0)
        GSI_UI:SkinButton(other, L["Check again"], "SECONDARY")

        local function Check(label, checked, anchor, gap)
            local cb = CreateFrame("CheckButton", nil, win, "UICheckButtonTemplate")
            cb:SetSize(28, 20)
            cb:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, gap)
            GSI_UI:SkinCheckbox(cb)
            cb:SetChecked(checked)
            local text = GSI_UI:CreateText(win, "BODY", label, "LEFT")
            text:SetPoint("LEFT", cb, "RIGHT", 6, 0)
            return cb
        end
        local on = Check(L["Show all stats"], true, main, -10)
        local off = Check(L["Alert sound"], false, on, -4)

        local track = CreateFrame("Frame", nil, win, BACKDROP_TEMPLATE)
        track:SetPoint("TOPLEFT", off, "BOTTOMLEFT", 2, -15)
        local slider = CreateFrame("Slider", nil, win)
        slider:SetPoint("TOPLEFT", off, "BOTTOMLEFT", 2, -10)
        GSI_UI:SkinSlider(slider, track, 200, 8)
        slider:SetMinMaxValues(0, 100)
        slider:SetValueStep(1)
        slider:SetValue(40)
    end)
    return win
end

local function Reload()
    if C_UI and C_UI.Reload then C_UI.Reload() elseif ReloadUI then ReloadUI() end
end

-- Builds the page (Settings > Window look) in the frame the Settings tab gives it
function GSI_UI:BuildStylePage(page)
    if page._styleCards then return end
    page._styleCards = {}
    local T = self.THEME

    local intro = self:CreateText(page, "SMALL", L["How GSI's windows look. A change shows after the interface reloads."], "LEFT")
    intro:SetPoint("TOPLEFT", page, "TOPLEFT", PAGE_X, -PAGE_Y)
    intro:SetPoint("RIGHT", page, "RIGHT", -30, 0)
    intro:SetWordWrap(true)

    for i, style in ipairs(self.STYLES) do
        local info = STYLE_INFO[style]
        local card = CreateFrame("Frame", nil, page, BACKDROP_TEMPLATE)
        card:SetSize(CARD_W, CARD_H)
        card:SetPoint("TOPLEFT", page, "TOPLEFT", PAGE_X + (i - 1) * (CARD_W + 12), -CARD_TOP)
        self:SkinFrame(card, "well")
        card.style = style

        card.name = self:CreateText(card, "CARD_TITLE", info.name, "LEFT")
        card.name:SetPoint("TOPLEFT", 14, -12)
        card.state = self:CreatePill(card, L["In use"], "SUCCESS")
        card.state:SetPoint("LEFT", card.name, "RIGHT", 10, 0)
        local text = self:CreateText(card, "SMALL", info.text, "LEFT")
        text:SetPoint("TOPLEFT", card.name, "BOTTOMLEFT", 0, -6)
        text:SetPoint("RIGHT", card, "RIGHT", -14, 0)
        text:SetWordWrap(true)

        card.sample = BuildSample(card, style)
        card.sample:SetPoint("TOP", card, "TOP", 0, -76)

        card.pick = CreateFrame("Button", nil, card, BACKDROP_TEMPLATE)
        card.pick:SetSize(200, 26)
        card.pick:SetPoint("BOTTOM", card, "BOTTOM", 0, 14)
        self:SkinButton(card.pick, L["Use this look"], "PRIMARY")
        card.pick:SetScript("OnClick", function()
            GSI_UI:SetSavedStyle(style)
            GSI_UI:UpdateStylePage(page)
        end)
        page._styleCards[i] = card
    end

    page._styleNote = self:CreateText(page, "BODY", L["Reload the interface to see the chosen look."], "LEFT")
    page._styleNote:SetPoint("TOPLEFT", page, "TOPLEFT", PAGE_X, -CARD_TOP - CARD_H - 16)
    page._styleNote:SetTextColor(unpack(T.warning))
    page._styleReload = CreateFrame("Button", nil, page, BACKDROP_TEMPLATE)
    page._styleReload:SetSize(200, 26)
    page._styleReload:SetPoint("TOPLEFT", page._styleNote, "BOTTOMLEFT", 0, -10)
    self:SkinButton(page._styleReload, L["Reload UI"], "PRIMARY")
    page._styleReload:SetScript("OnClick", Reload)

    self:UpdateStylePage(page)
end

-- Marks the style in effect and the one chosen, and offers the reload when they differ
function GSI_UI:UpdateStylePage(page)
    if not page._styleCards then return end
    local T = self.THEME
    local inUse, saved = self.style or "flat", self:GetSavedStyle()
    for _, card in ipairs(page._styleCards) do
        if card.style == inUse then
            card.state:SetPillStyle(L["In use"], "SUCCESS")
            card.state:Show()
        elseif card.style == saved then
            card.state:SetPillStyle(L["After reload"], "WARNING")
            card.state:Show()
        else
            card.state:Hide()
        end
        card.pick:SetShown(card.style ~= saved)
        if card.SetBorderColor then
            if card.style == saved then
                card:SetBorderColor(T.accent[1], T.accent[2], T.accent[3], 0.85)
            else
                card:SetBorderColor(unpack(T.borderSubtle))
            end
        end
    end
    page._styleNote:SetShown(saved ~= inUse)
    page._styleReload:SetShown(saved ~= inUse)
end
