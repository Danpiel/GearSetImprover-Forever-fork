-- ============================================================================
-- GearSetImprover (GSI) -- UI_Shared.lua (WoW Forever)
-- Premium Design System: "iOS Liquid Glass & Bento Precision"
-- Inspiriert von Apple iOS / macOS Liquid Glass & Bento-Ästhetik
-- ============================================================================

GSI_UI = GSI_UI or {}

local L = GSI_L

local GetItemInfo = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo or function() return nil end
local GetItemInfoInstant = (C_Item and C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant or function() return nil end
local BackdropTemplateMixin = _G.BackdropTemplateMixin
local BACKDROP_TEMPLATE = BackdropTemplateMixin and "BackdropTemplate" or nil
GSI_UI.BACKDROP_TEMPLATE = BACKDROP_TEMPLATE

-- ----------------------------------------------------------------------------
-- COMBAT: GSI's windows stay free to open and close
-- The Disenchant buttons (Clean-up tab and its rows, merchant panel, Disenchant
-- warning) are SecureActionButtonTemplate. A frame with such a child is
-- protected itself, so in combat the game blocked Show/Hide of the main window
-- (X, ESC, /gsi, minimap button, Character tab) with "Interface action failed
-- because of an AddOn". When combat starts (PLAYER_REGEN_DISABLED still allows
-- it) these buttons move to a hidden holder; they come back when it ends.
-- Nobody can disenchant in combat anyway.
-- ----------------------------------------------------------------------------
local function InCombat()
    return (InCombatLockdown and InCombatLockdown()) and true or false
end

local secureButtons = {}   -- button -> onChange(button, parked) or true
local afterCombat = {}     -- functions to run when combat ends
local pendingShown = {}    -- window -> shown, asked for while it was protected
local securePark = CreateFrame("Frame", "GSI_SecureButtonPark", UIParent)
securePark:Hide()

local function ParkSecureButton(btn)
    if btn._gsiPark then return end
    local points = {}
    for i = 1, btn:GetNumPoints() do points[i] = { btn:GetPoint(i) } end
    btn._gsiPark = { parent = btn:GetParent(), points = points, shown = btn:IsShown(),
                     strata = btn:GetFrameStrata(), level = btn:GetFrameLevel() }
    btn:ClearAllPoints()
    btn:SetParent(securePark)
end

local function RestoreSecureButton(btn)
    local p = btn._gsiPark
    if not p then return end
    btn._gsiPark = nil
    btn:SetParent(p.parent)
    btn:ClearAllPoints()
    for _, pt in ipairs(p.points) do btn:SetPoint(unpack(pt)) end
    btn:SetFrameStrata(p.strata)
    btn:SetFrameLevel(p.level)
    btn:SetShown(p.shown)
end

local function NotifyParked(btn, cb, parked)
    if type(cb) == "function" then pcall(cb, btn, parked) end
end

-- A secure button inside one of GSI's windows: it leaves the window for the
-- length of every combat. onChange(button, parked) runs after it left (true)
-- and after it came back (false), e.g. to lay out what is anchored to it.
function GSI_UI:RegisterCombatSecureButton(btn, onChange)
    if not btn then return end
    secureButtons[btn] = onChange or true
end

function GSI_UI:IsSecureButtonParked(btn)
    return (btn and btn._gsiPark ~= nil) and true or false
end

-- Runs fn now, or when combat ends when protected frames cannot change now
-- (creating and placing a secure button).
function GSI_UI:WhenOutOfCombat(fn)
    if not InCombat() then
        fn()
    else
        afterCombat[#afterCombat + 1] = fn
    end
end

-- Shows or hides one of GSI's windows. When it is still protected in combat
-- (a secure child that is not registered above), the change waits for the
-- end of combat instead of failing; returns false then.
function GSI_UI:SetWindowShown(frame, show)
    if not frame then return false end
    show = show and true or false
    if InCombat() and frame.IsProtected and frame:IsProtected() then
        pendingShown[frame] = show
        if not (GearSetImproverDB and GearSetImproverDB.disableChatOutput) then
            print(L["|cff00ff00[GearSetImprover]|r |cffff8800In combat: the window will open or close when combat ends.|r"])
        end
        return false
    end
    pendingShown[frame] = nil
    frame:SetShown(show)
    return true
end

local combatWatcher = CreateFrame("Frame")
combatWatcher:RegisterEvent("PLAYER_REGEN_DISABLED")
combatWatcher:RegisterEvent("PLAYER_REGEN_ENABLED")
combatWatcher:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then
        for btn, cb in pairs(secureButtons) do
            if pcall(ParkSecureButton, btn) then NotifyParked(btn, cb, true) end
        end
        return
    end
    for btn, cb in pairs(secureButtons) do
        if btn._gsiPark and pcall(RestoreSecureButton, btn) then NotifyParked(btn, cb, false) end
    end
    local queued = afterCombat
    afterCombat = {}
    for _, fn in ipairs(queued) do
        local ok, err = pcall(fn)
        if not ok and GSI_Logger and GSI_Logger.Add then GSI_Logger:Add("after combat: " .. tostring(err)) end
    end
    for frame, show in pairs(pendingShown) do
        pendingShown[frame] = nil
        frame:SetShown(show)
    end
end)

local function SafeGetItemIcon(item)
    if _G.GSI_GetItemIcon then return _G.GSI_GetItemIcon(item) end
    if not item then return "Interface\\Icons\\INV_Misc_QuestionMark" end
    if type(item) == "table" and C_Item and C_Item.GetItemIcon then
        local ok, icon = pcall(C_Item.GetItemIcon, item)
        if ok and icon then return icon end
    end
    if C_Item and C_Item.GetItemIconByID then
        local ok, icon = pcall(C_Item.GetItemIconByID, item)
        if ok and icon then return icon end
    end
    local instantFn = (C_Item and C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant
    if instantFn then
        local ok, _, _, _, _, icon = pcall(instantFn, item)
        if ok and icon then return icon end
    end
    local infoFn = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo
    if infoFn then
        local ok, _, _, _, _, _, _, _, _, _, icon = pcall(infoFn, item)
        if ok and icon then return icon end
    end
    return "Interface\\Icons\\INV_Misc_QuestionMark"
end

-- ----------------------------------------------------------------------------
-- 1. PIXEL-PERFECT ENGINE & GRADIENT COMPATIBILITY
-- ----------------------------------------------------------------------------
function GSI_UI:GetPixelScale()
    local screenHeight = select(2, GetPhysicalScreenSize())
    if not screenHeight or screenHeight == 0 then screenHeight = 1080 end
    local uiScale = (UIParent and UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()) or 1.0
    return (768.0 / screenHeight) / math.max(0.01, uiScale)
end

function GSI_UI:PP(pixels)
    if self ~= GSI_UI then pixels = self; self = GSI_UI end
    return (pixels or 1) * self:GetPixelScale()
end

function GSI_UI:SetGradient(texture, orientation, r1, g1, b1, a1, r2, g2, b2, a2)
    if self ~= GSI_UI then
        texture, orientation, r1, g1, b1, a1, r2, g2, b2, a2 = self, texture, orientation, r1, g1, b1, a1, r2, g2, b2
        self = GSI_UI
    end
    if not texture then return end
    a1 = a1 or 1.0
    a2 = a2 or 1.0
    if texture.SetGradient and CreateColor then
        pcall(function()
            texture:SetGradient(orientation, CreateColor(r1, g1, b1, a1), CreateColor(r2, g2, b2, a2))
        end)
    elseif texture.SetGradientAlpha then
        pcall(function()
            texture:SetGradientAlpha(orientation, r1, g1, b1, a1, r2, g2, b2, a2)
        end)
    else
        texture:SetVertexColor(r1, g1, b1, a1)
    end
end

-- ----------------------------------------------------------------------------
-- 2. DYNAMIC CLASS COLOR HELPER
-- ----------------------------------------------------------------------------
function GSI_UI:GetClassColor()
    local class = select(2, UnitClass("player")) or "WARRIOR"
    local c = (CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[class]) or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[class])
    local r = c and c.r or 1.00
    local g = c and c.g or 0.78
    local b = c and c.b or 0.20
    local hex = string.format("%02x%02x%02x", math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
    return r, g, b, hex
end

-- ----------------------------------------------------------------------------
-- 3. DESIGN TOKENS (GSI_UI.THEME)
-- ----------------------------------------------------------------------------
local cr, cg, cb = GSI_UI:GetClassColor()

GSI_UI.ICONS = {
    GEAR     = "Interface\\AddOns\\GearSetImprover\\Textures\\Icons\\ic_gear.tga",
    RECS     = "Interface\\AddOns\\GearSetImprover\\Textures\\Icons\\ic_recs.tga",
    WEIGHTS  = "Interface\\AddOns\\GearSetImprover\\Textures\\Icons\\ic_weights.tga",
    MACROS   = "Interface\\AddOns\\GearSetImprover\\Textures\\Icons\\ic_macros.tga",
    JUNK     = "Interface\\AddOns\\GearSetImprover\\Textures\\Icons\\ic_junk.tga",
    SETTINGS = "Interface\\AddOns\\GearSetImprover\\Textures\\Icons\\ic_settings.tga",
    CLOSE    = "Interface\\AddOns\\GearSetImprover\\Textures\\Icons\\ic_close.tga",
    LOCK     = "Interface\\AddOns\\GearSetImprover\\Textures\\Icons\\ic_lock.tga",
    LOCK_OPEN = "Interface\\AddOns\\GearSetImprover\\Textures\\Icons\\ic_lock_open.tga",
}

GSI_UI.TEX = {
    SQUIRCLE24        = "Interface\\AddOns\\GearSetImprover\\Textures\\iOS\\Squircle24.tga",
    SQUIRCLE24_BORDER = "Interface\\AddOns\\GearSetImprover\\Textures\\iOS\\Squircle24Border.tga",
    SQUIRCLE16        = "Interface\\AddOns\\GearSetImprover\\Textures\\iOS\\Squircle16.tga",
    SQUIRCLE16_BORDER = "Interface\\AddOns\\GearSetImprover\\Textures\\iOS\\Squircle16Border.tga",
    SQUIRCLE10        = "Interface\\AddOns\\GearSetImprover\\Textures\\iOS\\Squircle10.tga",
    SQUIRCLE10_BORDER = "Interface\\AddOns\\GearSetImprover\\Textures\\iOS\\Squircle10Border.tga",
    PILL              = "Interface\\AddOns\\GearSetImprover\\Textures\\iOS\\Pill.tga",
    PILL_BORDER       = "Interface\\AddOns\\GearSetImprover\\Textures\\iOS\\PillBorder.tga",
    CIRCLE            = "Interface\\AddOns\\GearSetImprover\\Textures\\iOS\\Circle.tga",
    RADIAL_GLOW       = "Interface\\AddOns\\GearSetImprover\\Textures\\iOS\\RadialGlow.tga",
    SOFT_SHADOW       = "Interface\\AddOns\\GearSetImprover\\Textures\\iOS\\SoftShadow.tga",
    GLASS_SHEEN       = "Interface\\AddOns\\GearSetImprover\\Textures\\iOS\\GlassSheen.tga",
}

GSI_UI.THEME = {
    -- iOS Liquid Glass Surface Hierarchy (Translucent Midnight Glass)
    bgCanvas        = { 0.052, 0.058, 0.084, 0.91 },
    bgSidebar       = { 0.078, 0.088, 0.122, 0.72 },
    bgHeader        = { 0.086, 0.096, 0.132, 0.62 },
    bgCardTop       = { 0.132, 0.146, 0.196, 0.78 },
    bgCardBottom    = { 0.092, 0.102, 0.142, 0.74 },
    bgCardHoverTop  = { 0.175, 0.192, 0.254, 0.88 },
    bgCardHoverBot  = { 0.122, 0.136, 0.188, 0.84 },
    bgInput         = { 0.042, 0.048, 0.068, 0.86 },

    -- Glass Rim Borders & Specular Top Lighting
    borderSubtle    = { 1.000, 1.000, 1.000, 0.11 },
    borderSpecular  = { 1.000, 1.000, 1.000, 0.26 },
    borderHover     = { 1.000, 1.000, 1.000, 0.36 },

    -- Dynamic Class Accents
    accent          = { cr, cg, cb, 1.00 },
    accentBright    = { math.min(1, cr + 0.18), math.min(1, cg + 0.18), math.min(1, cb + 0.18), 1.00 },
    accentGlow      = { cr, cg, cb, 0.42 },
    accentSurface   = { cr, cg, cb, 0.18 },
    accentMuted     = { cr, cg, cb, 0.09 },

    -- Semantic Status Colors (iOS System Palette)
    success         = { 0.188, 0.820, 0.345, 1.00 }, -- #30D158 (iOS Green)
    successSurface  = { 0.188, 0.820, 0.345, 0.16 },
    successBorder   = { 0.188, 0.820, 0.345, 0.42 },
    warning         = { 1.000, 0.624, 0.039, 1.00 }, -- #FF9F0A (iOS Orange)
    warningSurface  = { 1.000, 0.624, 0.039, 0.16 },
    danger          = { 1.000, 0.271, 0.227, 1.00 }, -- #FF453A (iOS Red)
    dangerSurface   = { 1.000, 0.271, 0.227, 0.16 },
    iosBlue         = { 0.039, 0.518, 1.000, 1.00 }, -- #0A84FF (iOS Blue)

    -- Typography Hierarchy Colors
    textPrimary     = { 0.960, 0.968, 0.985, 1.00 },
    textSecondary   = { 0.675, 0.705, 0.770, 1.00 },
    textMuted       = { 0.450, 0.482, 0.555, 1.00 },
    textHighlight   = { 1.000, 1.000, 1.000, 1.00 },

    -- Quality Colors
    quality = {
        [0] = { 0.62, 0.62, 0.62, 1.0 },
        [1] = { 1.00, 1.00, 1.00, 1.0 },
        [2] = { 0.12, 1.00, 0.00, 1.0 },
        [3] = { 0.00, 0.44, 0.87, 1.0 },
        [4] = { 0.64, 0.21, 0.93, 1.0 },
        [5] = { 1.00, 0.50, 0.00, 1.0 },
    }
}

-- ----------------------------------------------------------------------------
-- 3b. STYLE: Flat (the look defined in this file) or Blizzard (UI_Style.lua)
-- The saved style is known at login only: SavedVariables load after the files
-- have run, and the window's shell is built while they run. What is skinned
-- before login is skinned Flat; each such call is kept, and when the saved
-- style turns out to be another one it is made again in that style
-- (GSI_UI:ApplyStyle). A check box cannot be skinned twice, so it waits.
-- ----------------------------------------------------------------------------
GSI_UI.style = "flat"
local earlySkins, earlyDeferred = {}, {}

function GSI_UI:GetStyle()
    return self._styleOverride or self.style or "flat"
end

-- The colours of the style being drawn. The settings preview draws a style
-- that is not in effect (GSI_UI:WithStyle); everything else gets GSI_UI.THEME.
function GSI_UI:GetTheme()
    local override = self._styleOverride
    return (override and self.THEMES and self.THEMES[override]) or self.THEME
end

local function IsBlizzard()
    return GSI_UI:GetStyle() == "blizzard"
end

-- Keeps a skin call made before login, to make it again in another style
local function Early(fn)
    if earlySkins and not GSI_UI._styleOverride then earlySkins[#earlySkins + 1] = fn end
end

-- Ends the time before login: skins what waited for the style and, with
-- `again`, repeats the kept calls (the style in effect is no longer Flat)
function GSI_UI:SettleEarlySkins(again)
    local kept, deferred = earlySkins, earlyDeferred
    earlySkins, earlyDeferred = nil, nil
    for _, fn in ipairs(deferred or {}) do pcall(fn) end
    if again then
        for _, fn in ipairs(kept or {}) do pcall(fn) end
    end
end

-- The colour a text style has by default in a palette
local function TextStyleColor(T, s)
    if s == "TITLE" or s == "LARGE" or s == "TITLE_LARGE" or s == "CARD_TITLE" then
        return T.textTitle or T.textPrimary
    elseif s == "HERO_SCORE" or s == "VALUE" or s == "MONO_NUM" or s == "BADGE" or s == "PILL" or type(s) == "number" then
        return T.textPrimary
    elseif s == "BODY" or s == "STAT_LABEL" then
        return T.textSecondary
    end
    return T.textMuted
end

-- A text made before login keeps a colour its maker gave it; one that still
-- has its style's Flat colour takes the colour of the style now in effect
local function RestyleEarlyText(fs, s)
    local flat = GSI_UI.THEMES and GSI_UI.THEMES.flat
    if not (flat and fs.GetTextColor) then return end
    local was, now = TextStyleColor(flat, s), TextStyleColor(GSI_UI.THEME, s)
    local r, g, b = fs:GetTextColor()
    if type(r) == "number" and math.abs(r - was[1]) < 0.01 and math.abs(g - was[2]) < 0.01 and math.abs(b - was[3]) < 0.01 then
        fs:SetTextColor(now[1], now[2], now[3], now[4] or 1)
    end
end

-- ----------------------------------------------------------------------------
-- 4. TYPOGRAPHY ENGINE (Expressway Font Resolution & Multi-Tier Text Styles)
-- ----------------------------------------------------------------------------
local probeFont = nil
local function IsValidFont(fontPath)
    if not fontPath or fontPath == "" or type(fontPath) ~= "string" then return false end
    if not probeFont then
        probeFont = _G.GSI_ProbeFont or CreateFont("GSI_ProbeFont")
    end
    if not probeFont then return true end
    local ok = pcall(function()
        return probeFont:SetFont(fontPath, 12, "")
    end)
    if not ok then return false end
    local actual = probeFont:GetFont()
    return actual ~= nil and actual ~= ""
end

-- With EllesmereUI, GSI's text looks like the rest of the UI: EllesmereUI's
-- global font (EllesmereUI picks one with the client's letters) and outline.
local function EllesmereFontPath()
    local EUI = _G.EllesmereUI
    if not (EUI and EUI.GetFontPath) then return nil end
    local ok, path = pcall(EUI.GetFontPath)
    if ok and type(path) == "string" and path ~= "" then return path end
    return nil
end

-- The outline GSI's own texts get: EllesmereUI's ("" for none or shadow)
-- when it is installed, else `default`.
function GSI_UI:GetOutlineFlag(default)
    local EUI = _G.EllesmereUI
    if EUI and EUI.GetFontOutlineFlag then
        local ok, flag = pcall(EUI.GetFontOutlineFlag)
        if ok and type(flag) == "string" then return flag end
    end
    return default
end

local function ResolveExpresswayFont()
    -- EllesmereUI's font when it is there
    local euiFont = EllesmereFontPath()
    if euiFont and IsValidFont(euiFont) then
        return euiFont
    end

    -- 0. The client's letters (Locales.lua): GSI's own Expressway has the
    -- Cyrillic ones, an Expressway another addon registered may not; no
    -- Expressway has Chinese or Korean, the client's own font does
    local script = (GSI_LocaleScript and GSI_LocaleScript()) or "latin"
    local bundled = "Interface\\AddOns\\GearSetImprover\\Fonts\\Expressway.ttf"
    if script == "cyrillic" and IsValidFont(bundled) then
        return bundled
    end
    if script == "cjk" and STANDARD_TEXT_FONT and IsValidFont(STANDARD_TEXT_FONT) then
        return STANDARD_TEXT_FONT
    end

    -- 1. Check LibSharedMedia-3.0 if available
    if LibStub then
        local LSM = LibStub("LibSharedMedia-3.0", true)
        if LSM then
            pcall(function()
                LSM:Register("font", "Expressway", "Interface\\AddOns\\GearSetImprover\\Fonts\\Expressway.ttf")
            end)
            local lsmFont = LSM:Fetch("font", "Expressway")
            if lsmFont and lsmFont ~= "" and IsValidFont(lsmFont) then
                return lsmFont
            end
            local lsmEn = LSM:Fetch("font", "Expressway (en)")
            if lsmEn and lsmEn ~= "" and IsValidFont(lsmEn) then
                return lsmEn
            end
        end
    end

    -- 2. Multi-tier candidate paths in WoW Forever (Bundled -> Known Addons -> Root)
    local candidatePaths = {
        "Interface\\AddOns\\GearSetImprover\\Fonts\\Expressway.ttf",
        "Interface\\AddOns\\ElvUI\\Game\\Shared\\Media\\Fonts\\Expressway.ttf",
        "Interface\\AddOns\\EllesmereUI\\media\\fonts\\Expressway.TTF",
        "Interface\\AddOns\\EllesmereUI\\media\\fonts\\Expressway Bold.ttf",
        "Interface\\AddOns\\Details\\fonts\\Expressway.TTF",
        "Interface\\AddOns\\ChonkyCharacterSheet\\Media\\Fonts\\Expressway.ttf",
        "Interface\\AddOns\\FontMagic\\Popular\\Expressway.ttf",
        "Interface\\AddOns\\EUIStandaloneAuraBuffReminders\\media\\fonts\\Expressway.TTF",
        "Fonts\\Expressway.ttf",
        "Fonts\\Expressway.TTF",
    }

    for _, path in ipairs(candidatePaths) do
        if IsValidFont(path) then
            return path
        end
    end

    -- 3. Failsafe client fallback if no Expressway font file is accessible
    local standardFallback = STANDARD_TEXT_FONT
    if standardFallback and IsValidFont(standardFallback) then
        return standardFallback
    end

    if GameFontNormal and GameFontNormal.GetFont then
        local gf = GameFontNormal:GetFont()
        if gf and IsValidFont(gf) then
            return gf
        end
    end

    return "Interface\\AddOns\\GearSetImprover\\Fonts\\Expressway.ttf"
end

local FONT_PATH = ResolveExpresswayFont()
GSI_UI.FONT_PATH = FONT_PATH

function GSI_UI:GetFontPath()
    if not self.FONT_PATH or self.FONT_PATH == "" then
        self.FONT_PATH = ResolveExpresswayFont()
    end
    return self.FONT_PATH
end

function GSI_UI:GetExpresswayFont()
    return self:GetFontPath()
end

-- Text size: every text GSI sets through SetTextFont (its windows, the Clean-up list, the
-- upgrade toasts and the set chooser) is drawn at its style's size times the player's text
-- size, GearSetImproverDB.textScale (one for all characters; Settings -> General -> Window).
-- Each such text is kept, weakly, with its font, size and outline, so a new text size sets all
-- of them again at once (GSI_UI:SetTextScale), and so does login for the texts made before the
-- saved value was there.
local TEXT_SCALE_MIN, TEXT_SCALE_MAX = 0.9, 1.4
GSI_UI.TEXT_SCALE_MIN, GSI_UI.TEXT_SCALE_MAX = TEXT_SCALE_MIN, TEXT_SCALE_MAX
local sizedTexts = setmetatable({}, { __mode = "k" })

local function ClampTextScale(value)
    value = tonumber(value)
    if not value then return 1 end
    return math.max(TEXT_SCALE_MIN, math.min(TEXT_SCALE_MAX, value))
end

function GSI_UI:GetTextScale()
    return ClampTextScale(GearSetImproverDB and GearSetImproverDB.textScale)
end

-- A font file has the letters of some languages only: with a file without Cyrillic (the game's own on a
-- western client, some of EllesmereUI's fonts) a set named in Russian is a row of boxes. Texts get a font
-- with a file for every alphabet from the shared library, as the game's own texts have; font objects, and
-- texts without the library, the file as it is.
local BUNDLED_FONT = "Interface\\AddOns\\GearSetImprover\\Fonts\\Expressway.ttf"
local function SetFontFile(region, font, size, flags)
    local shared = _G.LibDanpielUI_1
    if shared and shared.Font and region.GetObjectType and region:GetObjectType() ~= "Font" then
        return shared:Font(region, size, flags, font, font == BUNDLED_FONT)
    end
    return region:SetFont(font, size, flags)
end

-- Sets the font of a font string, edit box or font object at `size` times the text size
function GSI_UI:SetTextFont(region, font, size, flags)
    flags = flags or ""
    local kept = sizedTexts[region]
    if not kept then
        kept = {}
        sizedTexts[region] = kept
    end
    kept.font, kept.size, kept.flags = font, size, flags
    return SetFontFile(region, font, size * self:GetTextScale(), flags)
end

-- Sets every kept text again at the saved text size
function GSI_UI:ApplyTextScale()
    local scale = self:GetTextScale()
    for region, kept in pairs(sizedTexts) do
        pcall(SetFontFile, region, kept.font, kept.size * scale, kept.flags)
    end
end

-- Saves a new text size (100% is saved as no value) and shows it at once. What measured its text
-- to fit around it (badges, a few buttons) fits again when it next shows a text.
function GSI_UI:SetTextScale(value)
    if not GearSetImproverDB then GearSetImproverDB = {} end
    value = ClampTextScale(value)
    GearSetImproverDB.textScale = (math.abs(value - 1) > 0.001) and value or nil
    self:ApplyTextScale()
end

-- Shared Expressway FontObjects
local GSI_FontNormal = _G.GSI_FontNormal or CreateFont("GSI_FontNormal")
GSI_UI:SetTextFont(GSI_FontNormal, FONT_PATH, 11, "")
GSI_FontNormal:SetTextColor(unpack(GSI_UI.THEME.textSecondary))
GSI_FontNormal:SetShadowOffset(1, -1)
GSI_FontNormal:SetShadowColor(0, 0, 0, 0.7)

local GSI_FontHighlight = _G.GSI_FontHighlight or CreateFont("GSI_FontHighlight")
GSI_UI:SetTextFont(GSI_FontHighlight, FONT_PATH, 11, "")
GSI_FontHighlight:SetTextColor(unpack(GSI_UI.THEME.textPrimary))
GSI_FontHighlight:SetShadowOffset(1, -1)
GSI_FontHighlight:SetShadowColor(0, 0, 0, 0.8)

local GSI_FontDisabled = _G.GSI_FontDisabled or CreateFont("GSI_FontDisabled")
GSI_UI:SetTextFont(GSI_FontDisabled, FONT_PATH, 11, "")
GSI_FontDisabled:SetTextColor(unpack(GSI_UI.THEME.textMuted))
GSI_FontDisabled:SetShadowOffset(0, 0)

local GSI_FontTitle = _G.GSI_FontTitle or CreateFont("GSI_FontTitle")
GSI_UI:SetTextFont(GSI_FontTitle, FONT_PATH, 14, "")
GSI_FontTitle:SetTextColor(unpack(GSI_UI.THEME.textPrimary))
GSI_FontTitle:SetShadowOffset(1, -1)
GSI_FontTitle:SetShadowColor(0, 0, 0, 0.8)

local GSI_FontLarge = _G.GSI_FontLarge or CreateFont("GSI_FontLarge")
GSI_UI:SetTextFont(GSI_FontLarge, FONT_PATH, 15, "")
GSI_FontLarge:SetTextColor(unpack(GSI_UI.THEME.textPrimary))
GSI_FontLarge:SetShadowOffset(1, -1)
GSI_FontLarge:SetShadowColor(0, 0, 0, 0.8)

local GSI_FontSmall = _G.GSI_FontSmall or CreateFont("GSI_FontSmall")
GSI_UI:SetTextFont(GSI_FontSmall, FONT_PATH, 10, "")
GSI_FontSmall:SetTextColor(unpack(GSI_UI.THEME.textMuted))
GSI_FontSmall:SetShadowOffset(1, -1)
GSI_FontSmall:SetShadowColor(0, 0, 0, 0.7)

GSI_UI.FontNormal = GSI_FontNormal
GSI_UI.FontHighlight = GSI_FontHighlight
GSI_UI.FontDisabled = GSI_FontDisabled
GSI_UI.FontTitle = GSI_FontTitle
GSI_UI.FontLarge = GSI_FontLarge
GSI_UI.FontSmall = GSI_FontSmall

-- Dynamic LibSharedMedia registration listener
if LibStub then
    local LSM = LibStub("LibSharedMedia-3.0", true)
    if LSM and LSM.RegisterCallback then
        LSM.RegisterCallback(GSI_UI, "LibSharedMedia_Registered", function(_, mediaType, key)
            if mediaType == "font" and (key == "Expressway" or key == "Expressway (en)") then
                local resolved = ResolveExpresswayFont()
                if resolved and resolved ~= GSI_UI.FONT_PATH then
                    GSI_UI.FONT_PATH = resolved
                    if GSI_FontNormal then GSI_UI:SetTextFont(GSI_FontNormal, resolved, 11, "") end
                    if GSI_FontHighlight then GSI_UI:SetTextFont(GSI_FontHighlight, resolved, 11, "") end
                    if GSI_FontDisabled then GSI_UI:SetTextFont(GSI_FontDisabled, resolved, 11, "") end
                    if GSI_FontTitle then GSI_UI:SetTextFont(GSI_FontTitle, resolved, 14, "") end
                    if GSI_FontLarge then GSI_UI:SetTextFont(GSI_FontLarge, resolved, 15, "") end
                    if GSI_FontSmall then GSI_UI:SetTextFont(GSI_FontSmall, resolved, 10, "") end
                end
            end
        end)
    end
end

function GSI_UI:CreateText(parent, style, text, justifyH)
    if self ~= GSI_UI then
        parent, style, text, justifyH = self, parent, style, text
        self = GSI_UI
    end
    local fs = parent:CreateFontString(nil, "OVERLAY")
    local T = self:GetTheme()
    local font = self:GetFontPath()

    local s = type(style) == "string" and string.upper(style) or style
    Early(function() RestyleEarlyText(fs, s) end)

    if s == "HERO_SCORE" then
        self:SetTextFont(fs, font, 24, self:GetOutlineFlag("OUTLINE"))
        fs:SetTextColor(unpack(T.textPrimary))
        fs:SetShadowOffset(1, -1)
        fs:SetShadowColor(0, 0, 0, 0.95)
    elseif s == "TITLE" then
        self:SetTextFont(fs, font, 14, "")
        fs:SetShadowOffset(1, -1)
        fs:SetShadowColor(0, 0, 0, 0.8)
        fs:SetTextColor(unpack(T.textPrimary))
    elseif s == "LARGE" or s == "TITLE_LARGE" then
        self:SetTextFont(fs, font, 15, "")
        fs:SetShadowOffset(1, -1)
        fs:SetShadowColor(0, 0, 0, 0.8)
        fs:SetTextColor(unpack(T.textPrimary))
    elseif s == "CARD_TITLE" then
        self:SetTextFont(fs, font, 12, "")
        fs:SetShadowOffset(1, -1)
        fs:SetShadowColor(0, 0, 0, 0.7)
        fs:SetTextColor(unpack(T.textPrimary))
    elseif s == "SECTION" then
        self:SetTextFont(fs, font, 11, "")
        fs:SetShadowOffset(1, -1)
        fs:SetShadowColor(0, 0, 0, 0.6)
        fs:SetTextColor(unpack(T.textMuted))
    elseif s == "BODY" then
        self:SetTextFont(fs, font, 11, "")
        fs:SetShadowOffset(1, -1)
        fs:SetShadowColor(0, 0, 0, 0.7)
        fs:SetTextColor(unpack(T.textSecondary))
    elseif s == "VALUE" then
        self:SetTextFont(fs, font, 12, "")
        fs:SetShadowOffset(1, -1)
        fs:SetShadowColor(0, 0, 0, 0.7)
        fs:SetTextColor(unpack(T.textPrimary))
    elseif s == "STAT_LABEL" then
        self:SetTextFont(fs, font, 11, "")
        fs:SetShadowOffset(1, -1)
        fs:SetShadowColor(0, 0, 0, 0.7)
        fs:SetTextColor(unpack(T.textSecondary))
    elseif s == "MONO_NUM" then
        self:SetTextFont(fs, font, 12, "")
        fs:SetShadowOffset(1, -1)
        fs:SetShadowColor(0, 0, 0, 0.8)
        fs:SetTextColor(unpack(T.textPrimary))
    elseif s == "SMALL" then
        self:SetTextFont(fs, font, 10, "")
        fs:SetShadowOffset(1, -1)
        fs:SetShadowColor(0, 0, 0, 0.7)
        fs:SetTextColor(unpack(T.textMuted))
    elseif s == "BADGE" or s == "PILL" then
        self:SetTextFont(fs, font, 10, "")
        fs:SetShadowOffset(1, -1)
        fs:SetShadowColor(0, 0, 0, 0.8)
        fs:SetTextColor(unpack(T.textPrimary))
    elseif type(style) == "number" then
        self:SetTextFont(fs, font, style, "")
        fs:SetShadowOffset(1, -1)
        fs:SetShadowColor(0, 0, 0, 0.7)
        fs:SetTextColor(unpack(T.textPrimary))
    else
        self:SetTextFont(fs, font, 10, "")
        fs:SetShadowOffset(1, -1)
        fs:SetShadowColor(0, 0, 0, 0.7)
        fs:SetTextColor(unpack(T.textMuted))
    end
    -- A style with a colour of its own for headings (Blizzard: the game's gold)
    if T.textTitle then fs:SetTextColor(unpack(TextStyleColor(T, s))) end

    fs:SetJustifyH(justifyH or "LEFT")
    if text then fs:SetText(text) end
    return fs
end

function GSI_UI:ApplyFont(fontString, styleOrSize, flags, color)
    if self ~= GSI_UI then
        fontString, styleOrSize, flags, color = self, fontString, styleOrSize, flags
        self = GSI_UI
    end
    if not fontString or not fontString.SetFont then return end
    local font = self:GetFontPath()
    local T = self:GetTheme()

    local s = type(styleOrSize) == "string" and string.upper(styleOrSize) or styleOrSize
    -- Headings in a style that colours them itself (Blizzard: the game's gold)
    if not color and T.textTitle and (s == "TITLE" or s == "LARGE" or s == "TITLE_LARGE" or s == "CARD_TITLE") then
        color = T.textTitle
    end

    if type(s) == "number" then
        self:SetTextFont(fontString, font, s, flags or "")
        fontString:SetShadowOffset(1, -1)
        fontString:SetShadowColor(0, 0, 0, 0.7)
        if color and type(color) == "table" then
            fontString:SetTextColor(unpack(color))
        end
    elseif s == "HERO_SCORE" then
        self:SetTextFont(fontString, font, 24, flags or self:GetOutlineFlag("OUTLINE"))
        fontString:SetTextColor(unpack(color or T.textPrimary))
        fontString:SetShadowOffset(1, -1)
        fontString:SetShadowColor(0, 0, 0, 0.95)
    elseif s == "TITLE" then
        self:SetTextFont(fontString, font, 14, flags or "")
        fontString:SetShadowOffset(1, -1)
        fontString:SetShadowColor(0, 0, 0, 0.8)
        fontString:SetTextColor(unpack(color or T.textPrimary))
    elseif s == "LARGE" or s == "TITLE_LARGE" or s == "GAMEFONTHIGHLIGHTLARGE" or s == "GAMEFONTNORMALLARGE" then
        self:SetTextFont(fontString, font, 15, flags or "")
        fontString:SetShadowOffset(1, -1)
        fontString:SetShadowColor(0, 0, 0, 0.8)
        fontString:SetTextColor(unpack(color or T.textPrimary))
    elseif s == "CARD_TITLE" or s == "GAMEFONTHIGHLIGHTMEDIUM" or s == "GAMEFONTNORMALMEDIUM" then
        self:SetTextFont(fontString, font, 12, flags or "")
        fontString:SetShadowOffset(1, -1)
        fontString:SetShadowColor(0, 0, 0, 0.7)
        fontString:SetTextColor(unpack(color or T.textPrimary))
    elseif s == "SECTION" then
        self:SetTextFont(fontString, font, 11, flags or "")
        fontString:SetShadowOffset(1, -1)
        fontString:SetShadowColor(0, 0, 0, 0.6)
        fontString:SetTextColor(unpack(color or T.textMuted))
    elseif s == "BODY" or s == "GAMEFONTHIGHLIGHT" or s == "GAMEFONTNORMAL" or s == "GAMEFONTWHITE" then
        self:SetTextFont(fontString, font, 11, flags or "")
        fontString:SetShadowOffset(1, -1)
        fontString:SetShadowColor(0, 0, 0, 0.7)
        fontString:SetTextColor(unpack(color or (s == "GAMEFONTWHITE" and T.textHighlight) or T.textSecondary))
    elseif s == "VALUE" then
        self:SetTextFont(fontString, font, 12, flags or "")
        fontString:SetShadowOffset(1, -1)
        fontString:SetShadowColor(0, 0, 0, 0.7)
        fontString:SetTextColor(unpack(color or T.textPrimary))
    elseif s == "STAT_LABEL" then
        self:SetTextFont(fontString, font, 11, flags or "")
        fontString:SetShadowOffset(1, -1)
        fontString:SetShadowColor(0, 0, 0, 0.7)
        fontString:SetTextColor(unpack(color or T.textSecondary))
    elseif s == "MONO_NUM" then
        self:SetTextFont(fontString, font, 12, flags or "")
        fontString:SetShadowOffset(1, -1)
        fontString:SetShadowColor(0, 0, 0, 0.8)
        fontString:SetTextColor(unpack(color or T.textPrimary))
    elseif s == "SMALL" or s == "GAMEFONTHIGHLIGHTSMALL" or s == "GAMEFONTNORMALSMALL" or s == "GAMEFONTDISABLESMALL" then
        self:SetTextFont(fontString, font, 10, flags or "")
        fontString:SetShadowOffset(1, -1)
        fontString:SetShadowColor(0, 0, 0, 0.7)
        if s == "GAMEFONTDISABLESMALL" then
            fontString:SetTextColor(unpack(color or T.textMuted))
        else
            fontString:SetTextColor(unpack(color or T.textSecondary))
        end
    else
        self:SetTextFont(fontString, font, 11, flags or "")
        fontString:SetShadowOffset(1, -1)
        fontString:SetShadowColor(0, 0, 0, 0.7)
        if color and type(color) == "table" then
            fontString:SetTextColor(unpack(color))
        end
    end
end

-- ----------------------------------------------------------------------------
-- 5. iOS LIQUID GLASS: 9-SLICE ENGINE, ANIMATION TICKER & EFFECTS
-- ----------------------------------------------------------------------------
local _animTicker = CreateFrame("Frame")
local _activeAnims = {}
local _animRunning = false

local function EaseOutCubic(t)
    local u = 1.0 - t
    return 1.0 - (u * u * u)
end

local function EaseOutBack(t)
    local c1 = 1.70158
    local c3 = c1 + 1.0
    local u = t - 1.0
    return 1.0 + c3 * (u * u * u) + c1 * (u * u)
end

local function AnimOnUpdate(_, elapsed)
    local anyLeft = false
    local dt = math.min(0.05, elapsed or 0.016)
    for key, a in pairs(_activeAnims) do
        a.t = a.t + dt
        local raw = (a.dur > 0) and math.min(1.0, a.t / a.dur) or 1.0
        local eased = (a.easing == "easeOutBack") and EaseOutBack(raw) or EaseOutCubic(raw)
        if a.onUpdate then
            pcall(a.onUpdate, eased, raw)
        end
        if raw >= 1.0 then
            _activeAnims[key] = nil
            if a.onDone then pcall(a.onDone) end
        else
            anyLeft = true
        end
    end
    if not anyLeft then
        _animRunning = false
        _animTicker:SetScript("OnUpdate", nil)
    end
end

function GSI_UI:Animate(key, duration, onUpdate, onDone, easing)
    if self ~= GSI_UI then
        key, duration, onUpdate, onDone, easing = self, key, duration, onUpdate, onDone
        self = GSI_UI
    end
    if not key then return end
    _activeAnims[key] = {
        t = 0,
        dur = duration or 0.16,
        onUpdate = onUpdate,
        onDone = onDone,
        easing = easing or "easeOutCubic",
    }
    if not _animRunning then
        _animRunning = true
        _animTicker:SetScript("OnUpdate", AnimOnUpdate)
    end
end

function GSI_UI:PopIn(frame, opts)
    if self ~= GSI_UI then
        frame, opts = self, frame
        self = GSI_UI
    end
    if not frame or (InCombat() and frame.IsProtected and frame:IsProtected()) then return end
    opts = opts or {}
    local dur = opts.duration or 0.14
    local startAlpha = opts.startAlpha or 0.0
    frame:SetAlpha(startAlpha)
    self:Animate(frame, dur, function(eased)
        if not frame then return end
        local a = startAlpha + (1.0 - startAlpha) * math.min(1.0, math.max(0.0, eased))
        frame:SetAlpha(a)
    end, function()
        if frame then
            frame:SetAlpha(1.0)
        end
    end, "easeOutCubic")
end

function GSI_UI:CreateNineSlice(parent, texPath, cornerSize, layer, sublevel, inset)
    if self ~= GSI_UI then
        parent, texPath, cornerSize, layer, sublevel, inset = self, parent, texPath, cornerSize, layer, sublevel
        self = GSI_UI
    end
    if not parent or not parent.CreateTexture then return nil end
    layer = layer or "BACKGROUND"
    sublevel = sublevel or 0
    inset = inset or 0
    local c = cornerSize or 16
    local texSize = (texPath and (texPath:find("Squircle10") or texPath:find("Pill") or texPath:find("Circle"))) and 64 or 128

    local ctrl = { _parts = nil, _single = nil, _r = 1, _g = 1, _b = 1, _a = 1 }

    -- Feature-detect modern WoW SetTextureSliceMargins
    local probe = parent:CreateTexture(nil, layer, nil, sublevel)
    local hasNativeSlice = false
    if probe.SetTextureSliceMargins and probe.SetTextureSliceMode then
        local ok = pcall(function()
            probe:SetTexture(texPath)
            probe:SetPoint("TOPLEFT", parent, "TOPLEFT", -inset, inset)
            probe:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", inset, -inset)
            probe:SetTextureSliceMargins(c, c, c, c)
            probe:SetTextureSliceMode(Enum and Enum.UITextureSliceMode and Enum.UITextureSliceMode.Stretched or 0)
        end)
        if ok then
            hasNativeSlice = true
            ctrl._single = probe
        end
    end

    if not hasNativeSlice then
        probe:Hide()
        local uv = c / texSize
        local parts = {}
        local defs = {
            TL = { 0, uv, 0, uv },
            T  = { uv, 1 - uv, 0, uv },
            TR = { 1 - uv, 1, 0, uv },
            L  = { 0, uv, uv, 1 - uv },
            C  = { uv, 1 - uv, uv, 1 - uv },
            R  = { 1 - uv, 1, uv, 1 - uv },
            BL = { 0, uv, 1 - uv, 1 },
            B  = { uv, 1 - uv, 1 - uv, 1 },
            BR = { 1 - uv, 1, 1 - uv, 1 },
        }
        for k, tc in pairs(defs) do
            local t = parent:CreateTexture(nil, layer, nil, sublevel)
            t:SetTexture(texPath)
            t:SetTexCoord(tc[1], tc[2], tc[3], tc[4])
            parts[k] = t
        end
        parts.TL:SetSize(c, c); parts.TL:SetPoint("TOPLEFT", parent, "TOPLEFT", -inset, inset)
        parts.TR:SetSize(c, c); parts.TR:SetPoint("TOPRIGHT", parent, "TOPRIGHT", inset, inset)
        parts.BL:SetSize(c, c); parts.BL:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", -inset, -inset)
        parts.BR:SetSize(c, c); parts.BR:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", inset, -inset)

        parts.T:SetPoint("TOPLEFT", parts.TL, "TOPRIGHT", 0, 0)
        parts.T:SetPoint("BOTTOMRIGHT", parts.TR, "BOTTOMLEFT", 0, 0)

        parts.B:SetPoint("TOPLEFT", parts.BL, "TOPRIGHT", 0, 0)
        parts.B:SetPoint("BOTTOMRIGHT", parts.BR, "BOTTOMLEFT", 0, 0)

        parts.L:SetPoint("TOPLEFT", parts.TL, "BOTTOMLEFT", 0, 0)
        parts.L:SetPoint("BOTTOMRIGHT", parts.BL, "TOPRIGHT", 0, 0)

        parts.R:SetPoint("TOPLEFT", parts.TR, "BOTTOMLEFT", 0, 0)
        parts.R:SetPoint("BOTTOMRIGHT", parts.BR, "TOPRIGHT", 0, 0)

        parts.C:SetPoint("TOPLEFT", parts.TL, "BOTTOMRIGHT", 0, 0)
        parts.C:SetPoint("BOTTOMRIGHT", parts.BR, "TOPLEFT", 0, 0)

        ctrl._parts = parts
    end

    function ctrl:SetVertexColor(r, g, b, a)
        self._r, self._g, self._b, self._a = r or 1, g or 1, b or 1, a or 1
        if self._single then
            self._single:SetVertexColor(self._r, self._g, self._b, self._a)
        elseif self._parts then
            for _, t in pairs(self._parts) do
                t:SetVertexColor(self._r, self._g, self._b, self._a)
            end
        end
    end

    function ctrl:SetColorTexture(r, g, b, a)
        self:SetVertexColor(r, g, b, a)
    end

    function ctrl:SetAlpha(a)
        self:SetVertexColor(self._r, self._g, self._b, a)
    end

    function ctrl:Show()
        if self._single then self._single:Show()
        elseif self._parts then for _, t in pairs(self._parts) do t:Show() end end
    end

    function ctrl:Hide()
        if self._single then self._single:Hide()
        elseif self._parts then for _, t in pairs(self._parts) do t:Hide() end end
    end

    return ctrl
end

function GSI_UI:AddSoftShadow(frame, pad)
    if self ~= GSI_UI then frame, pad = self, frame; self = GSI_UI end
    if not frame then return end
    -- The game's border has its own shadow
    if IsBlizzard() then
        if frame._gsiShadow then frame._gsiShadow:Hide() end
        return
    end
    Early(function() GSI_UI:AddSoftShadow(frame, pad) end)
    if frame._gsiShadow then return end
    pad = pad or 14
    local shadow = self:CreateNineSlice(frame, self.TEX.SOFT_SHADOW, 24, "BACKGROUND", -4, pad)
    if shadow then
        shadow:SetVertexColor(0, 0, 0, 0.72)
        frame._gsiShadow = shadow
    end
    return shadow
end

function GSI_UI:AddGlassSheen(frame)
    if self ~= GSI_UI then frame = self; self = GSI_UI end
    if not frame or frame._gsiSheen or IsBlizzard() then return end
    if frame.SetClipsChildren then frame:SetClipsChildren(true) end
    local sheen = frame:CreateTexture(nil, "OVERLAY", nil, 5)
    sheen:SetTexture(self.TEX.GLASS_SHEEN)
    sheen:SetBlendMode("ADD")
    sheen:SetWidth(90)
    sheen:SetPoint("TOP", frame, "TOPLEFT", -60, 0)
    sheen:SetPoint("BOTTOM", frame, "BOTTOMLEFT", -60, 0)
    sheen:SetAlpha(0)
    frame._gsiSheen = sheen

    frame:HookScript("OnEnter", function(f)
        if sheen._sweeping or sheen._off then return end
        sheen._sweeping = true
        local w = (f.GetWidth and f:GetWidth()) or 160
        GSI_UI:Animate(sheen, 0.36, function(p)
            local x = -50 + (w + 100) * p
            sheen:ClearAllPoints()
            sheen:SetPoint("TOP", f, "TOPLEFT", x, 0)
            sheen:SetPoint("BOTTOM", f, "BOTTOMLEFT", x, 0)
            sheen:SetAlpha(math.sin(math.pi * math.min(1, math.max(0, p))) * 0.20)
        end, function()
            sheen._sweeping = false
            sheen:SetAlpha(0)
        end, "easeOutCubic")
    end)
end

function GSI_UI:AddAmbientGlow(parent, r, g, b, baseAlpha, size, point, relX, relY, breathe)
    if self ~= GSI_UI then
        parent, r, g, b, baseAlpha, size, point, relX, relY, breathe = self, parent, r, g, b, baseAlpha, size, point, relX, relY
        self = GSI_UI
    end
    if not parent or not parent.CreateTexture then return nil end
    local tex = parent:CreateTexture(nil, "BACKGROUND", nil, -1)
    tex:SetTexture(self.TEX.RADIAL_GLOW)
    tex:SetBlendMode("ADD")
    tex:SetSize(size or 280, size or 280)
    tex:SetPoint(point or "CENTER", parent, point or "CENTER", relX or 0, relY or 0)
    tex:SetVertexColor(r or 1, g or 1, b or 1, baseAlpha or 0.12)
    -- Coloured light belongs to the Flat look
    if IsBlizzard() then
        tex:Hide()
        return tex
    end
    if breathe and tex.CreateAnimationGroup then
        local ag = tex:CreateAnimationGroup()
        ag:SetLooping("BOUNCE")
        local anim = ag:CreateAnimation("Alpha")
        anim:SetFromAlpha(0.75)
        anim:SetToAlpha(1.0)
        anim:SetDuration(3.6)
        anim:SetSmoothing("IN_OUT")
        ag:Play()
    end
    return tex
end

-- ----------------------------------------------------------------------------
-- 5b. MICRO-BORDER & SURFACE SYSTEM (Sharp 90° Architectural Glass)
-- ----------------------------------------------------------------------------
function GSI_UI:ApplyMicroBorder(frame, color, topSpecularColor)
    if self ~= GSI_UI then
        frame, color, topSpecularColor = self, frame, color
        self = GSI_UI
    end
    if not frame or type(frame) ~= "table" or not frame.CreateTexture then return end
    local onePx = math.max(1, math.floor(self:PP(1) + 0.5))
    local c = color or self:GetTheme().borderSubtle
    local topC = topSpecularColor or c

    if not frame.borders then
        frame.borders = {}
        for _, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
            local tex = frame:CreateTexture(nil, "BORDER", nil, 2)
            tex:SetColorTexture(1, 1, 1, 1)
            frame.borders[side] = tex
        end
    end

    local b = frame.borders
    b.TOP:ClearAllPoints()
    b.TOP:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    b.TOP:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
    b.TOP:SetHeight(onePx)
    b.TOP:SetVertexColor(unpack(topC))

    b.BOTTOM:ClearAllPoints()
    b.BOTTOM:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
    b.BOTTOM:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
    b.BOTTOM:SetHeight(onePx)
    b.BOTTOM:SetVertexColor(unpack(c))

    b.LEFT:ClearAllPoints()
    b.LEFT:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -onePx)
    b.LEFT:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, onePx)
    b.LEFT:SetWidth(onePx)
    b.LEFT:SetVertexColor(unpack(c))

    b.RIGHT:ClearAllPoints()
    b.RIGHT:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -onePx)
    b.RIGHT:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, onePx)
    b.RIGHT:SetWidth(onePx)
    b.RIGHT:SetVertexColor(unpack(c))

    function frame:SetBorderColor(r, g, bCol, a, topR, topG, topB, topA)
        b.BOTTOM:SetVertexColor(r, g, bCol, a or 1.0)
        b.LEFT:SetVertexColor(r, g, bCol, a or 1.0)
        b.RIGHT:SetVertexColor(r, g, bCol, a or 1.0)
        b.TOP:SetVertexColor(topR or r, topG or g, topB or bCol, topA or a or 1.0)
    end

    function frame:SetBackdropBorderColor(r, g, bCol, a)
        if self.SetBorderColor then
            self:SetBorderColor(r, g, bCol, a)
        end
    end
end

-- Basis-Flächen (MainFrame, Header, Sidebar, Cards)
function GSI_UI:SkinFrame(frame, style, hasSpecularTop)
    if self ~= GSI_UI then
        frame, style, hasSpecularTop = self, frame, style
        self = GSI_UI
    end
    if not frame or type(frame) ~= "table" or not frame.CreateTexture then return end
    local T = self:GetTheme()
    local col = T.bgCanvas
    local isTopSpecular = hasSpecularTop
    if style ~= "card" and style ~= "row" then -- SkinCard keeps those itself
        Early(function() GSI_UI:SkinFrame(frame, style, hasSpecularTop) end)
    end

    if style == "header" then
        col = T.bgHeader
    elseif style == "sidebar" then
        col = T.bgSidebar
    elseif style == "card" or style == "row" then
        return self:SkinCard(frame, true)
    elseif style == "well" or style == "input" then
        col = T.bgInput
    elseif style == "dialog" then
        col = T.bgCanvas
        isTopSpecular = true
    elseif style == "pill" then
        col = T.bgCardTop
    elseif type(style) == "table" then
        col = style
    end

    if not frame.bg then
        frame.bg = frame:CreateTexture(nil, "BACKGROUND", nil, 0)
        frame.bg:SetAllPoints()
        frame.bg:SetColorTexture(1, 1, 1, 1)
    end
    frame.bg:SetVertexColor(col[1], col[2], col[3], col[4] or 1.0)

    function frame:SetBackdropColor(r, g, bCol, a)
        if self.bg then
            self.bg:SetVertexColor(r, g, bCol, a or 1.0)
        end
    end

    self:ApplyMicroBorder(
        frame,
        T.borderSubtle,
        isTopSpecular and T.borderSpecular or T.borderSubtle
    )
    -- A window in the Blizzard style: the game's border in place of the thin lines
    if style == "dialog" and IsBlizzard() and self.BlizzWindowBorder then
        self:BlizzWindowBorder(frame)
    end
    return frame
end

-- Luxus-Card (Sharp Frosted Glass Bento Card + Specular Top Light + Hover Sheen)
function GSI_UI:SkinCard(frame, isInteractive)
    if self ~= GSI_UI then
        frame, isInteractive = self, frame
        self = GSI_UI
    end
    if not frame or type(frame) ~= "table" or not frame.CreateTexture then return end
    local T = self:GetTheme()
    -- Made again in another style, a card takes its colours and keeps the hover scripts it has
    local again = frame._gsiCardHooked
    Early(function() GSI_UI:SkinCard(frame, isInteractive) end)

    if not frame.bg then
        frame.bg = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
        frame.bg:SetAllPoints()
        frame.bg:SetColorTexture(1, 1, 1, 1)
    end

    function frame:SetBackdropColor(r, g, bCol, a)
        if self.bg then
            self.bg:SetVertexColor(r, g, bCol, a or 1.0)
        end
    end

    local function SetNormalState()
        GSI_UI:SetGradient(
            frame.bg, "VERTICAL",
            T.bgCardBottom[1], T.bgCardBottom[2], T.bgCardBottom[3], T.bgCardBottom[4],
            T.bgCardTop[1], T.bgCardTop[2], T.bgCardTop[3], T.bgCardTop[4]
        )
        if frame.SetBorderColor then
            frame:SetBorderColor(
                T.borderSubtle[1], T.borderSubtle[2], T.borderSubtle[3], T.borderSubtle[4],
                T.borderSpecular[1], T.borderSpecular[2], T.borderSpecular[3], T.borderSpecular[4]
            )
        end
    end

    self:ApplyMicroBorder(frame, T.borderSubtle, T.borderSpecular)
    SetNormalState()
    if frame._gsiSheen and IsBlizzard() then frame._gsiSheen._off = true end

    if isInteractive and not again then
        frame._gsiCardHooked = true
        frame:EnableMouse(true)
        self:AddGlassSheen(frame)
        frame:HookScript("OnEnter", function(selfFrame)
            GSI_UI:SetGradient(
                selfFrame.bg, "VERTICAL",
                T.bgCardHoverBot[1], T.bgCardHoverBot[2], T.bgCardHoverBot[3], T.bgCardHoverBot[4],
                T.bgCardHoverTop[1], T.bgCardHoverTop[2], T.bgCardHoverTop[3], T.bgCardHoverTop[4]
            )
            if selfFrame.SetBorderColor then
                selfFrame:SetBorderColor(
                    T.borderHover[1], T.borderHover[2], T.borderHover[3], T.borderHover[4],
                    T.accentBright[1], T.accentBright[2], T.accentBright[3], 0.70
                )
            end
        end)
        frame:HookScript("OnLeave", function()
            SetNormalState()
        end)
    end

    return frame
end

-- ----------------------------------------------------------------------------
-- 6. MODERNE BUTTON-FACTORY (Primary Class-Accent, Secondary Obsidian, Red Danger)
-- ----------------------------------------------------------------------------
function GSI_UI:SkinButton(btn, isRedOrLabel, isPrimaryOrVariant)
    if self ~= GSI_UI then
        btn, isRedOrLabel, isPrimaryOrVariant = self, btn, isRedOrLabel
        self = GSI_UI
    end
    if not btn or type(btn) ~= "table" or not btn.CreateTexture then return end
    local T = self:GetTheme()
    local blizzard = IsBlizzard() and self.BlizzButtonArt ~= nil
    -- Made again in another style, the button keeps the text it has by then
    Early(function()
        GSI_UI:SkinButton(btn, (type(isRedOrLabel) == "boolean") and isRedOrLabel or nil, isPrimaryOrVariant)
    end)

    local isRed = false
    local isPrimary = false
    local isPill = false
    local isCircle = false
    local label = nil

    if type(isRedOrLabel) == "string" then
        label = isRedOrLabel
    elseif type(isRedOrLabel) == "boolean" then
        isRed = isRedOrLabel
    end

    if isPrimaryOrVariant == true or isPrimaryOrVariant == "PRIMARY" then
        isPrimary = true
    elseif isPrimaryOrVariant == "PILL" then
        isPrimary = true
        isPill = true
    elseif isPrimaryOrVariant == "CIRCLE" then
        isCircle = true
    elseif isPrimaryOrVariant == "DANGER" or isPrimaryOrVariant == "RED" then
        isRed = true
    end

    local existingText = (btn.GetText and btn:GetText()) or nil

    if btn.Left then btn.Left:Hide() end
    if btn.Middle then btn.Middle:Hide() end
    if btn.Right then btn.Right:Hide() end
    if blizzard then
        -- The game's panel button: red for the main action, grey for the others
        self:BlizzButtonArt(btn, not (isPrimary or isRed))
    else
        if btn.SetNormalTexture then btn:SetNormalTexture("") end
        if btn.SetHighlightTexture then btn:SetHighlightTexture("") end
        if btn.SetPushedTexture then btn:SetPushedTexture("") end
    end

    if not btn.bg then
        btn.bg = btn:CreateTexture(nil, "BACKGROUND", nil, 1)
        btn.bg:SetAllPoints()
        btn.bg:SetColorTexture(1, 1, 1, 1)
    end

    function btn:SetBackdropColor(r, g, bCol, a)
        if self.bg then
            self.bg:SetVertexColor(r, g, bCol, a or 1.0)
        end
    end

    if blizzard then
        -- The art has its own edge: no lines, and none from a caller that colours them on hover
        if btn.borders then
            for _, tex in pairs(btn.borders) do tex:SetVertexColor(0, 0, 0, 0) end
        end
        btn.SetBorderColor = function() end
        if btn._gsiSheen then btn._gsiSheen._off = true end
    else
        self:ApplyMicroBorder(btn, T.borderSubtle, T.borderSpecular)
        if isPrimary or isPill then
            self:AddGlassSheen(btn)
        end
    end

    if btn.EnableMouse then
        btn:EnableMouse(true)
    end
    if btn.RegisterForClicks then
        btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    end

    if btn.SetNormalFontObject then btn:SetNormalFontObject(GSI_FontHighlight) end
    if btn.SetHighlightFontObject then btn:SetHighlightFontObject(GSI_FontHighlight) end
    if btn.SetDisabledFontObject then btn:SetDisabledFontObject(GSI_FontDisabled) end

    local fontPath = self:GetFontPath()
    local function ApplyButtonFont(fStr)
        if fStr and fStr.SetFont then
            GSI_UI:SetTextFont(fStr, fontPath, 11, "")
            fStr:SetShadowOffset(1, -1)
            fStr:SetShadowColor(0, 0, 0, 0.7)
            if fStr.SetWordWrap then fStr:SetWordWrap(false) end
        end
    end

    local finalLabel = label or existingText
    if finalLabel and finalLabel ~= "" then
        btn:SetText("")
        btn:SetText(finalLabel)
    end

    ApplyButtonFont(btn.GetFontString and btn:GetFontString())

    if btn.SetText and not btn._gsiFontHooked then
        local rawSetText = btn.SetText
        btn.SetText = function(sBtn, txt)
            rawSetText(sBtn, txt)
            ApplyButtonFont(sBtn:GetFontString())
        end
        btn._gsiFontHooked = true
    end

    local function ApplyVisual(state)
        if btn.IsEnabled and not btn:IsEnabled() then
            btn.bg:SetVertexColor(0.07, 0.08, 0.11, 0.75)
            if btn.SetBorderColor then btn:SetBorderColor(1, 1, 1, 0.08) end
            local fStr = btn.GetFontString and btn:GetFontString()
            if fStr then fStr:SetTextColor(0.54, 0.58, 0.66) end
            return
        end

        local fStr = btn.GetFontString and btn:GetFontString()
        if isRed then
            if state == "HOVER" then
                btn.bg:SetVertexColor(0.20, 0.08, 0.08, 1.0)
                if btn.SetBorderColor then btn:SetBorderColor(T.danger[1], T.danger[2], T.danger[3], 0.8) end
                if fStr then fStr:SetTextColor(1, 0.5, 0.5) end
            elseif state == "PUSHED" then
                btn.bg:SetVertexColor(0.10, 0.04, 0.04, 1.0)
            else
                btn.bg:SetVertexColor(0.12, 0.06, 0.06, 0.95)
                if btn.SetBorderColor then btn:SetBorderColor(T.danger[1]*0.6, T.danger[2]*0.6, T.danger[3]*0.6, 0.5) end
                if fStr then fStr:SetTextColor(0.9, 0.45, 0.45) end
            end
        elseif isPrimary then
            if state == "HOVER" then
                btn.bg:SetVertexColor(T.accentBright[1], T.accentBright[2], T.accentBright[3], 0.96)
                if btn.SetBorderColor then btn:SetBorderColor(T.accentBright[1], T.accentBright[2], T.accentBright[3], 0.95, 1, 1, 1, 0.55) end
                if fStr then fStr:SetTextColor(1, 1, 1) end
            elseif state == "PUSHED" then
                btn.bg:SetVertexColor(T.accent[1]*0.65, T.accent[2]*0.65, T.accent[3]*0.65, 1)
            else
                btn.bg:SetVertexColor(T.accent[1]*0.86, T.accent[2]*0.86, T.accent[3]*0.86, 0.94)
                if btn.SetBorderColor then btn:SetBorderColor(T.accent[1], T.accent[2], T.accent[3], 0.72, 1, 1, 1, 0.40) end
                if fStr then fStr:SetTextColor(1, 1, 1) end
            end
        else
            if state == "HOVER" then
                btn.bg:SetVertexColor(unpack(T.bgCardHoverTop))
                if btn.SetBorderColor then btn:SetBorderColor(T.accent[1], T.accent[2], T.accent[3], 0.5, T.accentBright[1], T.accentBright[2], T.accentBright[3], 0.7) end
                if fStr then fStr:SetTextColor(unpack(T.textPrimary)) end
            elseif state == "PUSHED" then
                btn.bg:SetVertexColor(unpack(T.bgInput))
            else
                btn.bg:SetVertexColor(unpack(T.bgCardTop))
                if btn.SetBorderColor then
                    btn:SetBorderColor(T.borderSubtle[1], T.borderSubtle[2], T.borderSubtle[3], T.borderSubtle[4], T.borderSpecular[1], T.borderSpecular[2], T.borderSpecular[3], T.borderSpecular[4])
                end
                if fStr then fStr:SetTextColor(unpack(T.textSecondary)) end
            end
        end
    end

    if blizzard then ApplyVisual = self:BlizzButtonVisual(btn, isRed) end
    btn._gsiApplyVisual = ApplyVisual
    ApplyVisual("NORMAL")
    if not btn._gsiSkinHooksInstalled then
        btn._gsiSkinHooksInstalled = true
        btn:HookScript("OnEnter", function(s) if s._gsiApplyVisual then s._gsiApplyVisual("HOVER") end end)
        btn:HookScript("OnLeave", function(s) if s._gsiApplyVisual then s._gsiApplyVisual("NORMAL") end end)
        btn:HookScript("OnMouseDown", function(s) if s._gsiApplyVisual then s._gsiApplyVisual("PUSHED") end end)
        btn:HookScript("OnMouseUp", function(s) if s._gsiApplyVisual then s._gsiApplyVisual("HOVER") end end)
        if btn.HookScript then
            pcall(function()
                btn:HookScript("OnEnable", function(s) if s._gsiApplyVisual then s._gsiApplyVisual("NORMAL") end end)
                btn:HookScript("OnDisable", function(s) if s._gsiApplyVisual then s._gsiApplyVisual("NORMAL") end end)
            end)
        end
    end

    return btn
end

-- ----------------------------------------------------------------------------
-- 7. PILLS & BADGES (Score-Pills, Mode-Badges, Delta-Indicators)
-- ----------------------------------------------------------------------------
function GSI_UI:CreatePill(parent, text, variant)
    if self ~= GSI_UI then
        parent, text, variant = self, parent, text
        self = GSI_UI
    end
    local T = self:GetTheme()
    local pill = CreateFrame("Frame", nil, parent)
    pill:SetHeight(18)

    pill.bg = pill:CreateTexture(nil, "BACKGROUND")
    pill.bg:SetAllPoints()
    pill.bg:SetColorTexture(1, 1, 1, 1)
    self:ApplyMicroBorder(pill, T.borderSubtle, T.borderSubtle)

    pill.label = self:CreateText(pill, "SMALL", text, "CENTER")
    pill.label:SetPoint("CENTER", 0, 0)
    if pill.label.SetWordWrap then pill.label:SetWordWrap(false) end

    function pill:SetPillStyle(newText, newVariant)
        local v = newVariant or variant or "NEUTRAL"
        variant = v
        if newText then self.label:SetText(newText) end

        local bgCol, textCol, rimCol
        if v == "ACCENT" then
            bgCol, textCol, rimCol = T.accentSurface, T.accentBright, T.accentGlow
        elseif v == "SUCCESS" then
            bgCol, textCol, rimCol = T.successSurface, T.success, T.successBorder
        elseif v == "WARNING" then
            bgCol, textCol, rimCol = T.warningSurface, T.warning, { T.warning[1], T.warning[2], T.warning[3], 0.40 }
        elseif v == "DANGER" then
            bgCol, textCol, rimCol = T.dangerSurface, T.danger, { T.danger[1], T.danger[2], T.danger[3], 0.40 }
        else
            bgCol, textCol, rimCol = { 1, 1, 1, 0.08 }, T.textSecondary, T.borderSubtle
        end

        if self.bg then self.bg:SetVertexColor(unpack(bgCol)) end
        if self.SetBorderColor then self:SetBorderColor(unpack(rimCol)) end
        self.label:SetTextColor(unpack(textCol))

        local textWidth = math.ceil(self.label:GetStringWidth() or 30)
        self:SetWidth(math.max(36, textWidth + 16))
    end

    pill:SetPillStyle(text, variant)
    Early(function() pill:SetPillStyle() end)
    return pill
end

function GSI_UI:CreateBadge(parent, text, dotColor)
    if self ~= GSI_UI then
        parent, text, dotColor = self, parent, text
        self = GSI_UI
    end
    local T = self:GetTheme()
    local badge = CreateFrame("Frame", nil, parent)
    badge:SetHeight(22)
    self:SkinFrame(badge, T.bgCardBottom, true)

    badge.dot = badge:CreateTexture(nil, "OVERLAY")
    badge.dot:SetSize(5, 5)
    badge.dot:SetPoint("LEFT", 8, 0)
    badge.dot:SetColorTexture(1, 1, 1, 1)
    badge.dot:SetVertexColor(unpack(dotColor or T.accent))

    badge.label = self:CreateText(badge, "SMALL", text, "LEFT")
    badge.label:SetPoint("LEFT", badge.dot, "RIGHT", 6, 0)
    badge.label:SetTextColor(unpack(T.textPrimary))
    if badge.label.SetWordWrap then badge.label:SetWordWrap(false) end

    function badge:UpdateText(newText)
        self.label:SetText(newText)
        local textWidth = math.ceil(self.label:GetStringWidth() or 20)
        self:SetWidth(math.max(36, textWidth + 26))
    end

    badge:UpdateText(text)
    return badge
end

-- ----------------------------------------------------------------------------
-- 8. SLIDERS (Modern Recessed Track, Dynamic Fill & Micro Thumb)
-- ----------------------------------------------------------------------------
function GSI_UI:SkinSlider(slider, sliderBg, width, height)
    if self ~= GSI_UI then
        slider, sliderBg, width, height = self, slider, sliderBg, width
        self = GSI_UI
    end
    if not slider then return end
    width = width or 380
    height = height or 6
    local T = self:GetTheme()
    if IsBlizzard() and self.BlizzSkinSlider then
        return self:BlizzSkinSlider(slider, sliderBg, width, height)
    end
    Early(function() GSI_UI:SkinSlider(slider, sliderBg, width, height) end)

    if sliderBg then
        sliderBg:SetSize(width, height)
        self:SkinFrame(sliderBg, T.bgInput, false)
        if not sliderBg._gsiFill then
            local fill = sliderBg:CreateTexture(nil, "ARTWORK", nil, 1)
            fill:SetColorTexture(1, 1, 1, 1)
            fill:SetPoint("TOPLEFT", sliderBg, "TOPLEFT", 1, -1)
            fill:SetPoint("BOTTOMLEFT", sliderBg, "BOTTOMLEFT", 1, 1)
            fill:SetWidth(1)
            fill:SetVertexColor(unpack(T.accent))
            sliderBg._gsiFill = fill
        end
    end

    slider:SetSize(width, 18)
    slider:SetOrientation("HORIZONTAL")
    slider:SetThumbTexture("Interface\\Buttons\\WHITE8x8")

    local thumb = slider:GetThumbTexture()
    if thumb and type(thumb) == "table" then
        thumb:SetSize(10, 16)
        thumb:SetVertexColor(unpack(T.accent))

        slider:HookScript("OnEnter", function(selfSlider)
            if selfSlider:IsEnabled() then
                thumb:SetVertexColor(unpack(T.accentBright))
                if sliderBg and sliderBg.SetBorderColor then
                    sliderBg:SetBorderColor(T.accentBright[1], T.accentBright[2], T.accentBright[3], 0.85)
                end
            end
        end)
        slider:HookScript("OnLeave", function(selfSlider)
            if selfSlider:IsEnabled() then
                thumb:SetVertexColor(unpack(T.accent))
                if sliderBg and sliderBg.SetBorderColor then
                    sliderBg:SetBorderColor(T.borderSubtle[1], T.borderSubtle[2], T.borderSubtle[3], T.borderSubtle[4])
                end
            else
                thumb:SetVertexColor(0.35, 0.35, 0.35, 0.5)
            end
        end)
    end

    if sliderBg and sliderBg._gsiFill and not slider._gsiFillHooked then
        slider._gsiFillHooked = true
        local function UpdateSliderFill(s)
            local minV, maxV = s:GetMinMaxValues()
            local val = s:GetValue() or 0
            local span = (maxV or 1) - (minV or 0)
            local pct = (span > 0) and math.max(0, math.min(1, (val - minV) / span)) or 0
            local w = math.max(2, math.floor((width - 2) * pct))
            sliderBg._gsiFill:SetWidth(w)
        end
        slider:HookScript("OnValueChanged", UpdateSliderFill)
        UpdateSliderFill(slider)
    end
end

-- ----------------------------------------------------------------------------
-- 9. SCROLLBAR & ICON FRAME & EDITBOX SKINNING
-- ----------------------------------------------------------------------------
function GSI_UI:SkinScrollBar(scrollFrame)
    if self ~= GSI_UI then
        scrollFrame = self
        self = GSI_UI
    end
    if not scrollFrame then return end
    local name = scrollFrame:GetName()
    local scrollBar = (name and _G[name .. "ScrollBar"]) or scrollFrame.ScrollBar or (scrollFrame.GetScrollBar and scrollFrame:GetScrollBar())
    if not scrollBar then return end
    -- The Blizzard style keeps the game's scroll bar as the template made it
    if IsBlizzard() then return end
    local T = self:GetTheme()

    local upBtn = (name and _G[name .. "ScrollBarScrollUpButton"]) or scrollBar.ScrollUpButton or scrollBar.UpButton
    local downBtn = (name and _G[name .. "ScrollBarScrollDownButton"]) or scrollBar.ScrollDownButton or scrollBar.DownButton
    if upBtn then upBtn:SetAlpha(0); upBtn:EnableMouse(false); upBtn:SetSize(0.1, 0.1) end
    if downBtn then downBtn:SetAlpha(0); downBtn:EnableMouse(false); downBtn:SetSize(0.1, 0.1) end

    scrollBar:SetWidth(5)

    if not scrollBar._bg then
        local bg = scrollBar:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints(scrollBar)
        bg:SetColorTexture(unpack(T.bgInput))
        scrollBar._bg = bg
    end

    local thumb = scrollBar:GetThumbTexture()
    if thumb then
        thumb:SetTexture("Interface\\Buttons\\WHITE8x8")
        thumb:SetSize(5, 24)
        thumb:SetVertexColor(1, 1, 1, 0.22)

        scrollBar:HookScript("OnEnter", function()
            thumb:SetVertexColor(unpack(T.accentBright))
        end)
        scrollBar:HookScript("OnLeave", function()
            thumb:SetVertexColor(1, 1, 1, 0.22)
        end)
    end
end

-- The window can be made wider: a scroll frame's content keeps the scroll frame's width less
-- `inset`, so rows anchored to both of its sides widen with the window. The width the content was
-- built with holds until the scroll frame has a size.
function GSI_UI:FitScrollChild(scroll, child, inset)
    inset = inset or 0
    local function Fit()
        local width = scroll:GetWidth()
        if width and width > inset then child:SetWidth(width - inset) end
    end
    scroll:HookScript("OnSizeChanged", Fit)
    Fit()
end

function GSI_UI:SkinItemIcon(iconTexture, parentFrame, quality)
    if self ~= GSI_UI then
        iconTexture, parentFrame, quality = self, iconTexture, parentFrame
        self = GSI_UI
    end
    if not iconTexture then return end
    iconTexture:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    if not parentFrame then return end
    if not parentFrame._iconBorder then
        local b = CreateFrame("Frame", nil, parentFrame)
        b:SetPoint("TOPLEFT", iconTexture, "TOPLEFT", -1, 1)
        b:SetPoint("BOTTOMRIGHT", iconTexture, "BOTTOMRIGHT", 1, -1)
        b:SetFrameLevel(parentFrame:GetFrameLevel() + 2)
        GSI_UI:ApplyMicroBorder(b)
        parentFrame._iconBorder = b
    end

    local border = parentFrame._iconBorder
    if border and border.SetBorderColor then
        local qualColor = quality and ((ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality])
                       or (C_Item and C_Item.GetItemQualityColor and C_Item.GetItemQualityColor(quality)))
        if qualColor then
            border:SetBorderColor(qualColor.r, qualColor.g, qualColor.b, 1.0)
        else
            border:SetBorderColor(0.18, 0.18, 0.22, 1.0)
        end
        border:Show()
    end
end

function GSI_UI:SkinEditBox(eb)
    if self ~= GSI_UI then
        eb = self
        self = GSI_UI
    end
    if not eb then return end
    local T = self:GetTheme()
    self:SkinFrame(eb, T.bgInput, false)
    if eb.SetFont then
        self:SetTextFont(eb, self:GetFontPath(), 11, "")
    end
    if eb.SetShadowOffset then
        eb:SetShadowOffset(1, -1)
        eb:SetShadowColor(0, 0, 0, 0.7)
    end
    if eb.SetTextColor then
        eb:SetTextColor(unpack(T.textPrimary))
    end
    eb:HookScript("OnEditFocusGained", function(selfEb)
        if selfEb.SetBorderColor then
            selfEb:SetBorderColor(T.accent[1], T.accent[2], T.accent[3], 0.9)
        end
    end)
    eb:HookScript("OnEditFocusLost", function(selfEb)
        if selfEb.SetBorderColor then
            selfEb:SetBorderColor(T.borderSubtle[1], T.borderSubtle[2], T.borderSubtle[3], T.borderSubtle[4])
        end
    end)
end

-- ----------------------------------------------------------------------------
-- 10. FORMATIERUNG & UTILITIES
-- ----------------------------------------------------------------------------
function GSI_UI:GetItemKey(link)
    if self ~= GSI_UI then link = self; self = GSI_UI end
    if not link then return nil end
    local s = link:match("item:([^|h]+)")
    if not s then return link end
    local parts = { strsplit(":", s) }
    if parts[9] then parts[9] = "0" end
    return table.concat(parts, ":")
end

function GSI_UI:IsSameItemLink(link1, link2)
    if self ~= GSI_UI then link1, link2 = self, link1; self = GSI_UI end
    if link1 == link2 then return true end
    if not link1 or not link2 then return false end
    return self:GetItemKey(link1) == self:GetItemKey(link2)
end

local STAT_DISPLAY_NAMES = {
    Strength           = L["Strength"],
    Agility            = L["Agility"],
    Stamina            = L["Stamina"],
    Intellect          = L["Intellect"],
    Spirit             = L["Spirit"],
    Armor              = L["Armor"],
    Defense            = L["Defense"],
    Dodge              = L["Dodge"],
    Parry              = L["Parry"],
    Block              = L["Block Chance"],
    BlockValue         = L["Block Value"],
    AttackPower        = L["Attack Power (AP)"],
    FeralAttackPower   = L["Feral Attack Power (FAP)"],
    RangedAttackPower  = L["Ranged AP (RAP)"],
    SpellPower         = L["Spell Power (SP)"],
    HealingPower       = L["Healing Power"],
    ArcaneSpellPower   = L["Arcane Spell Power"],
    FireSpellPower     = L["Fire Spell Power"],
    FrostSpellPower    = L["Frost Spell Power"],
    ShadowSpellPower   = L["Shadow Spell Power"],
    NatureSpellPower   = L["Nature Spell Power"],
    HolySpellPower     = L["Holy Spell Power"],
    Hit                = L["Hit Chance (% Hit)"],
    Crit               = L["Critical Strike (% Crit)"],
    Haste              = L["Haste"],
    WeaponDamage       = L["Weapon Damage (DPS)"],
    WeaponDamageOH     = L["Off-Hand DPS (OH)"],
    FlatWeaponDamage   = L["Weapon Damage (Flat)"],
    RangedDPS          = L["Ranged Weapon DPS"],
    WeaponSpeed        = L["Weapon Speed"],
    WeaponSkill        = L["Weapon Skill"],
    AvoidanceReduction = L["Avoidance Reduction"],
    ArmorPenetration   = L["Armor Penetration"],
    SpellPenetration   = L["Spell Penetration"],
    MP5                = L["Mana per 5 sec (MP5)"],
    HP5                = L["Health per 5 sec (HP5)"],
    Mana               = L["Max Mana"],
    Speed              = L["Movement Speed"],
    FireResist         = L["Fire Resistance"],
    NatureResist       = L["Nature Resistance"],
    FrostResist        = L["Frost Resistance"],
    ShadowResist       = L["Shadow Resistance"],
    ArcaneResist       = L["Arcane Resistance"],
}
GSI_UI.STAT_DISPLAY_NAMES = STAT_DISPLAY_NAMES

local function FormatWeight(val)
    if not val or val == 0 then return "0" end
    local s = string.format("%.3f", val)
    s = s:gsub("(%..-)0+$", "%1"):gsub("%.$", "")
    return s
end

local function FormatStatValue(statKey, val)
    if not val or val == 0 then return "0" end
    if statKey == "Dodge" or statKey == "Parry" or statKey == "Block" or statKey == "Hit" or statKey == "Crit" or statKey == "Haste" or statKey == "AvoidanceReduction" or statKey == "Speed" then
        return string.format("%.1f%%", val)
    elseif statKey == "WeaponSpeed" then
        return string.format("%.2fs", val)
    else
        return tostring(math.floor(val + 0.5))
    end
end

function GSI_UI:FormatWeight(v)
    if self ~= GSI_UI then v = self; self = GSI_UI end
    return FormatWeight(v)
end
function GSI_UI:FormatStatValue(k, v)
    if self ~= GSI_UI then k, v = self, k; self = GSI_UI end
    return FormatStatValue(k, v)
end


-- ----------------------------------------------------------------------------
-- 8. FLAT MATERIAL-DESIGN CHEVRON (UP / DOWN)
-- ----------------------------------------------------------------------------
function GSI_UI:CreateChevron(parentBtn, size)
    if self ~= GSI_UI then
        size = parentBtn
        parentBtn = self
        self = GSI_UI
    end
    size = size or 14
    local T = self:GetTheme()
    local holder = CreateFrame("Frame", nil, parentBtn)
    holder:SetSize(size, size)
    holder:EnableMouse(false)
    holder._dir = -1 -- -1 = down (closed), +1 = up (expanded)
    holder._targetDir = -1
    holder._expanded = false
    holder._hovered = false

    local hasLine = type(holder.CreateLine) == "function"
    local leftLine, rightLine, fallbackText

    if hasLine then
        local okL, l1 = pcall(holder.CreateLine, holder, nil, "OVERLAY", nil, 2)
        local okR, l2 = pcall(holder.CreateLine, holder, nil, "OVERLAY", nil, 2)
        if okL and okR and l1 and l2 then
            leftLine, rightLine = l1, l2
            leftLine:SetThickness(1.75)
            rightLine:SetThickness(1.75)
        end
    end

    if not leftLine or not rightLine then
        fallbackText = self:CreateText(holder, "SMALL", "v", "CENTER")
        fallbackText:SetAllPoints()
    end

    local function UpdateColor()
        local r, g, b = T.textSecondary[1], T.textSecondary[2], T.textSecondary[3]
        if holder._expanded then
            r, g, b = T.accentBright[1], T.accentBright[2], T.accentBright[3]
        elseif holder._hovered then
            r, g, b = T.textPrimary[1], T.textPrimary[2], T.textPrimary[3]
        end
        if leftLine and rightLine then
            leftLine:SetColorTexture(r, g, b, 1.0)
            rightLine:SetColorTexture(r, g, b, 1.0)
        elseif fallbackText then
            fallbackText:SetTextColor(r, g, b, 1.0)
        end
    end

    local function ApplyGeometry(dir)
        if leftLine and rightLine then
            leftLine:SetStartPoint("CENTER", holder, -4.0, -2.1 * dir)
            leftLine:SetEndPoint("CENTER", holder, 0.58, 2.48 * dir)
            rightLine:SetStartPoint("CENTER", holder, 4.0, -2.1 * dir)
            rightLine:SetEndPoint("CENTER", holder, -0.58, 2.48 * dir)
        elseif fallbackText then
            fallbackText:SetText(dir >= 0 and "^" or "v")
        end
    end

    ApplyGeometry(-1)
    UpdateColor()

    if parentBtn and parentBtn.HookScript then
        parentBtn:HookScript("OnEnter", function()
            holder._hovered = true
            UpdateColor()
        end)
        parentBtn:HookScript("OnLeave", function()
            holder._hovered = false
            UpdateColor()
        end)
    end

    function holder:SetExpanded(expanded, instant)
        self._expanded = (expanded == true)
        self._targetDir = self._expanded and 1 or -1
        UpdateColor()
        if instant then
            self._dir = self._targetDir
            ApplyGeometry(self._dir)
            self:SetScript("OnUpdate", nil)
            return
        end
        self:SetScript("OnUpdate", function(f, elapsed)
            local step = ((elapsed or 0.016) / 0.11) * 2.0
            if f._dir < f._targetDir then
                f._dir = math.min(f._targetDir, f._dir + step)
            elseif f._dir > f._targetDir then
                f._dir = math.max(f._targetDir, f._dir - step)
            end
            ApplyGeometry(f._dir)
            if math.abs(f._dir - f._targetDir) < 0.001 then
                f._dir = f._targetDir
                ApplyGeometry(f._dir)
                f:SetScript("OnUpdate", nil)
            end
        end)
    end

    return holder
end


-- ----------------------------------------------------------------------------
-- 9. FLAT MATERIAL-DESIGN CHECKBOX (Vector Checkmark)
-- ----------------------------------------------------------------------------
function GSI_UI:SkinCheckbox(cb)
    if self ~= GSI_UI then
        cb = self
        self = GSI_UI
    end
    if not cb or cb._gsiSkinned then return cb end
    -- Before login the style is not known yet, and the Flat switch below cannot be undone
    if earlyDeferred and not self._styleOverride then
        earlyDeferred[#earlyDeferred + 1] = function() GSI_UI:SkinCheckbox(cb) end
        return cb
    end
    if IsBlizzard() and self.BlizzSkinCheckbox then
        return self:BlizzSkinCheckbox(cb)
    end
    cb._gsiSkinned = true

    local T = self:GetTheme()

    local function StripBlizzTex(tex)
        if not tex then return end
        if tex.SetTexture then pcall(tex.SetTexture, tex, nil) end
        if tex.SetAtlas then pcall(tex.SetAtlas, tex, nil) end
        if tex.SetAlpha then tex:SetAlpha(0) end
        if tex.Hide then tex:Hide() end
        if hooksecurefunc and tex.Show and not tex._gsiHiddenHook then
            tex._gsiHiddenHook = true
            hooksecurefunc(tex, "Show", function(t)
                t:SetAlpha(0)
                t:Hide()
            end)
        end
    end

    if cb.SetNormalTexture then pcall(cb.SetNormalTexture, cb, "") end
    if cb.SetPushedTexture then pcall(cb.SetPushedTexture, cb, "") end
    if cb.SetHighlightTexture then pcall(cb.SetHighlightTexture, cb, "") end
    if cb.SetCheckedTexture then pcall(cb.SetCheckedTexture, cb, "") end
    if cb.SetDisabledCheckedTexture then pcall(cb.SetDisabledCheckedTexture, cb, "") end

    StripBlizzTex(cb.GetNormalTexture and cb:GetNormalTexture())
    StripBlizzTex(cb.GetPushedTexture and cb:GetPushedTexture())
    StripBlizzTex(cb.GetHighlightTexture and cb:GetHighlightTexture())
    StripBlizzTex(cb.GetCheckedTexture and cb:GetCheckedTexture())
    StripBlizzTex(cb.GetDisabledCheckedTexture and cb:GetDisabledCheckedTexture())

    local numRegions = cb.GetNumRegions and cb:GetNumRegions() or 0
    for i = 1, numRegions do
        local reg = select(i, cb:GetRegions())
        if reg and reg.GetObjectType and reg:GetObjectType() == "Texture" then
            StripBlizzTex(reg)
        end
    end
    if cb.Left then StripBlizzTex(cb.Left) end
    if cb.Right then StripBlizzTex(cb.Right) end
    if cb.Middle then StripBlizzTex(cb.Middle) end
    if cb.bg then StripBlizzTex(cb.bg) end

    local w = cb.GetWidth and cb:GetWidth() or 32
    if w < 28 or w > 34 then
        cb:SetSize(28, 20)
    end

    -- Animated Sharp Sliding Toggle Switch (26x13 track + 9x9 gliding thumb)
    local track = CreateFrame("Frame", nil, cb)
    track:SetSize(26, 13)
    track:SetPoint("CENTER", cb, "CENTER", 0, 0)
    track:EnableMouse(false)
    self:SkinFrame(track, T.bgInput, false)
    cb._gsiBox = track

    local knob = track:CreateTexture(nil, "OVERLAY", nil, 2)
    knob:SetSize(9, 9)
    knob:SetColorTexture(1, 1, 1, 1)
    knob:SetPoint("LEFT", track, "LEFT", 2, 0)
    track.knob = knob
    cb._gsiKnobX = 2

    local function ApplyToggleVisual(t, checked, hovered)
        local offR, offG, offB, offA = 0.22, 0.24, 0.30, 0.88
        local onR, onG, onB, onA = T.success[1], T.success[2], T.success[3], 1.0
        local r = offR + (onR - offR) * t
        local g = offG + (onG - offG) * t
        local b = offB + (onB - offB) * t
        local a = offA + (onA - offA) * t
        if track.bg then track.bg:SetVertexColor(r, g, b, a) end
        if track.SetBorderColor then
            if hovered then
                track:SetBorderColor(1, 1, 1, 0.38)
            else
                track:SetBorderColor(1, 1, 1, 0.14 + 0.16 * t)
            end
        end
        local x = 2 + 13 * t
        cb._gsiKnobX = x
        knob:ClearAllPoints()
        knob:SetPoint("LEFT", track, "LEFT", x, 0)
    end

    local function SyncVisual(instant)
        local checked = cb.GetChecked and cb:GetChecked() and true or false
        local targetT = checked and 1.0 or 0.0
        if instant == true or cb._gsiToggleT == nil then
            cb._gsiToggleT = targetT
            ApplyToggleVisual(targetT, checked, cb._gsiHovered)
            return
        end
        local startT = cb._gsiToggleT or 0.0
        if math.abs(startT - targetT) < 0.01 then
            ApplyToggleVisual(targetT, checked, cb._gsiHovered)
            return
        end
        GSI_UI:Animate(track, 0.12, function(eased)
            local cur = startT + (targetT - startT) * eased
            cb._gsiToggleT = cur
            ApplyToggleVisual(cur, checked, cb._gsiHovered)
        end, function()
            cb._gsiToggleT = targetT
            ApplyToggleVisual(targetT, checked, cb._gsiHovered)
        end, "easeOutCubic")
    end

    if hooksecurefunc and cb.SetChecked then
        hooksecurefunc(cb, "SetChecked", function() SyncVisual(false) end)
    end
    if cb.HookScript then
        cb:HookScript("PostClick", function() SyncVisual(false) end)
        cb:HookScript("OnEnter", function() cb._gsiHovered = true; ApplyToggleVisual(cb._gsiToggleT or 0, cb.GetChecked and cb:GetChecked(), true) end)
        cb:HookScript("OnLeave", function() cb._gsiHovered = false; ApplyToggleVisual(cb._gsiToggleT or 0, cb.GetChecked and cb:GetChecked(), false) end)
    end
    SyncVisual(true)
    return cb
end

-- ----------------------------------------------------------------------------
-- 10. ITEM NAME RESOLUTION & ASYNC CACHE REFRESH
-- ----------------------------------------------------------------------------
local _uiNameScanTip = nil
local function GetUINameScanTooltip()
    if not _uiNameScanTip then
        _uiNameScanTip = CreateFrame("GameTooltip", "GSI_UINameScanTooltip", nil, "GameTooltipTemplate")
        _uiNameScanTip:SetOwner(WorldFrame or UIParent, "ANCHOR_NONE")
    end
    return _uiNameScanTip
end

local _itemInfoRefreshPending = false
local function EnsureItemInfoListener()
    if GSI_UI._itemInfoListener then return end
    local f = CreateFrame("Frame")
    pcall(f.RegisterEvent, f, "GET_ITEM_INFO_RECEIVED")
    f:SetScript("OnEvent", function()
        if _itemInfoRefreshPending then return end
        _itemInfoRefreshPending = true
        local function DoRefresh()
            _itemInfoRefreshPending = false
            -- No resets here: any item data (chat links, the auction house, the Recommendations list) used to
            -- throw away every score and parsed stat; ItemData.lua resets only when a kept sum lacked the item.
            if GSI_UI.mainFrame and GSI_UI.mainFrame:IsShown() and GSI_UI.RefreshPanel then
                pcall(GSI_UI.RefreshPanel, GSI_UI)
            end
            if GSI_UI.merchantOverlay and GSI_UI.merchantOverlay:IsShown() and GSI_UI.UpdateMerchantPanel then
                pcall(GSI_UI.UpdateMerchantPanel, GSI_UI)
            end
        end
        if C_Timer and C_Timer.After then
            C_Timer.After(0.3, DoRefresh)
        else
            DoRefresh()
        end
    end)
    GSI_UI._itemInfoListener = f
end

function GSI_UI:ResolveItemDisplayText(link, invSlotID, bagID, bagSlot)
    if self ~= GSI_UI then
        link, invSlotID, bagID, bagSlot = self, link, invSlotID, bagID
        self = GSI_UI
    end
    if not link or link == "" then return "" end

    local existing = link:match("|h%[([^%]]+)%]|h")
    if existing and existing ~= "" then
        return link
    end

    EnsureItemInfoListener()

    local itemName, fullLink = GetItemInfo(link)
    if fullLink then
        local fullExisting = fullLink:match("|h%[([^%]]+)%]|h")
        if fullExisting and fullExisting ~= "" then
            return fullLink
        end
    end
    if itemName and itemName ~= "" then
        return (link:gsub("|h%[%]|h", "|h[" .. itemName .. "]|h"))
    end

    -- Fallback: query hidden GameTooltip for equipped/bag/hyperlink item name
    local tip = GetUINameScanTooltip()
    tip:ClearLines()
    local ok = false
    if invSlotID then
        ok = pcall(tip.SetInventoryItem, tip, "player", invSlotID)
    elseif bagID and bagSlot then
        ok = pcall(tip.SetBagItem, tip, bagID, bagSlot)
    else
        ok = pcall(tip.SetHyperlink, tip, link)
    end
    if ok and (tip:NumLines() or 0) > 0 then
        local fs = _G["GSI_UINameScanTooltipTextLeft1"]
        local rawName = fs and fs:GetText()
        if rawName and rawName ~= "" then
            local clean = rawName:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
            local lower = clean:lower()
            if clean ~= "" and not lower:find("retrieving item") and not lower:find("gegenstandsinformationen") then
                return (link:gsub("|h%[%]|h", "|h[" .. clean .. "]|h"))
            end
        end
    end

    local itemID = tonumber(link:match("item:(%d+)")) or select(1, GetItemInfoInstant(link))
    if itemID and C_Item and C_Item.RequestLoadItemDataByID then
        pcall(C_Item.RequestLoadItemDataByID, itemID)
    end

    return "|cff888894Loading...|r"
end
