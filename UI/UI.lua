-- ============================================================================
-- GearSetImprover (GSI) -- UI.lua (WoW Forever)
-- Premium Design System: "iOS Liquid Glass & Bento Precision"
-- Main Application Shell: Header, Dynamic Island, Floating Sidebar & Routing
-- ============================================================================

GSI_UI = GSI_UI or {}

local L = GSI_L

local GetItemInfo = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo or function() return nil end
local GetItemInfoInstant = (C_Item and C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant or function() return nil end
local BackdropTemplateMixin = _G.BackdropTemplateMixin
local BACKDROP_TEMPLATE = BackdropTemplateMixin and "BackdropTemplate" or nil

local function SkinFrame(f, s, t) if GSI_UI.SkinFrame then return GSI_UI:SkinFrame(f, s, t) end end
local function SkinCard(f, i) if GSI_UI.SkinCard then return GSI_UI:SkinCard(f, i) end end
local function SkinButton(b, r, p) if GSI_UI.SkinButton then return GSI_UI:SkinButton(b, r, p) end end
local function CreateText(p, s, t, j) if GSI_UI.CreateText then return GSI_UI:CreateText(p, s, t, j) end end
local function CreatePill(p, t, v) if GSI_UI.CreatePill then return GSI_UI:CreatePill(p, t, v) end end
local function CreateBadge(p, t, c) if GSI_UI.CreateBadge then return GSI_UI:CreateBadge(p, t, c) end end
local function ApplyMicroBorder(f, c, tc) if GSI_UI.ApplyMicroBorder then return GSI_UI:ApplyMicroBorder(f, c, tc) end end
local function PP(pixels) return GSI_UI.PP and GSI_UI:PP(pixels) or (pixels or 1) end

local print = function(...)
    if GSI_Print then
        GSI_Print(...)
    elseif not (GearSetImproverDB and (GearSetImproverDB.disableChatOutput or GearSetImproverDB.disableChat)) then
        _G.print(...)
    end
end

local function ParseSpecAndModeTokens(tokens)
    if GSI_UI.ParseSpecAndModeTokens then
        return GSI_UI.ParseSpecAndModeTokens(tokens)
    end
    if _G.GSI_ParseSpecAndModeTokens then
        return _G.GSI_ParseSpecAndModeTokens(tokens)
    end
    return nil, nil
end

local T = GSI_UI.THEME

-- ----------------------------------------------------------------------------
-- 1. HAUPTFENSTER (Main Application Shell - 940 x 660 Obsidian Canvas)
-- ----------------------------------------------------------------------------
-- The tabs are laid out for this size, so it is also the smallest the window can be made
local WINDOW_MIN_W, WINDOW_MIN_H = 940, 660

local mainFrame = CreateFrame("Frame", "GSI_MainFrame", UIParent, BACKDROP_TEMPLATE)
GSI_UI.mainFrame = mainFrame
mainFrame:SetSize(WINDOW_MIN_W, WINDOW_MIN_H)
mainFrame:SetPoint("CENTER")
mainFrame:SetMovable(true)
mainFrame:SetResizable(true)
mainFrame:EnableMouse(true)
mainFrame:SetClampedToScreen(true)
-- Its size and place are kept in GearSetImproverDB.window for all characters, not by the client per character
if mainFrame.SetDontSavePosition then mainFrame:SetDontSavePosition(true) end
mainFrame:SetFrameStrata("HIGH")
mainFrame:SetFrameLevel(100)
if mainFrame.SetToplevel then mainFrame:SetToplevel(true) end
mainFrame:Hide()

-- iOS Liquid Glass Surface & Feathered Depth Shadow
SkinFrame(mainFrame, "dialog", true)
if GSI_UI.AddSoftShadow then GSI_UI:AddSoftShadow(mainFrame, 16) end

-- Ambient Mesh Glow Orbs (Apple Dark Mode Depth)
local crA, cgA, cbA = GSI_UI:GetClassColor()
if GSI_UI.AddAmbientGlow then
    mainFrame.meshGlowTop = GSI_UI:AddAmbientGlow(mainFrame, crA, cgA, cbA, 0.11, 360, "TOPLEFT", -40, 40, true)
    mainFrame.meshGlowBot = GSI_UI:AddAmbientGlow(mainFrame, 0.25, 0.55, 1.0, 0.08, 340, "BOTTOMRIGHT", 40, -40, true)
end

-- Sleek 2px Class-Accent Top Highlight Bar
local topAccent = mainFrame:CreateTexture(nil, "OVERLAY", nil, 5)
topAccent:SetPoint("TOPLEFT", mainFrame, "TOPLEFT", 1, -1)
topAccent:SetPoint("TOPRIGHT", mainFrame, "TOPRIGHT", -1, -1)
topAccent:SetHeight(PP(2))
topAccent:SetColorTexture(unpack(T.accent))
mainFrame.topAccent = topAccent

mainFrame.tabFrames = {}
GSI_UI.activeTab = "GEAR"

-- ----------------------------------------------------------------------------
-- SIZE AND PLACE: the header moves the window, the grip in its bottom right corner
-- resizes it. Both are saved in GearSetImproverDB.window ({ width, height, left, top }
-- in UIParent's coordinates), which is account-wide: every character opens the window
-- the same. The window is UIParent's child at scale 1, so its coordinates are UIParent's.
-- ----------------------------------------------------------------------------
local function InLockdown()
    return InCombatLockdown and InCombatLockdown() and mainFrame:IsProtected()
end

local function SaveGeometry()
    local left, top = mainFrame:GetLeft(), mainFrame:GetTop()
    if not (left and top) then return end
    if not GearSetImproverDB then GearSetImproverDB = {} end
    GearSetImproverDB.window = {
        width = math.floor(mainFrame:GetWidth() + 0.5),
        height = math.floor(mainFrame:GetHeight() + 0.5),
        left = math.floor(left + 0.5),
        top = math.floor(top + 0.5),
    }
end

-- Sizes and places the window as saved, kept on the screen (another resolution or UI scale may
-- have made it smaller); the smallest size in the middle of the screen when nothing is saved
function GSI_UI:ApplyWindowGeometry()
    if InLockdown() then return end
    local saved = GearSetImproverDB and GearSetImproverDB.window
    local width = type(saved) == "table" and tonumber(saved.width)
    local height = type(saved) == "table" and tonumber(saved.height)
    local left = type(saved) == "table" and tonumber(saved.left)
    local top = type(saved) == "table" and tonumber(saved.top)
    mainFrame:ClearAllPoints()
    if not (width and height and left and top) then
        mainFrame:SetSize(WINDOW_MIN_W, WINDOW_MIN_H)
        mainFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        return
    end
    local screenW, screenH = UIParent:GetWidth(), UIParent:GetHeight()
    width = math.max(WINDOW_MIN_W, math.min(width, screenW))
    height = math.max(WINDOW_MIN_H, math.min(height, screenH))
    left = math.max(0, math.min(left, screenW - width))
    top = math.min(screenH, math.max(height, top))
    mainFrame:SetSize(width, height)
    mainFrame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
end

-- Back to the smallest size in the middle of the screen (Settings > General)
function GSI_UI:ResetWindowGeometry()
    if InLockdown() then return end
    if GearSetImproverDB then GearSetImproverDB.window = nil end
    self:ApplyWindowGeometry()
end

-- A move or resize ends when the mouse is let go; and when the window closes during one (Escape)
local function StartMoving()
    if InLockdown() then return end
    mainFrame._gsiSizing = true
    mainFrame:StartMoving()
end

local function StopMoving()
    if not mainFrame._gsiSizing then return end
    mainFrame._gsiSizing = nil
    mainFrame:StopMovingOrSizing()
    SaveGeometry()
end
mainFrame:HookScript("OnHide", StopMoving)

local resizeGrip = CreateFrame("Button", nil, mainFrame)
resizeGrip:SetSize(16, 16)
resizeGrip:SetPoint("BOTTOMRIGHT", mainFrame, "BOTTOMRIGHT", -3, 3)
resizeGrip:SetFrameStrata("HIGH")
resizeGrip:SetFrameLevel(130)
resizeGrip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
resizeGrip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
resizeGrip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
resizeGrip:SetScript("OnMouseDown", function(_, button)
    if button ~= "LeftButton" or InLockdown() then return end
    -- From the size the tabs need up to the whole screen, which may have changed since the last time
    local maxW = math.max(WINDOW_MIN_W, UIParent:GetWidth())
    local maxH = math.max(WINDOW_MIN_H, UIParent:GetHeight())
    if mainFrame.SetResizeBounds then
        mainFrame:SetResizeBounds(WINDOW_MIN_W, WINDOW_MIN_H, maxW, maxH)
    elseif mainFrame.SetMinResize then
        mainFrame:SetMinResize(WINDOW_MIN_W, WINDOW_MIN_H)
        mainFrame:SetMaxResize(maxW, maxH)
    end
    mainFrame._gsiSizing = true
    mainFrame:StartSizing("BOTTOMRIGHT")
end)
resizeGrip:SetScript("OnMouseUp", StopMoving)
mainFrame.resizeGrip = resizeGrip

-- The saved size and place are known once the saved variables are loaded: they are put on when
-- the window first opens
mainFrame:HookScript("OnShow", function()
    if mainFrame._gsiPlaced or InLockdown() then return end
    mainFrame._gsiPlaced = true
    GSI_UI:ApplyWindowGeometry()
end)

-- ----------------------------------------------------------------------------
-- 2. HEADER BAR (Height: 52px Open Translucent Toolbar + Bottom Hairline)
-- ----------------------------------------------------------------------------
mainFrame.header = CreateFrame("Frame", nil, mainFrame)
mainFrame.header:SetPoint("TOPLEFT", 1, -2)
mainFrame.header:SetPoint("TOPRIGHT", -1, -2)
mainFrame.header:SetHeight(52)
mainFrame.header:SetFrameStrata("HIGH")
mainFrame.header:SetFrameLevel(105)
mainFrame.header:EnableMouse(true)
mainFrame.header:RegisterForDrag("LeftButton")
mainFrame.header:SetScript("OnDragStart", StartMoving)
mainFrame.header:SetScript("OnDragStop", StopMoving)
mainFrame.header.bg = mainFrame.header:CreateTexture(nil, "BACKGROUND")
mainFrame.header.bg:SetAllPoints()
mainFrame.header.bg:SetColorTexture(unpack(T.bgHeader))

local hDivider = mainFrame.header:CreateTexture(nil, "OVERLAY")
hDivider:SetPoint("BOTTOMLEFT", mainFrame.header, "BOTTOMLEFT", 0, 0)
hDivider:SetPoint("BOTTOMRIGHT", mainFrame.header, "BOTTOMRIGHT", 0, 0)
hDivider:SetHeight(PP(1))
hDivider:SetColorTexture(1, 1, 1, 0.08)

-- Brand Logo (iOS App Icon Squircle 28x28)
mainFrame.iconFrame = CreateFrame("Frame", nil, mainFrame.header)
mainFrame.iconFrame:SetSize(28, 28)
mainFrame.iconFrame:SetPoint("LEFT", 12, 0)

mainFrame.icon = mainFrame.iconFrame:CreateTexture(nil, "ARTWORK")
mainFrame.icon:SetAllPoints()
mainFrame.icon:SetTexture("Interface\\AddOns\\GearSetImprover\\Textures\\icon.png")
mainFrame.icon:SetTexCoord(0.04, 0.96, 0.04, 0.96)
if GSI_UI.SkinItemIcon then
    GSI_UI:SkinItemIcon(mainFrame.icon, mainFrame.iconFrame)
    if mainFrame.iconFrame._iconBorder and mainFrame.iconFrame._iconBorder.SetBorderColor then
        mainFrame.iconFrame._iconBorder:SetBorderColor(unpack(T.borderSpecular))
    end
end

-- Brand Typography
mainFrame.title = CreateText(mainFrame.header, "TITLE", "GEARSET IMPROVER", "LEFT")
mainFrame.title:SetPoint("LEFT", mainFrame.iconFrame, "RIGHT", 10, 5)

mainFrame.subtitle = CreateText(mainFrame.header, "SMALL", L["WOW FOREVER"], "LEFT")
mainFrame.subtitle:SetPoint("TOPLEFT", mainFrame.title, "BOTTOMLEFT", 0, -1)
mainFrame.subtitle:SetTextColor(unpack(T.accentBright))

-- Schließen-Button (Sharp Glass + Material Close Icon)
mainFrame.close = CreateFrame("Button", nil, mainFrame.header, BACKDROP_TEMPLATE)
mainFrame.close:SetSize(28, 28)
mainFrame.close:SetPoint("RIGHT", mainFrame.header, "RIGHT", -10, 0)
mainFrame.close:SetFrameStrata("HIGH")
mainFrame.close:SetFrameLevel(120)
mainFrame.close:EnableMouse(true)
mainFrame.close:RegisterForClicks("LeftButtonUp", "RightButtonUp")
SkinButton(mainFrame.close, nil, "SECONDARY")
mainFrame.close.icon = mainFrame.close:CreateTexture(nil, "ARTWORK")
mainFrame.close.icon:SetSize(13, 13)
mainFrame.close.icon:SetPoint("CENTER")
mainFrame.close.icon:SetTexture(GSI_UI.ICONS and GSI_UI.ICONS.CLOSE or "Interface\\Buttons\\UI-StopButton")
mainFrame.close.icon:SetVertexColor(unpack(T.textSecondary))
mainFrame.close:HookScript("OnEnter", function(b)
    if b.bg then b.bg:SetVertexColor(T.danger[1], T.danger[2], T.danger[3], 0.35) end
    if b.SetBorderColor then b:SetBorderColor(T.danger[1], T.danger[2], T.danger[3], 0.85) end
    if b.icon then b.icon:SetVertexColor(1, 0.45, 0.45, 1) end
end)
mainFrame.close:HookScript("OnLeave", function(b)
    if b.icon then b.icon:SetVertexColor(unpack(T.textSecondary)) end
end)
mainFrame.close:SetScript("OnClick", function() GSI_UI:SetWindowShown(mainFrame, false) end)

-- Open Frameless Score Metric (Header Right - 1px Vertical Hairlines)
local scoreWidget = CreateFrame("Frame", nil, mainFrame.header)
scoreWidget:SetSize(244, 32)
scoreWidget:SetPoint("RIGHT", mainFrame.close, "LEFT", -10, 0)
mainFrame.scoreWidget = scoreWidget

local swLeftDiv = scoreWidget:CreateTexture(nil, "ARTWORK")
swLeftDiv:SetSize(PP(1), 20)
swLeftDiv:SetPoint("LEFT", scoreWidget, "LEFT", 0, 0)
swLeftDiv:SetColorTexture(1, 1, 1, 0.08)

local swRightDiv = scoreWidget:CreateTexture(nil, "ARTWORK")
swRightDiv:SetSize(PP(1), 20)
swRightDiv:SetPoint("RIGHT", scoreWidget, "RIGHT", 0, 0)
swRightDiv:SetColorTexture(1, 1, 1, 0.08)

scoreWidget.lbl = CreateText(scoreWidget, "SMALL", L["GEAR SCORE"], "LEFT")
scoreWidget.lbl:SetPoint("LEFT", 12, 0)
if scoreWidget.lbl.SetWordWrap then scoreWidget.lbl:SetWordWrap(false) end

scoreWidget.val = CreateText(scoreWidget, "MONO_NUM", "0.0", "LEFT")
scoreWidget.val:SetPoint("LEFT", scoreWidget.lbl, "RIGHT", 8, 0)
scoreWidget.val:SetTextColor(unpack(T.textPrimary))
if scoreWidget.val.SetWordWrap then scoreWidget.val:SetWordWrap(false) end

scoreWidget.deltaPill = CreatePill(scoreWidget, L["OPTIMAL"], "ACCENT")
scoreWidget.deltaPill:SetPoint("RIGHT", -6, 0)
scoreWidget.val:SetPoint("RIGHT", scoreWidget.deltaPill, "LEFT", -8, 0)

-- What the score's colour means, on hovering it. The clicks go on to the header, which moves the window.
if scoreWidget.SetMouseMotionEnabled then
    scoreWidget:SetMouseMotionEnabled(true)
    if scoreWidget.SetMouseClickEnabled then scoreWidget:SetMouseClickEnabled(false) end
    scoreWidget:SetScript("OnEnter", function(w)
        if not (w.scale and GameTooltip) then return end
        GameTooltip:SetOwner(w, "ANCHOR_BOTTOM")
        GameTooltip:ClearLines()
        GameTooltip:AddLine(L["The color shows how high the score is for your spec, from gray to orange like item quality."],
            1, 1, 1, true)
        GameTooltip:AddDoubleLine(L["Best set of rare items"], string.format("%d", w.scale[2]), 0.8, 0.8, 0.8,
            GSI_ScoreColor:RGB(3))
        GameTooltip:AddDoubleLine(L["Best set of all gear"], string.format("%d", w.scale[3]), 0.8, 0.8, 0.8,
            GSI_ScoreColor:RGB(5))
        GameTooltip:Show()
    end)
    scoreWidget:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
end

-- The widget as wide as its label, the score and the pill need, never narrower than the layout's 244: the label and
-- the pill are longer in other languages ("ОЦЕНКА GSI", "ОПТИМАЛЬНО"), the score grows a digit, and the text size can
-- be raised. The spec and mode buttons left of it move along.
local function TextWidth(fs)
    return (fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth()) or fs:GetStringWidth() or 0
end
local function FitScoreWidget(w)
    local need = 12 + TextWidth(w.lbl) + 8 + TextWidth(w.val) + 8 + (w.deltaPill:GetWidth() or 0) + 6 + 4
    w:SetWidth(math.max(244, math.ceil(need)))
end

function GSI_UI:UpdateTitleScore()
    if not mainFrame or not mainFrame.scoreWidget then return end
    local score = 0
    local quality, scale
    if GSI_OptimizationEngine and GSI_OptimizationEngine.EvaluateSetup then
        local setup
        local ok, s = pcall(function()
            setup = GSI_OptimizationEngine:GetCurrentSetup()
            return GSI_OptimizationEngine:EvaluateSetup(setup)
        end)
        if ok and type(s) == "number" then
            score = s
            local okColor, q, sc = pcall(GSI_ScoreColor.OfSetup, GSI_ScoreColor, setup, score)
            if okColor then quality, scale = q, sc end
        end
    end

    mainFrame.scoreWidget.val:SetText(string.format("%.1f", score))
    mainFrame.scoreWidget.scale = scale
    if quality then
        mainFrame.scoreWidget.val:SetTextColor(GSI_ScoreColor:RGB(quality))
    else
        mainFrame.scoreWidget.val:SetTextColor(unpack(T.textPrimary))
    end

    local lastGain = GSI_UI.lastTotalGain or 0
    if lastGain and lastGain > 0.05 then
        mainFrame.scoreWidget.deltaPill:SetPillStyle(string.format("+%.1f", lastGain), "SUCCESS")
    else
        mainFrame.scoreWidget.deltaPill:SetPillStyle(L["OPTIMAL"], "ACCENT")
    end
    FitScoreWidget(mainFrame.scoreWidget)
end

-- ----------------------------------------------------------------------------
-- 3. DROPDOWNS: SPECIALIZATION & MODE
-- ----------------------------------------------------------------------------

local function GetPlayerClassKey()
    if GSI_ClassicData and GSI_ClassicData.GetPlayerClass then
        return GSI_ClassicData:GetPlayerClass()
    end
    local _, engClass = UnitClass("player")
    if engClass and engClass ~= "" then
        return string.upper(engClass)
    end
    return "WARRIOR"
end

local function LayoutSingleLineButtonText(btn, leftRel, leftPoint, leftX, rightRel, rightPoint, rightX)
    local fs = btn and btn.GetFontString and btn:GetFontString()
    if not fs then return end
    fs:ClearAllPoints()
    fs:SetPoint("LEFT", leftRel, leftPoint, leftX, 0)
    fs:SetPoint("RIGHT", rightRel, rightPoint, rightX, 0)
    fs:SetJustifyH("LEFT")
    if fs.SetJustifyV then fs:SetJustifyV("MIDDLE") end
    if fs.SetWordWrap then fs:SetWordWrap(false) end
end

-- Spec Button
mainFrame.specBtn = CreateFrame("Button", nil, mainFrame.header, BACKDROP_TEMPLATE)
mainFrame.specBtn:SetSize(168, 26)
mainFrame.specBtn:SetPoint("RIGHT", mainFrame.scoreWidget, "LEFT", -10, 0)
mainFrame.specBtn:SetFrameStrata("HIGH")
mainFrame.specBtn:SetFrameLevel(120)
mainFrame.specBtn:EnableMouse(true)
mainFrame.specBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
SkinButton(mainFrame.specBtn, L["Specialization"], "SECONDARY")

mainFrame.specBtn.icon = mainFrame.specBtn:CreateTexture(nil, "ARTWORK")
mainFrame.specBtn.icon:SetSize(16, 16)
mainFrame.specBtn.icon:SetPoint("LEFT", mainFrame.specBtn, "LEFT", 6, 0)
mainFrame.specBtn.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

mainFrame.specBtn.arrow = GSI_UI:CreateChevron(mainFrame.specBtn, 14)
mainFrame.specBtn.arrow:SetPoint("RIGHT", mainFrame.specBtn, "RIGHT", -6, 0)

mainFrame.specBtn:SetText(L["Specialization"])
LayoutSingleLineButtonText(mainFrame.specBtn, mainFrame.specBtn.icon, "RIGHT", 5, mainFrame.specBtn.arrow, "LEFT", -3)

-- Mode Button (Single Target / AoE / Survival / Threat)
mainFrame.modeBtn = CreateFrame("Button", nil, mainFrame.header, BACKDROP_TEMPLATE)
mainFrame.modeBtn:SetSize(140, 26)
mainFrame.modeBtn:SetPoint("RIGHT", mainFrame.specBtn, "LEFT", -8, 0)
mainFrame.modeBtn:SetFrameStrata("HIGH")
mainFrame.modeBtn:SetFrameLevel(120)
mainFrame.modeBtn:EnableMouse(true)
mainFrame.modeBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
SkinButton(mainFrame.modeBtn, L["Mode"], "SECONDARY")

mainFrame.modeBtn.arrow = GSI_UI:CreateChevron(mainFrame.modeBtn, 14)
mainFrame.modeBtn.arrow:SetPoint("RIGHT", mainFrame.modeBtn, "RIGHT", -6, 0)

mainFrame.modeBtn:SetText(L["Mode"])
LayoutSingleLineButtonText(mainFrame.modeBtn, mainFrame.modeBtn, "LEFT", 8, mainFrame.modeBtn.arrow, "LEFT", -3)

-- Click backdrop to close open dropdowns
local specMenu, modeMenu -- set below; the backdrop closes both
local closeMenuFrame = CreateFrame("Button", "GSI_DropdownBackdrop", UIParent)
closeMenuFrame:SetFrameStrata("FULLSCREEN_DIALOG")
closeMenuFrame:SetFrameLevel(450)
closeMenuFrame:SetAllPoints(UIParent)
closeMenuFrame:EnableMouse(true)
closeMenuFrame:RegisterForClicks("LeftButtonUp", "RightButtonUp")
closeMenuFrame:SetScript("OnClick", function()
    if specMenu then specMenu:Hide() end
    if modeMenu then modeMenu:Hide() end
    closeMenuFrame:Hide()
end)
closeMenuFrame:Hide()

-- Spec Dropdown Menu Frame
specMenu = CreateFrame("Frame", "GSI_SpecDropdownMenu", UIParent, BACKDROP_TEMPLATE)
specMenu:SetSize(180, 116)
specMenu:SetFrameStrata("FULLSCREEN_DIALOG")
specMenu:SetFrameLevel(500)
specMenu:SetClampedToScreen(true)
specMenu:EnableMouse(true)
specMenu:Hide()
SkinFrame(specMenu, "card", true)
if GSI_UI.AddSoftShadow then GSI_UI:AddSoftShadow(specMenu, 12) end

specMenu:HookScript("OnShow", function(selfMenu)
    if GSI_UI.PopIn then GSI_UI:PopIn(selfMenu, { duration = 0.14, startScale = 0.94 }) end
    if mainFrame.specBtn and mainFrame.specBtn.arrow then
        mainFrame.specBtn.arrow:SetExpanded(true)
    end
end)
specMenu:HookScript("OnHide", function()
    if mainFrame.specBtn and mainFrame.specBtn.arrow then
        mainFrame.specBtn.arrow:SetExpanded(false)
    end
    if not (modeMenu and modeMenu:IsShown()) then
        closeMenuFrame:Hide()
    end
end)

local specMenuItems = {}

-- Top row: follow the spec the character plays (talent detection)
local specAutoItem = CreateFrame("Button", nil, specMenu, BACKDROP_TEMPLATE)
specAutoItem:SetSize(172, 25)
specAutoItem:SetPoint("TOP", 0, -4)
specAutoItem:SetFrameLevel(510)
specAutoItem:EnableMouse(true)
specAutoItem:RegisterForClicks("LeftButtonUp", "RightButtonUp")
SkinButton(specAutoItem, L["Auto"], "SECONDARY")
specAutoItem.icon = specAutoItem:CreateTexture(nil, "ARTWORK")
specAutoItem.icon:SetSize(16, 16)
specAutoItem.icon:SetPoint("LEFT", specAutoItem, "LEFT", 6, 0)
specAutoItem.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
specAutoItem.icon:SetTexture(136243) -- Trade_Engineering (gear)
LayoutSingleLineButtonText(specAutoItem, specAutoItem.icon, "RIGHT", 6, specAutoItem, "RIGHT", -6)
specAutoItem:SetScript("OnClick", function()
    specMenu:Hide()
    closeMenuFrame:Hide()
    if GSI_StatWeights and GSI_StatWeights.SetSpecAuto then
        GSI_StatWeights:SetSpecAuto(true)
    end
    GSI_UI:UpdateSpecButton()
    GSI_UI:UpdateModeUI()
    pcall(function() GSI_UI:UpdateTitleScore() end)
    GSI_UI:RefreshPanel(true)
    if GSI_UI.EquipSetForCurrentMode then GSI_UI:EquipSetForCurrentMode(nil, true) end
end)
specAutoItem:SetScript("OnEnter", function(selfBtn)
    GameTooltip:SetOwner(selfBtn, "ANCHOR_LEFT")
    GameTooltip:AddLine(L["Auto: current specialization"], 1, 0.82, 0)
    GameTooltip:AddLine(L["Scores follow the talent tree you have the most points in and switch by themselves when you respec. Picking a spec below pins it instead."], 1, 1, 1, true)
    GameTooltip:AddLine(L["Feral druids: Cat or Bear below sets your feral role and stays on Auto."], 0.7, 0.9, 1, true)
    GameTooltip:Show()
end)
specAutoItem:SetScript("OnLeave", function() GameTooltip:Hide() end)

for i = 1, 4 do
    local btn = CreateFrame("Button", nil, specMenu, BACKDROP_TEMPLATE)
    btn:SetSize(172, 25)
    btn:SetPoint("TOP", 0, -4 - (i*27))
    btn:SetFrameLevel(510)
    btn:EnableMouse(true)
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    SkinButton(btn, "Spec " .. i, "SECONDARY")

    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetSize(16, 16)
    icon:SetPoint("LEFT", btn, "LEFT", 6, 0)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    btn.icon = icon

    LayoutSingleLineButtonText(btn, icon, "RIGHT", 6, btn, "RIGHT", -6)

    btn.specIndex = i
    local specIdx = i
    btn:SetScript("OnClick", function(selfBtn)
        local targetSpec = (selfBtn and selfBtn.specIndex) or specIdx
        if GSI_StatWeights and GSI_StatWeights.ChooseSpec then
            GSI_StatWeights:ChooseSpec(targetSpec)
        elseif GearSetImproverDB then
            GearSetImproverDB.selectedSpec = targetSpec
        end
        specMenu:Hide()
        closeMenuFrame:Hide()
        GSI_UI:UpdateSpecButton()
        GSI_UI:UpdateModeUI()
        if GSI_ItemScore and GSI_ItemScore.ResetCache then GSI_ItemScore:ResetCache() end
        if GSI_OptimizationEngine and GSI_OptimizationEngine.ResetCache then GSI_OptimizationEngine:ResetCache() end
        pcall(function() GSI_UI:UpdateTitleScore() end)
        GSI_UI:RefreshPanel(true)
        -- The picked spec's set goes on (Settings: weights put on their set)
        if GSI_UI.EquipSetForCurrentMode then GSI_UI:EquipSetForCurrentMode(targetSpec, true) end
    end)
    specMenuItems[i] = btn
end

function GSI_UI:UpdateSpecButton()
    if not mainFrame or not mainFrame.specBtn then return end
    pcall(function()
        local class = GetPlayerClassKey()
        local specIndex = GSI_StatWeights:GetActiveSpecIndex()
        local classData = GSI_ClassicData and GSI_ClassicData.Classes and GSI_ClassicData.Classes[class]
        local specData = classData and classData.specs and classData.specs[specIndex]
        local specName = (specData and specData.name) or string.format("Spec %s", tostring(specIndex))
        local iconID = specData and specData.icon
        if not iconID or iconID == 0 then
            local fallbackIcons = {
                WARRIOR = 132341, PALADIN = 135920, HUNTER = 132212, ROGUE = 132292,
                PRIEST = 135940, SHAMAN = 136048, MAGE = 135846, WARLOCK = 136145, DRUID = 132276
            }
            iconID = fallbackIcons[class] or 134400
        end

        local isAuto = GSI_StatWeights.IsSpecAuto and GSI_StatWeights:IsSpecAuto()
        mainFrame.specBtn:SetText(isAuto and string.format(L["Auto: %s"], L[specName]) or L[specName])
        LayoutSingleLineButtonText(mainFrame.specBtn, mainFrame.specBtn.icon, "RIGHT", 5, mainFrame.specBtn.arrow, "LEFT", -3)
        if mainFrame.specBtn.icon then
            mainFrame.specBtn.icon:SetTexture(iconID)
        end
    end)
end

-- Mode Dropdown Menu Frame
modeMenu = CreateFrame("Frame", "GSI_ModeDropdownMenu", UIParent, BACKDROP_TEMPLATE)
modeMenu:SetSize(148, 64)
modeMenu:SetFrameStrata("FULLSCREEN_DIALOG")
modeMenu:SetFrameLevel(500)
modeMenu:SetClampedToScreen(true)
modeMenu:EnableMouse(true)
modeMenu:Hide()
SkinFrame(modeMenu, "card", true)
if GSI_UI.AddSoftShadow then GSI_UI:AddSoftShadow(modeMenu, 12) end

modeMenu:HookScript("OnShow", function(selfMenu)
    if GSI_UI.PopIn then GSI_UI:PopIn(selfMenu, { duration = 0.14, startScale = 0.94 }) end
    if mainFrame.modeBtn and mainFrame.modeBtn.arrow then
        mainFrame.modeBtn.arrow:SetExpanded(true)
    end
end)
modeMenu:HookScript("OnHide", function()
    if mainFrame.modeBtn and mainFrame.modeBtn.arrow then
        mainFrame.modeBtn.arrow:SetExpanded(false)
    end
    if not (specMenu and specMenu:IsShown()) then
        closeMenuFrame:Hide()
    end
end)

local modeMenuItems = {}
for i = 1, 3 do -- the third: Discipline's DPS
    local btn = CreateFrame("Button", nil, modeMenu, BACKDROP_TEMPLATE)
    btn:SetSize(140, 25)
    btn:SetPoint("TOP", 0, -4 - ((i-1)*27))
    btn:SetFrameLevel(510)
    btn:EnableMouse(true)
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    SkinButton(btn, "Mode " .. i, "SECONDARY")
    LayoutSingleLineButtonText(btn, btn, "LEFT", 8, btn, "RIGHT", -6)
    modeMenuItems[i] = btn
end

-- The name of a weights mode (weightMode: ST, AOE, Discipline's DPS)
local function WeightModeLabel(mode)
    if mode == "AOE" then return L["AoE / Trash"] end
    if mode == "DPS" then return L["Damage (DPS)"] end
    return L["Single Target"]
end

-- What the player gears for right now, as the header's dropdown names it
function GSI_UI:GetActiveModeLabel()
    if GSI_StatWeights:GetRole() == "tank" then
        local tMode = (GearSetImproverDB and GearSetImproverDB.tankMode) or "Survival"
        return (tMode == "Survival") and L["Survival"] or L["Threat / DPS"]
    end
    return WeightModeLabel(GSI_StatWeights:ResolveActiveMode())
end

function GSI_UI:UpdateModeUI()
    if not mainFrame or not mainFrame.modeBtn then return end
    pcall(function()
        mainFrame.modeBtn:SetText(GSI_UI:GetActiveModeLabel())
        LayoutSingleLineButtonText(mainFrame.modeBtn, mainFrame.modeBtn, "LEFT", 8, mainFrame.modeBtn.arrow, "LEFT", -3)
    end)
end

mainFrame.specBtn:SetScript("OnClick", function()
    local ok, err = pcall(function()
        if specMenu:IsShown() then
            specMenu:Hide()
            closeMenuFrame:Hide()
            return
        end
        if modeMenu then modeMenu:Hide() end
        local class = GetPlayerClassKey()
        local classData = GSI_ClassicData and GSI_ClassicData.Classes and GSI_ClassicData.Classes[class]
        local numSpecs = (class == "DRUID") and 4 or 3
        specMenu:SetHeight(((numSpecs + 1) * 27) + 8)

        local currentSpec = GSI_StatWeights:GetActiveSpecIndex()
        local isAuto = GSI_StatWeights.IsSpecAuto and GSI_StatWeights:IsSpecAuto()
        local detected = GSI_StatWeights.DetectCurrentSpec and GSI_StatWeights:DetectCurrentSpec() or currentSpec
        local detData = classData and classData.specs and classData.specs[detected]
        local autoLabel = string.format(L["Auto: %s"], L[(detData and detData.name) or string.format("Spec %s", tostring(detected))])
        specAutoItem:SetText(isAuto and string.format("|cff00ff00%s|r", autoLabel) or autoLabel)
        LayoutSingleLineButtonText(specAutoItem, specAutoItem.icon, "RIGHT", 6, specAutoItem, "RIGHT", -6)
        for i = 1, 4 do
            if i <= numSpecs then
                local specData = classData and classData.specs and classData.specs[i]
                local name = L[(specData and specData.name) or string.format("Spec %s", i)]
                local icon = specData and specData.icon or 134400
                if i == currentSpec and not isAuto then
                    specMenuItems[i]:SetText(string.format("|cff00ff00%s|r", name))
                else
                    specMenuItems[i]:SetText(name)
                end
                LayoutSingleLineButtonText(specMenuItems[i], specMenuItems[i].icon, "RIGHT", 6, specMenuItems[i], "RIGHT", -6)
                if specMenuItems[i].icon then
                    specMenuItems[i].icon:SetTexture(icon)
                end
                specMenuItems[i]:Show()
            else
                specMenuItems[i]:Hide()
            end
        end
        specMenu:ClearAllPoints()
        specMenu:SetPoint("TOPRIGHT", mainFrame.specBtn, "BOTTOMRIGHT", 0, -2)
        closeMenuFrame:Show()
        specMenu:Show()
        if specMenu.Raise then specMenu:Raise() end
    end)
    if not ok then
        print(L["|cffff0000[GSI ERROR]|r Spec dropdown error: "] .. tostring(err))
    end
end)

local function ConfigureModeMenuItem(btn, label, isSelected, onApply)
    if isSelected then
        btn:SetText(string.format("|cff00ff00%s|r", label))
    else
        btn:SetText(label)
    end
    LayoutSingleLineButtonText(btn, btn, "LEFT", 8, btn, "RIGHT", -6)
    btn:SetScript("OnClick", function()
        onApply()
        modeMenu:Hide()
        closeMenuFrame:Hide()
        GSI_UI:UpdateModeUI()
        if GSI_ItemScore and GSI_ItemScore.ResetCache then GSI_ItemScore:ResetCache() end
        if GSI_OptimizationEngine and GSI_OptimizationEngine.ResetCache then GSI_OptimizationEngine:ResetCache() end
        pcall(function() GSI_UI:UpdateTitleScore() end)
        GSI_UI:RefreshPanel(true)
        -- The spec's set for these weights goes on (Settings: weights put on their set)
        if GSI_UI.EquipSetForCurrentMode then GSI_UI:EquipSetForCurrentMode() end
    end)
    btn:Show()
end

mainFrame.modeBtn:SetScript("OnClick", function()
    local ok, err = pcall(function()
        if modeMenu:IsShown() then
            modeMenu:Hide()
            closeMenuFrame:Hide()
            return
        end
        if specMenu then specMenu:Hide() end

        local role = GSI_StatWeights:GetRole()
        local numItems = 2
        if role == "tank" then
            local currentTankMode = (GearSetImproverDB and GearSetImproverDB.tankMode) or "Survival"
            ConfigureModeMenuItem(modeMenuItems[1], L["Survival"], currentTankMode == "Survival", function()
                if GearSetImproverDB then GearSetImproverDB.tankMode = "Survival" end
            end)
            ConfigureModeMenuItem(modeMenuItems[2], L["Threat / DPS"], currentTankMode ~= "Survival", function()
                if GearSetImproverDB then GearSetImproverDB.tankMode = "DMG" end
            end)
        else
            local currentWeightMode = GSI_StatWeights:ResolveActiveMode()
            ConfigureModeMenuItem(modeMenuItems[1], WeightModeLabel("ST"), currentWeightMode == "ST", function()
                if GearSetImproverDB then GearSetImproverDB.weightMode = "ST" end
            end)
            ConfigureModeMenuItem(modeMenuItems[2], WeightModeLabel("AOE"), currentWeightMode == "AOE", function()
                if GearSetImproverDB then GearSetImproverDB.weightMode = "AOE" end
            end)
            -- Discipline played for damage (Smite)
            if GSI_Config and GSI_Config.SpecHasMode
                and GSI_Config:SpecHasMode(GetPlayerClassKey(), GSI_StatWeights:GetActiveSpecIndex(), "DPS") then
                ConfigureModeMenuItem(modeMenuItems[3], WeightModeLabel("DPS"), currentWeightMode == "DPS", function()
                    if GearSetImproverDB then GearSetImproverDB.weightMode = "DPS" end
                end)
                numItems = 3
            end
        end
        for i = numItems + 1, #modeMenuItems do modeMenuItems[i]:Hide() end
        modeMenu:SetHeight(10 + numItems * 27)

        modeMenu:ClearAllPoints()
        modeMenu:SetPoint("TOPRIGHT", mainFrame.modeBtn, "BOTTOMRIGHT", 0, -2)
        closeMenuFrame:Show()
        modeMenu:Show()
        if modeMenu.Raise then modeMenu:Raise() end
    end)
    if not ok then
        print(L["|cffff0000[GSI ERROR]|r Mode dropdown error: "] .. tostring(err))
    end
end)

closeMenuFrame:SetScript("OnClick", function()
    if specMenu then specMenu:Hide() end
    if modeMenu then modeMenu:Hide() end
    closeMenuFrame:Hide()
end)

mainFrame:HookScript("OnHide", function()
    if specMenu then specMenu:Hide() end
    if modeMenu then modeMenu:Hide() end
    if closeMenuFrame then closeMenuFrame:Hide() end
end)

mainFrame:HookScript("OnDragStart", function()
    if specMenu then specMenu:Hide() end
    if modeMenu then modeMenu:Hide() end
    if closeMenuFrame then closeMenuFrame:Hide() end
end)

-- ----------------------------------------------------------------------------
-- ESCAPE-CONTROLLER & PROXY (UISpecialFrames Integration)
-- Ermöglicht das Schließen des Addons per ESC-Taste.
-- Bei geöffneten Dropdowns oder Unterdialogen (Modals) schließt ESC gestaffelt
-- (LIFO: 1. ESC schließt Dropdown/Modal, 2. ESC schließt Hauptfenster).
-- ----------------------------------------------------------------------------
local escProxy = CreateFrame("Frame", "GSI_EscProxy", UIParent)
escProxy:Hide()
GSI_UI.escProxy = escProxy

local function GetActiveModalFrame()
    if GSI_UI.sellAllConfirm and GSI_UI.sellAllConfirm:IsShown() then return GSI_UI.sellAllConfirm end
    if specMenu and specMenu:IsShown() then return specMenu end
    if modeMenu and modeMenu:IsShown() then return modeMenu end
    if _G.GSI_ProfileDropdownMenu and _G.GSI_ProfileDropdownMenu:IsShown() then return _G.GSI_ProfileDropdownMenu end
    if _G.GSI_WeightsIOFrame and _G.GSI_WeightsIOFrame:IsShown() then return _G.GSI_WeightsIOFrame end
    if _G.GSI_ProfilePromptModal and _G.GSI_ProfilePromptModal:IsShown() then return _G.GSI_ProfilePromptModal end
    if _G.GSI_ImportProfileChoiceDialog and _G.GSI_ImportProfileChoiceDialog:IsShown() then return _G.GSI_ImportProfileChoiceDialog end
    if GSI_UI.creditsFrame and GSI_UI.creditsFrame:IsShown() then return GSI_UI.creditsFrame end
    if GSI_UI.tutorialFrame and GSI_UI.tutorialFrame:IsShown() then return GSI_UI.tutorialFrame end
    if GSI_UI.whatsNewFrame and GSI_UI.whatsNewFrame:IsShown() then return GSI_UI.whatsNewFrame end
    if GSI_UI.changelogFrame and GSI_UI.changelogFrame:IsShown() then return GSI_UI.changelogFrame end
    if _G.GSI_LogExportFrame and _G.GSI_LogExportFrame:IsShown() then return _G.GSI_LogExportFrame end
    return nil
end

function GSI_UI:HasOpenModals()
    return GetActiveModalFrame() ~= nil
end

function GSI_UI:RegisterModalForEscape(modalFrame)
    if not modalFrame then return end
    modalFrame:HookScript("OnShow", function()
        if GSI_UI.escProxy then GSI_UI.escProxy:Show() end
    end)
    modalFrame:HookScript("OnHide", function()
        if GSI_UI.escProxy and not (mainFrame and mainFrame:IsShown()) and not GSI_UI:HasOpenModals() then
            GSI_UI.escProxy:Hide()
        end
    end)
end

-- Proxy ist aktiv, solange das Hauptfenster oder ein Modal geöffnet ist
mainFrame:HookScript("OnShow", function()
    escProxy:Show()
end)

mainFrame:HookScript("OnHide", function()
    if not GSI_UI:HasOpenModals() then
        escProxy:Hide()
    end
end)

escProxy:SetScript("OnHide", function(self)
    -- Falls das Hauptfenster bereits regulär (z.B. X-Button) geschlossen wurde und keine Modals offen sind: abbrechen
    if not (mainFrame and mainFrame:IsShown()) and not GSI_UI:HasOpenModals() then
        return
    end

    local activeModal = GetActiveModalFrame()
    if activeModal then
        -- 1. ESC: Schließt das oberste Modal oder Dropdown-Menü
        activeModal:Hide()
        if closeMenuFrame and closeMenuFrame:IsShown() then
            closeMenuFrame:Hide()
        end
        -- Proxy sofort reaktivieren, falls das Hauptfenster oder ein weiteres Modal noch offen ist
        if (mainFrame and mainFrame:IsShown()) or GSI_UI:HasOpenModals() then
            if C_Timer and C_Timer.After then
                C_Timer.After(0, function()
                    if (mainFrame and mainFrame:IsShown()) or GSI_UI:HasOpenModals() then
                        self:Show()
                    end
                end)
            else
                self:Show()
            end
        end
    elseif mainFrame and mainFrame:IsShown() then
        -- 2. ESC: Hauptfenster schließen
        GSI_UI:SetWindowShown(mainFrame, false)
    end
end)

-- Registrierung in UISpecialFrames für sauberes, Taint-freies Schließen per ESC
if _G.UISpecialFrames then
    local registered = false
    for _, name in ipairs(_G.UISpecialFrames) do
        if name == "GSI_EscProxy" then
            registered = true
            break
        end
    end
    if not registered then
        table.insert(_G.UISpecialFrames, "GSI_EscProxy")
    end
end

-- ----------------------------------------------------------------------------
-- 4. SIDEBAR NAVIGATION (Open Translucent Sidebar + Right Hairline + Gliding Highlight)
-- ----------------------------------------------------------------------------
mainFrame.sidebar = CreateFrame("Frame", nil, mainFrame)
mainFrame.sidebar:SetPoint("TOPLEFT", 1, -54)
mainFrame.sidebar:SetPoint("BOTTOMLEFT", 1, 1)
mainFrame.sidebar:SetWidth(190)
mainFrame.sidebar:SetFrameStrata("HIGH")
mainFrame.sidebar:SetFrameLevel(105)
mainFrame.sidebar.bg = mainFrame.sidebar:CreateTexture(nil, "BACKGROUND")
mainFrame.sidebar.bg:SetAllPoints()
mainFrame.sidebar.bg:SetColorTexture(unpack(T.bgSidebar))

local sDivider = mainFrame.sidebar:CreateTexture(nil, "OVERLAY")
sDivider:SetPoint("TOPRIGHT", mainFrame.sidebar, "TOPRIGHT", 0, 0)
sDivider:SetPoint("BOTTOMRIGHT", mainFrame.sidebar, "BOTTOMRIGHT", 0, 0)
sDivider:SetWidth(PP(1))
sDivider:SetColorTexture(1, 1, 1, 0.08)

-- Smoothly Gliding Borderless Active Highlight
local activeCapsule = CreateFrame("Frame", nil, mainFrame.sidebar)
activeCapsule:SetSize(172, 46)
activeCapsule:SetFrameLevel(106)
activeCapsule.bg = activeCapsule:CreateTexture(nil, "BACKGROUND", nil, 0)
activeCapsule.bg:SetAllPoints()
activeCapsule.bg:SetColorTexture(unpack(T.accentSurface))
activeCapsule.pill = activeCapsule:CreateTexture(nil, "OVERLAY", nil, 4)
activeCapsule.pill:SetSize(PP(2), 26)
activeCapsule.pill:SetPoint("LEFT", 0, 0)
activeCapsule.pill:SetColorTexture(unpack(T.accentBright))
activeCapsule:Hide()
mainFrame.sidebar.activeCapsule = activeCapsule
mainFrame.sidebar._capsuleY = nil

local ICONS = GSI_UI.ICONS or {}
local TAB_DEFINITIONS = {
    -- One tab per question a player has; the line under a name says what the tab answers
    { id = "GEAR",     label = L["Gear"],          sub = L["Worn gear and bags"],           icon = ICONS.GEAR    or "Interface\\Icons\\INV_Chest_Chain_03" },
    { id = "RECS",     label = L["Gear to get"],   sub = L["Where to find better"],         icon = ICONS.RECS    or "Interface\\Icons\\INV_Misc_Book_11" },
    { id = "WEIGHTS",  label = L["Stat Weights"],  sub = L["What stats are worth"],         icon = ICONS.WEIGHTS or "Interface\\Icons\\Spell_Holy_MindVision" },
    { id = "MACROS",   label = L["Macros & Sets"], sub = L["Sets and bar buttons"],         icon = ICONS.MACROS  or "Interface\\Icons\\Trade_Engineering" },
    { id = "JUNK",     label = L["Clean-up"],      sub = L["Sell or disenchant"],           icon = ICONS.JUNK    or "Interface\\Icons\\INV_Enchant_Disenchant" },
    { id = "SETTINGS", label = L["Settings"],      sub = L["Options and look"],             icon = ICONS.SETTINGS or "Interface\\Icons\\INV_Misc_Gear_01" },
}

local tabButtons = {}
for i, tab in ipairs(TAB_DEFINITIONS) do
    local btn = CreateFrame("Button", nil, mainFrame.sidebar)
    local targetY = -12 - ((i - 1) * 52)
    btn:SetSize(172, 46)
    btn:SetPoint("TOPLEFT", 7, targetY)
    btn:SetFrameLevel(108)
    btn._targetY = targetY

    btn.bg = btn:CreateTexture(nil, "BACKGROUND")
    btn.bg:SetAllPoints()
    btn.bg:SetColorTexture(1, 1, 1, 1)
    btn.bg:SetVertexColor(0, 0, 0, 0)

    -- Clean Monochrome Material-Style Icon (no box/border)
    btn.iconFrame = CreateFrame("Frame", nil, btn)
    btn.iconFrame:SetSize(34, 34)
    btn.iconFrame:SetPoint("LEFT", 8, 0)

    btn.icon = btn.iconFrame:CreateTexture(nil, "ARTWORK")
    btn.icon:SetSize(32, 32)
    btn.icon:SetPoint("CENTER")
    btn.icon:SetTexture(tab.icon)
    btn.icon:SetTexCoord(0, 1, 0, 1)
    btn.icon:SetVertexColor(unpack(T.textSecondary))

    btn.title = CreateText(btn, "CARD_TITLE", tab.label, "LEFT")
    btn.title:SetPoint("TOPLEFT", btn, "TOPLEFT", 48, -9)
    btn.title:SetPoint("RIGHT", btn, "RIGHT", -8, 0)
    if btn.title.SetWordWrap then btn.title:SetWordWrap(false) end

    btn.sub = CreateText(btn, "SMALL", tab.sub, "LEFT")
    btn.sub:SetPoint("TOPLEFT", btn.title, "BOTTOMLEFT", 0, -4)
    btn.sub:SetPoint("RIGHT", btn, "RIGHT", -8, 0)
    if btn.sub.SetWordWrap then btn.sub:SetWordWrap(false) end

    btn:SetScript("OnEnter", function(selfBtn)
        if GSI_UI.activeTab ~= tab.id then
            selfBtn.bg:SetVertexColor(1, 1, 1, 0.05)
            selfBtn.title:SetTextColor(unpack(T.textPrimary))
            selfBtn.icon:SetVertexColor(unpack(T.textPrimary))
        end
    end)
    btn:SetScript("OnLeave", function(selfBtn)
        if GSI_UI.activeTab ~= tab.id then
            selfBtn.bg:SetVertexColor(0, 0, 0, 0)
            selfBtn.title:SetTextColor(unpack(T.textSecondary))
            selfBtn.icon:SetVertexColor(unpack(T.textSecondary))
        end
    end)
    btn:SetScript("OnClick", function()
        GSI_UI:SelectTab(tab.id)
    end)

    tabButtons[tab.id] = btn
end

-- Help at the bottom of the sidebar: the short guide to the tabs
local helpBtn = CreateFrame("Button", nil, mainFrame.sidebar, BACKDROP_TEMPLATE)
helpBtn:SetSize(168, 28)
helpBtn:SetPoint("BOTTOM", mainFrame.sidebar, "BOTTOM", 0, 12)
helpBtn:SetFrameLevel(108)
helpBtn:SetText(L["Help"])
SkinButton(helpBtn, L["Help"], "SECONDARY")
helpBtn:SetScript("OnClick", function()
    if GSI_UI.OpenTutorial then GSI_UI:OpenTutorial() end
end)
mainFrame.helpBtn = helpBtn

local function UpdateTabButtonsVisual(activeId)
    local targetY = nil
    for id, btn in pairs(tabButtons) do
        local isActive = (id == activeId)
        if isActive then
            if btn.bg then btn.bg:SetVertexColor(0, 0, 0, 0) end
            btn.title:SetTextColor(unpack(T.textPrimary))
            btn.sub:SetTextColor(unpack(T.accentBright))
            btn.icon:SetVertexColor(unpack(T.accentBright))
            targetY = btn._targetY
        else
            if btn.bg then btn.bg:SetVertexColor(0, 0, 0, 0) end
            btn.title:SetTextColor(unpack(T.textSecondary))
            btn.sub:SetTextColor(unpack(T.textMuted))
            btn.icon:SetVertexColor(unpack(T.textSecondary))
        end
    end

    local cap = mainFrame.sidebar and mainFrame.sidebar.activeCapsule
    if cap and targetY then
        cap:Show()
        local startY = mainFrame.sidebar._capsuleY
        if startY == nil then
            mainFrame.sidebar._capsuleY = targetY
            cap:ClearAllPoints()
            cap:SetPoint("TOPLEFT", mainFrame.sidebar, "TOPLEFT", 7, targetY)
        elseif math.abs(startY - targetY) > 0.5 then
            GSI_UI:Animate(cap, 0.16, function(eased)
                local curY = startY + (targetY - startY) * eased
                mainFrame.sidebar._capsuleY = curY
                cap:ClearAllPoints()
                cap:SetPoint("TOPLEFT", mainFrame.sidebar, "TOPLEFT", 7, curY)
            end, function()
                mainFrame.sidebar._capsuleY = targetY
                cap:ClearAllPoints()
                cap:SetPoint("TOPLEFT", mainFrame.sidebar, "TOPLEFT", 7, targetY)
            end, "easeOutCubic")
        end
    end
end

-- The shell above is built before the saved style is known (UI_Style.lua). When that style is not Flat, the
-- skin functions draw their part again; this does the same for what the shell coloured itself, and takes away
-- the Flat look's glow and accent line.
function GSI_UI:RestyleShell()
    if mainFrame.topAccent then mainFrame.topAccent:Hide() end
    if mainFrame.meshGlowTop then mainFrame.meshGlowTop:Hide() end
    if mainFrame.meshGlowBot then mainFrame.meshGlowBot:Hide() end
    mainFrame.header.bg:SetColorTexture(unpack(T.bgHeader))
    mainFrame.sidebar.bg:SetColorTexture(unpack(T.bgSidebar))
    activeCapsule.bg:SetColorTexture(unpack(T.accentSurface))
    activeCapsule.pill:SetColorTexture(unpack(T.accentBright))
    mainFrame.subtitle:SetTextColor(unpack(T.accentBright))
    mainFrame.close.icon:SetVertexColor(unpack(T.textSecondary))
    -- clear of the game's dialog border, which lies over the window's edge
    resizeGrip:ClearAllPoints()
    resizeGrip:SetPoint("BOTTOMRIGHT", mainFrame, "BOTTOMRIGHT", -7, 7)
    UpdateTabButtonsVisual(GSI_UI.activeTab)
end

function GSI_UI:SelectTab(tabId)
    if not mainFrame:IsShown() then
        GSI_UI:SetWindowShown(mainFrame, true)
    end
    GSI_UI.activeTab = tabId
    UpdateTabButtonsVisual(tabId)
    GSI_UI:RefreshPanel()
end

-- ----------------------------------------------------------------------------
-- 5. CONTENT AREA & ROUTING
-- ----------------------------------------------------------------------------
mainFrame.content = CreateFrame("Frame", nil, mainFrame)
mainFrame.content:SetPoint("TOPLEFT", mainFrame.sidebar, "TOPRIGHT", 0, 0)
mainFrame.content:SetPoint("BOTTOMRIGHT", -1, 1)
mainFrame.content:SetFrameStrata("HIGH")
mainFrame.content:SetFrameLevel(105)

mainFrame:HookScript("OnShow", function()
    GSI_UI._lastShownTab = GSI_UI.activeTab or "GEAR"
    if GSI_UI.PopIn then GSI_UI:PopIn(mainFrame, { duration = 0.14 }) end
    UpdateTabButtonsVisual(GSI_UI.activeTab or "GEAR")
    pcall(function() GSI_UI:UpdateTitleScore() end)
    pcall(function() GSI_UI:UpdateSpecButton() end)
    pcall(function() GSI_UI:UpdateModeUI() end)
    pcall(function() GSI_UI:RefreshPanel() end)
    if GSI_UI.activeTab == "GEAR" and GSI_UI.AnimateGearRadar then
        pcall(function() GSI_UI:AnimateGearRadar(mainFrame.tabFrames.GEAR) end)
    end

    -- Automatic optimization check on open
    if GSI_UI.ScheduleOptimization then
        GSI_UI:ScheduleOptimization(0.05, true)
    elseif GSI_UI.RunOptimization then
        GSI_UI:RunOptimization()
    end
end)

function GSI_UI:RefreshPanel(forceUpdate)
    if not mainFrame:IsShown() then return end

    local validTabs = { GEAR = true, RECS = true, WEIGHTS = true, MACROS = true, JUNK = true, SETTINGS = true, DEBUG = true }
    if not validTabs[GSI_UI.activeTab] then
        GSI_UI.activeTab = "GEAR"
    end
    local active = GSI_UI.activeTab

    for id, f in pairs(mainFrame.tabFrames) do
        if id ~= active then
            f:Hide()
        end
    end

    local switchedTab = (GSI_UI._lastShownTab ~= active)
    GSI_UI._lastShownTab = active
    local frame = mainFrame.tabFrames[active]
    if not frame then
        frame = CreateFrame("Frame", nil, mainFrame.content)
        frame:SetAllPoints()
        mainFrame.tabFrames[active] = frame

        if active == "GEAR" then self:DrawGear(frame)
        elseif active == "RECS" then self:DrawRecommendations(frame)
        elseif active == "WEIGHTS" then self:DrawWeights(frame)
        elseif active == "MACROS" then self:DrawMacros(frame)
        elseif active == "JUNK" then
            if self.DrawJunk then
                self:DrawJunk(frame)
            end
        elseif active == "SETTINGS" then self:DrawSettings(frame)
        elseif active == "CREDITS" then
            if self.DrawCredits then
                self:DrawCredits(frame)
            end
        elseif active == "DEBUG" then self:DrawDebug(frame) end
    end

    frame:Show()
    if switchedTab and GSI_UI.Animate then
        frame:SetAlpha(0.35)
        GSI_UI:Animate(frame, 0.12, function(p)
            if frame then frame:SetAlpha(0.35 + 0.65 * p) end
        end, function()
            if frame then frame:SetAlpha(1.0) end
        end, "easeOutCubic")
    else
        frame:SetAlpha(1.0)
    end

    if active == "GEAR" then
        pcall(function() self:UpdateGear(frame) end)
        if switchedTab and self.AnimateGearRadar then
            pcall(function() self:AnimateGearRadar(frame) end)
        end
    elseif active == "RECS" then pcall(function() self:UpdateRecommendations(frame, true) end)
    elseif active == "WEIGHTS" then pcall(function() self:UpdateWeights(frame) end)
    elseif active == "MACROS" then pcall(function() self:UpdateMacros(frame) end)
    elseif active == "JUNK" then
        if self.UpdateJunkList then
            pcall(function() self:UpdateJunkList(frame) end)
        end
    elseif active == "SETTINGS" then pcall(function() self:UpdateSettings(frame) end)
    elseif active == "CREDITS" then
        if self.UpdateCredits then
            pcall(function() self:UpdateCredits(frame) end)
        end
    end
end

-- Open or close the main window; in combat as well (see GSI_UI:SetWindowShown)
function GSI_UI:Toggle()
    self:SetWindowShown(mainFrame, not mainFrame:IsShown())
end

-- ----------------------------------------------------------------------------
-- 6. DEBUG LOG EXPORT
-- ----------------------------------------------------------------------------
function GSI_UI:DrawDebug(parent)
    local title = CreateText(parent, "TITLE", L["Debug & Optimization Log"], "LEFT")
    title:SetPoint("TOPLEFT", 18, -18)

    local btn = CreateFrame("Button", nil, parent, BACKDROP_TEMPLATE)
    btn:SetSize(160, 26)
    btn:SetPoint("TOPLEFT", 18, -50)
    SkinButton(btn, L["Export / Copy Log"], "SECONDARY")
    btn:SetScript("OnClick", function()
        if GSI_Logger and GSI_Logger.ShowExportWindow then
            GSI_Logger:ShowExportWindow()
        end
    end)
end

-- The settings are a tab of the window (UI_Tab_Settings.lua); pageId opens one of its pages
function GSI_UI:OpenSettings(pageId)
    if pageId and self.OpenSettingsPage then
        self:OpenSettingsPage(pageId)
    else
        self:SelectTab("SETTINGS")
    end
end

function GSI_UI:HandleSlashCommand(msg)
    local tokens = {}
    for word in (msg or ""):gmatch("%S+") do
        table.insert(tokens, word:lower())
    end

    if #tokens == 0 then
        self:Toggle()
        return
    end

    local cmd = tokens[1]
    table.remove(tokens, 1)

    if cmd == "help" or cmd == "?" then
        self:PrintSlashHelp()
        return
    end

    if cmd == "macro" or cmd == "macros" then
        self:OpenMacrosPage("MACROS")
        return
    end

    if cmd == "gear" or cmd == "best" or cmd == "bib" then
        self:SelectTab("GEAR")
        return
    end

    if cmd == "get" or cmd == "recs" or cmd == "upgrades" then
        self:SelectTab("RECS")
        return
    end

    if cmd == "wish" or cmd == "wishlist" then
        if GSI_WishList then GSI_WishList:SlashToggle() end
        return
    end

    if cmd == "cleanup" or cmd == "aussortieren" or cmd == "junk" then
        self:SelectTab("JUNK")
        return
    end

    if cmd == "weights" or cmd == "stats" then
        self:SelectTab("WEIGHTS")
        return
    end

    if cmd == "tutorial" then
        self:OpenTutorial()
        return
    end

    if cmd == "changelog" or cmd == "changelogs" then
        self:OpenChangelog()
        return
    end

    if cmd == "whatsnew" or cmd == "news" then
        self:OpenWhatsNew()
        return
    end

    if cmd == "credits" or cmd == "danksagung" then
        self:OpenCreditsModal()
        return
    end

    if cmd == "options" or cmd == "settings" or cmd == "config" then
        self:OpenSettings()
        return
    end

    if cmd == "rating" or cmd == "overlay" or cmd == "arrows" then
        self:OpenSettings("RATING")
        return
    end

    if cmd == "log" or cmd == "debug" or cmd == "export" then
        if GSI_Logger and GSI_Logger.ShowExportWindow then
            GSI_Logger:ShowExportWindow()
        end
        return
    end

    if cmd == "toast" or cmd == "testtoast" then
        if GSI_UpgradeToast and GSI_UpgradeToast.TestToast then
            GSI_UpgradeToast:TestToast()
        end
        return
    end

    if cmd == "anchor" or cmd == "toastanchor" then
        if GSI_UpgradeToast and GSI_UpgradeToast.ToggleAnchor then
            GSI_UpgradeToast:ToggleAnchor()
        end
        return
    end

    if cmd == "equip" or cmd == "bib" or cmd == "optimize" then
        local targetSpec, targetMode = ParseSpecAndModeTokens(tokens)
        self:EquipBestInBag(targetSpec, targetMode)
        return
    end

    if cmd == "spec" and (tokens[1] == "auto" or tokens[1] == "a") then
        GSI_StatWeights:SetSpecAuto(true)
        local spec = GSI_StatWeights:GetActiveSpecIndex()
        local cd = GSI_ClassicData and GSI_ClassicData.Classes and GSI_ClassicData.Classes[GetPlayerClassKey()]
        local sd = cd and cd.specs and cd.specs[spec]
        print(string.format(L["|cffffcc00[GearSetImprover]|r Specialization: |cff00ff00Auto|r (now |cff00ff00%s|r, follows your talents)."], L[(sd and sd.name) or string.format("Spec %s", spec)]))
        if GSI_UI.EquipSetForCurrentMode then GSI_UI:EquipSetForCurrentMode(spec, true) end
        return
    end

    if cmd == "set" then
        if GSI_UI.EquipSpecSet then
            GSI_UI:EquipSpecSet(GSI_StatWeights:GetActiveSpecIndex(), false, true)
        end
        return
    end

    -- Dual spec back and forth + the new spec's set (/gsi toggle, or /gsi go alone)
    if cmd == "toggle" or cmd == "dual" or cmd == "swap" or ((cmd == "go" or cmd == "switch") and #tokens == 0) then
        if GSI_UI.ToggleTalentGroup then GSI_UI:ToggleTalentGroup() end
        return
    end

    if cmd == "go" or cmd == "switch" then
        local targetSpec, targetMode = ParseSpecAndModeTokens(tokens)
        -- A spec word alone ("bear") keeps the mode you have; a mode word changes it
        if #tokens < 2 then targetMode = nil end
        if targetSpec and GSI_UI.GoToSpec then
            GSI_UI:GoToSpec(targetSpec, targetMode)
        else
            print(L["|cffffcc00[GearSetImprover]|r Usage: |cffffcc00/gsi go <spec> [mode]|r, e.g. |cffffcc00/gsi go bear|r or |cffffcc00/gsi go cat aoe|r."])
        end
        return
    end

    if cmd == "dump" then
        self:DebugDump(tokens[1])
        return
    end

    if cmd == "dumpapi" then
        self:DumpGlobalNames(tokens[1])
        return
    end

    if cmd == "spec" then
        local targetSpec = ParseSpecAndModeTokens(tokens)
        if targetSpec then
            GSI_StatWeights:ChooseSpec(targetSpec)
            if GSI_ItemScore and GSI_ItemScore.ResetCache then GSI_ItemScore:ResetCache() end
            if GSI_OptimizationEngine and GSI_OptimizationEngine.ResetCache then GSI_OptimizationEngine:ResetCache() end
            pcall(function() GSI_UI:UpdateSpecButton() end)
            pcall(function() GSI_UI:UpdateModeUI() end)
            pcall(function() GSI_UI:UpdateTitleScore() end)
            if mainFrame and mainFrame:IsShown() then GSI_UI:RefreshPanel(true) end
            local class = GetPlayerClassKey()
            local classData = GSI_ClassicData and GSI_ClassicData.Classes and GSI_ClassicData.Classes[class]
            local specData = classData and classData.specs and classData.specs[targetSpec]
            local specName = L[(specData and specData.name) or string.format("Spec %s", targetSpec)]
            print(string.format(L["|cffffcc00[GearSetImprover]|r Specialization set to |cff00ff00%s|r. Type |cffffcc00/gsi equip|r to equip Best Available Gear."], specName))
            if GSI_UI.EquipSetForCurrentMode then GSI_UI:EquipSetForCurrentMode(targetSpec, true) end
        else
            print(L["|cffffcc00[GearSetImprover]|r Specify a valid spec: 1-3 (or 1-4 for Druids) or spec name, or |cffffcc00auto|r. Example: |cffffcc00/gsi spec bear|r, |cffffcc00/gsi spec auto|r"])
        end
        return
    end

    if cmd == "mode" then
        local _, targetMode = ParseSpecAndModeTokens(tokens)
        -- "dps" while playing Discipline: its damage mode (the parser reads a
        -- priest's "dps" alone as Shadow)
        if tostring(tokens[1] or ""):lower() == "dps" and GSI_Config and GSI_Config.SpecHasMode
            and GSI_Config:SpecHasMode(GetPlayerClassKey(), GSI_StatWeights:GetActiveSpecIndex(), "DPS") then
            targetMode = { type = "dps", value = "DPS" }
        end
        if targetMode then
            if targetMode.type == "tank" then
                GearSetImproverDB.tankMode = targetMode.value
            else
                GearSetImproverDB.weightMode = targetMode.value
            end
            if GSI_ItemScore and GSI_ItemScore.ResetCache then GSI_ItemScore:ResetCache() end
            if GSI_OptimizationEngine and GSI_OptimizationEngine.ResetCache then GSI_OptimizationEngine:ResetCache() end
            pcall(function() GSI_UI:UpdateModeUI() end)
            pcall(function() GSI_UI:UpdateTitleScore() end)
            if mainFrame and mainFrame:IsShown() then GSI_UI:RefreshPanel(true) end
            print(string.format(L["|cffffcc00[GearSetImprover]|r Mode set to |cff00ff00%s|r. Type |cffffcc00/gsi equip|r to equip Best Available Gear."], targetMode.value))
            if GSI_UI.EquipSetForCurrentMode then GSI_UI:EquipSetForCurrentMode() end
        else
            print(L["|cffffcc00[GearSetImprover]|r Specify a valid mode: |cff00ff00survival|r, |cff00ff00threat|r, |cff00ff00st|r, or |cff00ff00aoe|r."])
        end
        return
    end

    local targetSpec, targetMode = ParseSpecAndModeTokens({ cmd, unpack(tokens) })
    if targetSpec or targetMode then
        self:EquipBestInBag(targetSpec, targetMode)
        return
    end

    self:Toggle()
end

-- ----------------------------------------------------------------------------
-- /gsi dump: diagnostics for localized clients. Writes what the client
-- reports for each equipped and bag item (GetItemStats, tooltip lines, what
-- the parser made of them), the localized stat format strings, the talent /
-- specialization APIs and the Equipment Manager sets into
-- GearSetImproverDB._dump, which reaches SavedVariables on /reload or logout.
-- "/gsi dump clear" removes it again.
-- ----------------------------------------------------------------------------
-- Developer tool: "/gsi dumpapi" saves the name of every global of this client
-- (and the functions of its C_ namespaces) to GearSetImproverDB._apiDump, one
-- per line; tools/luacheck-globals.js builds .luacheckrc's read_globals from it.
-- "/gsi dumpapi clear" removes it again.
function GSI_UI:DumpGlobalNames(arg)
    if not GearSetImproverDB then return end
    if arg == "clear" then
        GearSetImproverDB._apiDump = nil
        print("|cffffcc00[GearSetImprover]|r API dump removed.")
        return
    end
    local names = {}
    for k, v in pairs(_G) do
        if type(k) == "string" and k:match("^[%a_][%w_]*$") and not k:match("^GSI_") then
            names[#names + 1] = k
            if k:match("^C_") and type(v) == "table" then
                for fk, fv in pairs(v) do
                    if type(fk) == "string" and type(fv) == "function" then
                        names[#names + 1] = k .. "." .. fk
                    end
                end
            end
        end
    end
    table.sort(names)
    local build, buildNum = "?", "?"
    if GetBuildInfo then build, buildNum = GetBuildInfo() end
    GearSetImproverDB._apiDump = {
        build = tostring(build) .. "." .. tostring(buildNum),
        names = table.concat(names, "\n"),
    }
    print(string.format("|cffffcc00[GearSetImprover]|r %d global names saved; /reload writes them to SavedVariables.", #names))
end

function GSI_UI:DebugDump(arg)
    if not GearSetImproverDB then return end
    if arg == "clear" then
        GearSetImproverDB._dump = nil
        print(L["|cffffcc00[GearSetImprover]|r Diagnostics dump removed."])
        return
    end

    local d = { time = date and date("%Y-%m-%d %H:%M:%S") or "?" }
    d.locale = GetLocale and GetLocale() or "?"
    if GetBuildInfo then d.build = { GetBuildInfo() } end
    d.addonVersion = (C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata("GearSetImprover", "Version")) or "?"

    -- Localized strings the tooltip lines are built from
    d.globals = {}
    local wanted = {
        ARMOR_TEMPLATE = true, DPS_TEMPLATE = true, DAMAGE_TEMPLATE = true, SHIELD_BLOCK_TEMPLATE = true,
        ITEM_SET_BONUS = true, ITEM_SET_BONUS_GRAY = true, ITEM_RESIST_SINGLE = true, ITEM_RESIST_ALL = true,
        ITEM_SOCKET_BONUS = true, ITEM_MIN_LEVEL = true, ITEM_REQ_SKILL = true, DURABILITY_TEMPLATE = true,
    }
    pcall(function()
        for k, v in pairs(_G) do
            if type(k) == "string" and type(v) == "string"
               and (wanted[k] or k:find("^ITEM_MOD_") or k:find("^ITEM_SPELL_TRIGGER")) then
                d.globals[k] = v
            end
        end
    end)

    local function CopyStats(link)
        local fn = (C_Item and C_Item.GetItemStats) or _G.GetItemStats
        local out = {}
        if fn then
            local ok, t = pcall(fn, link)
            if ok and type(t) == "table" then
                for k, v in pairs(t) do out[tostring(k)] = v end
            end
        end
        return out
    end

    local function TooltipLines(link)
        local lines = {}
        if C_TooltipInfo and C_TooltipInfo.GetHyperlink then
            local ok, data = pcall(C_TooltipInfo.GetHyperlink, link)
            if ok and type(data) == "table" and type(data.lines) == "table" then
                for _, l in ipairs(data.lines) do
                    local left = l.leftText
                    if type(left) == "string" then
                        if l.rightText and l.rightText ~= "" then left = left .. "  ||  " .. l.rightText end
                        lines[#lines + 1] = left
                    end
                end
            end
        end
        return lines
    end

    local function Parsed(link)
        local out = {}
        if GSI_ItemScore and GSI_ItemScore.GetParsedStats then
            local ok, s = pcall(GSI_ItemScore.GetParsedStats, GSI_ItemScore, link)
            if ok and type(s) == "table" then
                for k, v in pairs(s) do
                    if type(v) == "number" and v ~= 0 then out[k] = v
                    elseif type(v) == "string" then out[k] = v end
                end
            end
        end
        return out
    end

    local function AddItem(list, where, link)
        list[#list + 1] = { where = where, link = link, stats = CopyStats(link), lines = TooltipLines(link), parsed = Parsed(link) }
    end

    d.items = {}
    for slot = 1, 19 do
        local link = GetInventoryItemLink("player", slot)
        if link then AddItem(d.items, "slot" .. slot, link) end
    end
    local getNumSlots = (C_Container and C_Container.GetContainerNumSlots) or _G.GetContainerNumSlots
    local getLink = (C_Container and C_Container.GetContainerItemLink) or _G.GetContainerItemLink
    local isEquippable = (C_Item and C_Item.IsEquippableItem) or _G.IsEquippableItem
    local bagCount = 0
    if getNumSlots and getLink then
        for bag = 0, (NUM_BAG_SLOTS or 4) do
            local ok, n = pcall(getNumSlots, bag)
            for s = 1, ((ok and type(n) == "number") and n or 0) do
                local link = getLink(bag, s)
                if link and bagCount < 40 and (not isEquippable or isEquippable(link)) then
                    bagCount = bagCount + 1
                    AddItem(d.items, "bag" .. bag .. ":" .. s, link)
                end
            end
        end
    end

    -- Talent / specialization APIs
    local sp = { apis = {} }
    for _, name in ipairs({ "GetNumTalentTabs", "GetTalentTabInfo", "GetNumTalents", "GetTalentInfo",
                            "GetSpecialization", "GetSpecializationInfo", "GetNumSpecializations",
                            "GetActiveTalentGroup", "GetShapeshiftFormID" }) do
        sp.apis[name] = type(_G[name])
    end
    sp.apis.C_SpecializationInfo = type(C_SpecializationInfo)
    sp.apis.C_ClassTalents = type(C_ClassTalents)
    sp.apis.C_Traits = type(C_Traits)
    sp.class = select(2, UnitClass("player"))
    sp.level = UnitLevel("player")
    if type(GetNumTalentTabs) == "function" then
        local ok, n = pcall(GetNumTalentTabs)
        sp.numTabs = ok and n or "error"
        sp.tabs = {}
        for tab = 1, ((ok and type(n) == "number") and n or 0) do
            local entry = { tabInfo = {} }
            if type(GetTalentTabInfo) == "function" then
                local r = { pcall(GetTalentTabInfo, tab) }
                for i = 2, math.min(#r, 9) do entry.tabInfo[i - 1] = tostring(r[i]) end
            end
            local okN, cnt = false, nil
            if type(GetNumTalents) == "function" then okN, cnt = pcall(GetNumTalents, tab) end
            entry.numTalents = okN and cnt or "error"
            entry.ranks = {}
            for i = 1, ((okN and type(cnt) == "number") and cnt or 0) do
                local t = { pcall(GetTalentInfo, tab, i) }
                if t[1] then
                    entry.ranks[#entry.ranks + 1] = string.format("%s r=%s/%s (t%s c%s)",
                        tostring(t[2]), tostring(t[6]), tostring(t[7]), tostring(t[4]), tostring(t[5]))
                end
            end
            sp.tabs[tab] = entry
        end
    end
    if type(GetSpecialization) == "function" then
        local ok, s = pcall(GetSpecialization)
        sp.specialization = ok and tostring(s) or "error"
        if ok and s and type(GetSpecializationInfo) == "function" then
            local r = { pcall(GetSpecializationInfo, s) }
            sp.specializationInfo = {}
            for i = 2, math.min(#r, 8) do sp.specializationInfo[i - 1] = tostring(r[i]) end
        end
    end
    if GSI_StatWeights and GSI_StatWeights.TraitGroupPoints then
        local points, names = GSI_StatWeights.TraitGroupPoints()
        if points then
            sp.traitGroups = {}
            for i, p in ipairs(points) do
                sp.traitGroups[i] = string.format("%s = %s", tostring(names and names[i]), tostring(p))
            end
        else
            sp.traitGroups = "none"
        end
    end
    if C_SpecializationInfo then
        local fnNames = {}
        for k, v in pairs(C_SpecializationInfo) do
            if type(v) == "function" then fnNames[#fnNames + 1] = k end
        end
        table.sort(fnNames)
        sp.cSpecFunctions = table.concat(fnNames, ", ")
        if C_SpecializationInfo.GetSpecialization then
            local ok, s = pcall(C_SpecializationInfo.GetSpecialization)
            sp.cSpecCurrent = ok and tostring(s) or "error"
        end
    end
    if type(GetNumSpecializations) == "function" then
        local ok, n = pcall(GetNumSpecializations)
        sp.numSpecializations = ok and n or "error"
        local getInfo = (C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfo) or _G.GetSpecializationInfo
        if ok and type(n) == "number" and type(getInfo) == "function" then
            sp.specList = {}
            for i = 1, n do
                local r = { pcall(getInfo, i) }
                local row = {}
                for j = 2, math.min(#r, 8) do row[j - 1] = tostring(r[j]) end
                sp.specList[i] = table.concat(row, " | ")
            end
        end
    end
    if type(GetShapeshiftFormID) == "function" then
        local ok, f = pcall(GetShapeshiftFormID)
        sp.shapeshiftFormID = ok and tostring(f) or "error"
    end
    if GSI_StatWeights then
        sp.gsiActiveSpec = GSI_StatWeights:GetActiveSpecIndex()
        if GSI_StatWeights.DetectCurrentSpec then
            local s, fromTalents = GSI_StatWeights:DetectCurrentSpec()
            sp.gsiDetectedSpec = s
            sp.gsiDetectedFromTalents = fromTalents and true or false
        end
        sp.gsiAuto = GSI_StatWeights.IsSpecAuto and GSI_StatWeights:IsSpecAuto() and true or false
    end
    d.spec = sp

    -- Equipment Manager sets
    d.sets = {}
    if GSI_UI.GetEquipmentSetList then
        for _, s in ipairs(GSI_UI:GetEquipmentSetList()) do
            d.sets[#d.sets + 1] = { id = s.id, name = s.name, icon = s.icon, equipped = s.equipped }
        end
    end

    GearSetImproverDB._dump = d
    print(string.format(L["|cffffcc00[GearSetImprover]|r Diagnostics saved (%d items, locale %s). Type |cffffcc00/reload|r to write them to disk."], #d.items, d.locale))
end

function GSI_UI:Initialize()
    -- The saved window style, before anything is shown (UI_Style.lua)
    if self.ApplyStyle then pcall(self.ApplyStyle, self) end
    -- The saved text size, for the texts made before it was loaded (UI_Shared.lua)
    if self.ApplyTextScale then pcall(self.ApplyTextScale, self) end

    SLASH_GEARSETIMPROVER1 = "/gsi"
    SLASH_GEARSETIMPROVER2 = "/gearsetimprover"
    SlashCmdList["GEARSETIMPROVER"] = function(msg)
        GSI_UI:HandleSlashCommand(msg)
    end

    SLASH_GSI_EQUIP1 = "/gsiequip"
    SLASH_GSI_EQUIP2 = "/gsibib"
    SlashCmdList["GSI_EQUIP"] = function(msg)
        local tokens = {}
        for word in (msg or ""):gmatch("%S+") do
            table.insert(tokens, word:lower())
        end
        local targetSpec, targetMode = ParseSpecAndModeTokens(tokens)
        GSI_UI:EquipBestInBag(targetSpec, targetMode)
    end

    SLASH_GSI_MACROS1 = "/gsimacro"
    SLASH_GSI_MACROS2 = "/gsimacros"
    SlashCmdList["GSI_MACROS"] = function()
        GSI_UI:OpenMacrosPage("MACROS")
    end
end
