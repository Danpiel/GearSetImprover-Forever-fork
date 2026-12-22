-- ============================================================================
-- GearSetImprover (GSI) -- SideTab.lua (WoW Forever)
-- Attaches a native Tab to CharacterFrame (ModeTabs) to toggle the
-- main GearSetImprover window.
-- Automatically adapts to vertical side-tab layouts (WoW Forever default,
-- ElvUI, EllesmereUI "Use Side Tabs", CCS default) and horizontal bottom-tab
-- layouts (EllesmereUI Bottom Mode Tabs, CCS skinned tabs).
-- ============================================================================

local L = GSI_L

GSI_SideTab = GSI_SideTab or {}

local GSI_ICON_TEXTURE = "Interface\\AddOns\\GearSetImprover\\Textures\\icon.png"
local GSI_FALLBACK_ICON = "Interface\\Icons\\INV_Misc_Bag_CoreFelclothBag"
local GSI_TAB_NAME = "CharacterFrameModeTabGSI"
local CCS_MASK_TEX = "Interface\\AddOns\\ChonkyCharacterSheet\\Media\\Textures\\Frame\\buttonmask1.blp"
local CCS_HIGHLIGHT_TEX = "Interface\\AddOns\\ChonkyCharacterSheet\\Media\\Textures\\Frame\\buttonhighlight1.png"

-- Returns the ModeTabs container of CharacterFrame in WoW Forever
local function GetModeTabsContainer()
    if CharacterFrame and CharacterFrame.ModeTabs then
        return CharacterFrame.ModeTabs
    end
    return _G["CharacterFrameModeTabs"]
end

-- Detects whether ModeTabs are laid out horizontally (bottom bar, e.g. EllesmereUI
-- default or CCS skinned tabs) or vertically (right side, e.g. Blizzard default,
-- ElvUI, EllesmereUI "Use Side Tabs", CCS unskinned).
local function DetectHorizontalLayout(modeTabs, prevTab, lastTab)
    -- 1. Direct anchor relationship between lastTab and prevTab
    if prevTab and lastTab and lastTab.GetPoint then
        local lp, lrel, lrp, lx, ly = lastTab:GetPoint(1)
        if lrel == prevTab then
            if (lp == "LEFT" and lrp == "RIGHT")
                or (lp == "TOPLEFT" and lrp == "TOPRIGHT")
                or (lp == "BOTTOMLEFT" and lrp == "BOTTOMRIGHT") then
                return true
            elseif (lp == "TOPLEFT" and lrp == "BOTTOMLEFT")
                or (lp == "TOP" and lrp == "BOTTOM")
                or (lp == "TOPRIGHT" and lrp == "BOTTOMRIGHT") then
                return false
            end
        end

        -- 2. Shared anchor parent (e.g. EllesmereUI BuildBottomModeTabs anchors every tab
        -- to host with increasing X; BuildModeTabSkin anchors every tab to origin with decreasing Y)
        if prevTab.GetPoint then
            local pp, prel, prp, px, py = prevTab:GetPoint(1)
            if lrel and lrel == prel and lp == pp and lrp == prp then
                local dx = math.abs((lx or 0) - (px or 0))
                local dy = math.abs((ly or 0) - (py or 0))
                if dx > dy and dx > 5 then
                    return true
                elseif dy > dx and dy > 5 then
                    return false
                end
            end
        end
    end

    -- 3. Live screen coordinates (works once laid out regardless of anchor structure)
    if prevTab and lastTab and prevTab.GetLeft and lastTab.GetLeft and prevTab.GetTop and lastTab.GetTop then
        local pl, pt = prevTab:GetLeft(), prevTab:GetTop()
        local ll, lt = lastTab:GetLeft(), lastTab:GetTop()
        if pl and pt and ll and lt then
            local dx = math.abs(ll - pl)
            local dy = math.abs(lt - pt)
            if dx > dy and dx > 5 then
                return true
            elseif dy >= dx and dy > 5 then
                return false
            end
        end
    end

    -- 4. Fallback when only 1 tab is visible: check ModeTabs container anchor
    if modeTabs and modeTabs.GetPoint then
        local mp, _, mrp = modeTabs:GetPoint(1)
        if mp == "TOPLEFT" and mrp == "BOTTOMLEFT" then
            return true
        end
    end

    return false
end

local function IsHorizontalChainAnchor(p, rp)
    return (p == "LEFT" or p == "TOPLEFT" or p == "BOTTOMLEFT")
        and (rp == "RIGHT" or rp == "TOPRIGHT" or rp == "BOTTOMRIGHT")
end

local function IsVerticalChainAnchor(p, rp)
    return (p == "TOPLEFT" or p == "TOP" or p == "TOPRIGHT")
        and (rp == "BOTTOMLEFT" or rp == "BOTTOM" or rp == "BOTTOMRIGHT")
end

-- Finds the last visible ModeTab (including compatible addon tabs like TalentsForeverBookCharacterTab),
-- detects horizontal vs. vertical orientation, and resolves spacing.
local function GetLastModeTabAndSpacing()
    local modeTabs = GetModeTabsContainer()
    local lastTab = nil
    local prevTab = nil

    -- 1. Scan standard ModeTabs from CharacterFrame.ModeTabs.Tabs
    if modeTabs and type(modeTabs.Tabs) == "table" then
        for _, t in ipairs(modeTabs.Tabs) do
            if t and t ~= GSI_SideTab.tabButton and t.IsShown and t:IsShown() then
                prevTab = lastTab
                lastTab = t
            end
        end
    end

    -- 2. Fallback via global names CharacterFrameModeTab1..12
    if not lastTab then
        for i = 1, 12 do
            local t = _G["CharacterFrameModeTab" .. i]
            if t and t ~= GSI_SideTab.tabButton and t.IsShown and t:IsShown() then
                prevTab = lastTab
                lastTab = t
            end
        end
    end

    -- Determine layout orientation from the standard ModeTabs before following addon tabs
    local isHorizontal = DetectHorizontalLayout(modeTabs, prevTab, lastTab)

    -- Save standard pair for spacing calculation in case an addon tab is chained next
    local stdPrevTab, stdLastTab = prevTab, lastTab

    -- 3. Follow any addon tabs (e.g. TalentsForeverBookCharacterTab) anchored in the same direction
    if lastTab then
        local candidates = {}
        local seen = {}
        local function addCandidate(f)
            if f and f ~= GSI_SideTab.tabButton and not seen[f] then
                seen[f] = true
                table.insert(candidates, f)
            end
        end

        addCandidate(_G["TalentsForeverBookCharacterTab"])
        if modeTabs and modeTabs.GetChildren then
            local children = { modeTabs:GetChildren() }
            for _, child in ipairs(children) do
                addCandidate(child)
            end
        end

        local visitedChain = { [lastTab] = true }
        local advanced = true
        local safety = 0
        while advanced and safety < 20 do
            advanced = false
            safety = safety + 1
            for _, cand in ipairs(candidates) do
                if not visitedChain[cand] and cand.IsShown and cand:IsShown() and cand.GetPoint then
                    local cp, relTo, crp = cand:GetPoint(1)
                    if relTo == lastTab then
                        local matchesDir = (isHorizontal and IsHorizontalChainAnchor(cp, crp))
                            or (not isHorizontal and IsVerticalChainAnchor(cp, crp))
                        if matchesDir then
                            prevTab = lastTab
                            lastTab = cand
                            visitedChain[cand] = true
                            advanced = true
                            break
                        end
                    end
                end
            end
        end
    end

    -- 4. Determine anchor points & spacing matching the detected orientation
    local point, relPoint, offsetX, offsetY
    local refPrev, refLast = prevTab or stdPrevTab, lastTab or stdLastTab

    if isHorizontal then
        point, relPoint = "TOPLEFT", "TOPRIGHT"
        offsetX, offsetY = 1, 0

        if refLast and refPrev and refLast.GetPoint then
            local lp, lrel, lrp, lx, ly = refLast:GetPoint(1)
            if lrel == refPrev and IsHorizontalChainAnchor(lp, lrp) then
                point, relPoint = lp, lrp
                offsetX, offsetY = lx or 1, ly or 0
            elseif refPrev.GetPoint then
                local pp, prel, prp, px = refPrev:GetPoint(1)
                if lrel and lrel == prel and lp == pp and lrp == prp then
                    local prevW = refPrev.GetWidth and refPrev:GetWidth() or 0
                    if prevW > 0 and type(lx) == "number" and type(px) == "number" then
                        local gapX = (lx - px) - prevW
                        if gapX >= 0 and gapX <= 20 then
                            offsetX, offsetY = gapX, 0
                        end
                    end
                elseif refPrev.GetRight and refLast.GetLeft then
                    local pr, ll = refPrev:GetRight(), refLast:GetLeft()
                    if pr and ll then
                        local gapX = ll - pr
                        if gapX >= 0 and gapX <= 20 then
                            offsetX, offsetY = gapX, 0
                        end
                    end
                end
            end
        end
    else
        point, relPoint = "TOPLEFT", "BOTTOMLEFT"
        offsetX, offsetY = 0, -2

        if refLast and refPrev and refLast.GetPoint then
            local lp, lrel, lrp, lx, ly = refLast:GetPoint(1)
            if lrel == refPrev and lp == "TOPLEFT" and lrp == "BOTTOMLEFT" and type(ly) == "number" and ly <= 0 then
                point, relPoint = lp, lrp
                offsetX, offsetY = lx or 0, ly
            elseif refPrev.GetPoint then
                local pp, prel, prp, _, py = refPrev:GetPoint(1)
                if lrel and lrel == prel and lp == pp and lrp == prp then
                    local prevH = refPrev.GetHeight and refPrev:GetHeight() or 0
                    if prevH > 0 and type(ly) == "number" and type(py) == "number" then
                        local gapY = (ly - py) + prevH
                        if gapY >= -20 and gapY <= 10 then
                            offsetX, offsetY = 0, gapY
                        end
                    end
                elseif refPrev.GetBottom and refLast.GetTop then
                    local pb, lt = refPrev:GetBottom(), refLast:GetTop()
                    if pb and lt then
                        local gapY = lt - pb
                        if gapY >= -20 and gapY <= 10 then
                            offsetX, offsetY = 0, gapY
                        end
                    end
                end
            end
        end
    end

    return lastTab, point, relPoint, offsetX, offsetY, isHorizontal
end

-- Checks if ChonkyCharacterSheet (CCS) tab skinning is active
local function IsCCSSkinActive(sourceTab)
    if sourceTab and sourceTab.CCS_BG and sourceTab.CCS_BG.IsShown and sourceTab.CCS_BG:IsShown() then
        return true
    end
    if CCS and type(CCS.GetCharButtonTextureByName) == "function" then
        local hasSkinOpt = false
        if type(option) == "function" then
            hasSkinOpt = option("skinchartabs")
        elseif CCS.option and type(CCS.option) == "function" then
            hasSkinOpt = CCS.option("skinchartabs")
        end
        if hasSkinOpt then return true end
    end
    return false
end

-- Checks if ModeTabs are styled as compact horizontal flat bottom tabs
-- (e.g. EllesmereUI's BuildBottomModeTabs, height ~30px).
local function IsFlatBottomTabStyle(sourceTab, isHorizontal)
    if not isHorizontal or IsCCSSkinActive(sourceTab) then
        return false
    end
    if sourceTab and sourceTab.GetHeight then
        local sh = sourceTab:GetHeight()
        if sh and sh >= 16 and sh <= 38 then
            return true
        end
    end
    return false
end

-- Copies font face/size/flags from an existing bottom tab label when available
local function FindTabLabelFont(sourceTab)
    if sourceTab and sourceTab.GetRegions then
        local regions = { sourceTab:GetRegions() }
        for _, r in ipairs(regions) do
            if r and r.GetObjectType and r:GetObjectType() == "FontString"
                and r.IsShown and r:IsShown() and r.GetFont then
                local text = r.GetText and r:GetText()
                if text and text ~= "" then
                    local fontPath, fontSize, fontFlags = r:GetFont()
                    if fontPath and fontSize and fontSize > 0 then
                        return fontPath, fontSize, fontFlags or ""
                    end
                end
            end
        end
    end
    if EllesmereUI and type(EllesmereUI.GetFontPath) == "function" then
        local ok, fp = pcall(EllesmereUI.GetFontPath)
        if ok and fp then
            return fp, 11, ""
        end
    end
    if GameFontNormalSmall and GameFontNormalSmall.GetFont then
        local fontPath, fontSize, fontFlags = GameFontNormalSmall:GetFont()
        if fontPath then
            return fontPath, fontSize or 11, fontFlags or ""
        end
    end
    return "Fonts\\FRIZQT__.TTF", 11, ""
end

local function HideEllesmereBottomElements(tab)
    if tab.EUI_BG then tab.EUI_BG:Hide() end
    if tab.EUI_ActiveHL then tab.EUI_ActiveHL:Hide() end
    if tab.EUI_Underline then tab.EUI_Underline:Hide() end
    if tab.EUI_Icon then tab.EUI_Icon:Hide() end
    if tab.EUI_Label then tab.EUI_Label:Hide() end
end

-- Updates active / hover / normal visual state
function GSI_SideTab:SyncState()
    local tab = self.tabButton
    if not tab then return end

    local mainFrame = GSI_UI and GSI_UI.mainFrame
    local isOpen = mainFrame and mainFrame.IsShown and mainFrame:IsShown() or false

    -- 1. EllesmereUI / Flat Horizontal Bottom Tab Status
    if tab.isEllesmereBottomTab and tab.EUI_BG and tab.EUI_BG:IsShown() then
        -- Keep native LargeSideTabButtonTemplate textures hidden
        if tab.Background then tab.Background:Hide() end
        if tab.Icon then tab.Icon:Hide() end
        if tab.Mask then tab.Mask:Hide() end
        if tab.SelectedTexture then tab.SelectedTexture:Hide() end
        if tab.TabGlow then tab.TabGlow:Hide() end
        if tab.HighlightTexture then tab.HighlightTexture:Hide() end

        local lit = isOpen or tab.isHovered
        if tab.EUI_Underline then
            tab.EUI_Underline:SetShown(isOpen)
        end
        if tab.EUI_ActiveHL then
            tab.EUI_ActiveHL:SetShown(lit)
        end
        if tab.EUI_Label then
            tab.EUI_Label:SetTextColor(1, 1, 1, lit and 1 or 0.5)
        end
        if tab.EUI_Icon then
            tab.EUI_Icon:SetAlpha(lit and 1 or 0.85)
        end
        return
    end

    -- 2. ChonkyCharacterSheet (CCS) Theme-Styling Status
    if tab.isCCSSkinned and tab.CCS_BG and tab.CCS_BG:IsShown() then
        if tab.SetChecked then
            tab:SetChecked(isOpen)
        end
        if isOpen then
            tab.CCS_BG:SetVertexColor(1, 1, 1, 1)
            if tab.CCS_Highlight then
                tab.CCS_Highlight:Show()
            end
        else
            if tab.CCS_Highlight then
                tab.CCS_Highlight:Hide()
            end
            if tab.isHovered then
                local c = (CCS and CCS.StyleColor and CCS.StyleColor.normal) or { 0.49, 0.196, 0.659, 1 }
                tab.CCS_BG:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
            else
                local c = (CCS and CCS.StyleColor and CCS.StyleColor.border) or { 0.3, 0.1, 0.4, 1 }
                tab.CCS_BG:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
            end
        end
        return
    end

    -- 3. WoW Forever Native LargeSideTabButtonTemplate
    if tab.isLargeSideTab then
        if tab.SetChecked then
            tab:SetChecked(isOpen)
        end
        if tab.SelectedTexture and tab.SelectedTexture.SetShown then
            tab.SelectedTexture:SetShown(isOpen)
        end
        -- SetChecked() in LargeSideTabButtonMixin may overwrite the icon atlas,
        -- so restore our addon icon right afterwards.
        if tab.Icon then
            local okTex, res = pcall(tab.Icon.SetTexture, tab.Icon, GSI_ICON_TEXTURE)
            if not okTex or res == false then
                tab.Icon:SetTexture(GSI_FALLBACK_ICON)
            end
            if tab.Icon.SetTexCoord then
                tab.Icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            end
            tab.Icon:Show()
        end
        return
    end

    -- 4. Fallback CheckButton
    if tab.SetChecked then
        tab:SetChecked(isOpen)
    end
end

-- Applies appropriate styling (CCS Skin vs. EllesmereUI Bottom Tab vs. Native Side Tab vs. Fallback)
function GSI_SideTab:ApplyStyle()
    local tab = self.tabButton
    if not tab then return end

    local sourceTab, _, _, _, _, isHorizontal = GetLastModeTabAndSpacing()
    self.isHorizontal = isHorizontal

    if IsCCSSkinActive(sourceTab) then
        -- ================================================================
        -- MODE A: ChonkyCharacterSheet (CCS) Skinning
        -- ================================================================
        tab.isCCSSkinned = true
        tab.isEllesmereBottomTab = false
        HideEllesmereBottomElements(tab)
        tab:SetSize(48, 48)

        -- Hide native textures
        if tab.Background then tab.Background:Hide() end
        if tab.Icon then tab.Icon:Hide() end
        if tab.SelectedTexture then tab.SelectedTexture:Hide() end
        if tab.TabGlow then tab.TabGlow:Hide() end
        if tab.HighlightTexture then tab.HighlightTexture:Hide() end
        if tab.GetHighlightTexture and tab:GetHighlightTexture() then
            tab:GetHighlightTexture():SetAlpha(0)
        end
        if tab.GetCheckedTexture and tab:GetCheckedTexture() then
            tab:GetCheckedTexture():SetAlpha(0)
        end

        -- 1. CCS Background Texture (Frame / Bevel)
        if not tab.CCS_BG then
            tab.CCS_BG = tab:CreateTexture(nil, "BACKGROUND", nil, -8)
        end

        local bgTex, mapLeft, mapRight, mapTop, mapBottom
        if sourceTab and sourceTab.CCS_BG and sourceTab.CCS_BG.GetTexture then
            bgTex = sourceTab.CCS_BG:GetTexture()
            if sourceTab.CCS_BG.GetTexCoord then
                local ulx, uly, _, _, urx, _, _, lry = sourceTab.CCS_BG:GetTexCoord()
                if urx and lry then
                    mapLeft, mapRight, mapTop, mapBottom = ulx, urx, uly, lry
                end
            end
        end

        if not bgTex and CCS and CCS.GetCharButtonTextureByName then
            local optName = (type(option) == "function" and option("tabtex")) or "Steel Beam"
            local bgInfo = CCS:GetCharButtonTextureByName(optName) or (CCS.charbutton and CCS.charbutton[6])
            if bgInfo then
                bgTex = bgInfo.texture
                if bgInfo.map then
                    mapLeft, mapRight, mapTop, mapBottom = bgInfo.map[3], bgInfo.map[4], bgInfo.map[5], bgInfo.map[6]
                end
            end
        end

        if not bgTex then
            bgTex = "Interface\\AddOns\\ChonkyCharacterSheet\\Media\\Textures\\Frame\\charbuttons1.png"
            mapLeft, mapRight, mapTop, mapBottom = 0.347043701799486, 0.652956298200514, 0.494208494208494, 0.942084942084942
        end

        tab.CCS_BG:SetTexture(bgTex)
        if mapLeft and mapRight and mapTop and mapBottom then
            tab.CCS_BG:SetTexCoord(mapLeft, mapRight, mapTop, mapBottom)
        end
        tab.CCS_BG:ClearAllPoints()
        tab.CCS_BG:SetAllPoints(tab)
        tab.CCS_BG:Show()

        -- 2. CCS Icon & Mask (42x42 centered with rounded mask)
        if not tab.CCS_Icon then
            tab.CCS_Icon = tab:CreateTexture(nil, "ARTWORK")
        end
        tab.CCS_Icon:ClearAllPoints()
        tab.CCS_Icon:SetPoint("CENTER", tab, "CENTER")
        tab.CCS_Icon:SetSize(42, 42)
        tab.CCS_Icon:SetTexture(GSI_ICON_TEXTURE)
        tab.CCS_Icon:SetTexCoord(0.14, 0.86, 0.14, 0.86)

        if tab.CreateMaskTexture and not tab.CCS_mask then
            tab.CCS_mask = tab:CreateMaskTexture()
            tab.CCS_mask:SetTexture(CCS_MASK_TEX)
            tab.CCS_mask:SetAllPoints(tab)
            tab.CCS_Icon:AddMaskTexture(tab.CCS_mask)
        end
        tab.CCS_Icon:Show()
        if tab.CCS_mask then
            tab.CCS_mask:Show()
        end

        -- 3. CCS Highlight Overlay (38x38 centered with yellow glow)
        if not tab.CCS_Highlight then
            tab.CCS_Highlight = tab:CreateTexture(nil, "OVERLAY", nil, 7)
            tab.CCS_Highlight:SetTexture(CCS_HIGHLIGHT_TEX)
            tab.CCS_Highlight:SetPoint("CENTER", tab, "CENTER")
            tab.CCS_Highlight:SetSize(38, 38)
            tab.CCS_Highlight:SetVertexColor(1, 1, 0, 1)
        end

    elseif IsFlatBottomTabStyle(sourceTab, isHorizontal) then
        -- ================================================================
        -- MODE B: Horizontal Flat Bottom Tab (EllesmereUI Bottom Mode Tabs)
        -- ================================================================
        tab.isCCSSkinned = false
        tab.isEllesmereBottomTab = true

        -- Hide CCS and native LargeSideTabButtonTemplate textures
        if tab.CCS_BG then tab.CCS_BG:Hide() end
        if tab.CCS_Icon then tab.CCS_Icon:Hide() end
        if tab.CCS_mask then tab.CCS_mask:Hide() end
        if tab.CCS_Highlight then tab.CCS_Highlight:Hide() end
        if tab.Background then tab.Background:Hide() end
        if tab.Icon then tab.Icon:Hide() end
        if tab.Mask then tab.Mask:Hide() end
        if tab.SelectedTexture then tab.SelectedTexture:Hide() end
        if tab.TabGlow then tab.TabGlow:Hide() end
        if tab.HighlightTexture then tab.HighlightTexture:Hide() end
        if tab.GetHighlightTexture and tab:GetHighlightTexture() then
            tab:GetHighlightTexture():SetAlpha(0)
        end
        if tab.GetCheckedTexture and tab:GetCheckedTexture() then
            tab:GetCheckedTexture():SetAlpha(0)
        end

        -- 1. Dark flat background matching EllesmereUI TAB_BG
        if not tab.EUI_BG then
            tab.EUI_BG = tab:CreateTexture(nil, "BACKGROUND", nil, -8)
            tab.EUI_BG:SetColorTexture(0.068, 0.056, 0.052, 1)
            tab.EUI_BG:SetAllPoints(tab)
        end
        tab.EUI_BG:Show()

        -- 2. Subtle additive hover/active wash
        if not tab.EUI_ActiveHL then
            tab.EUI_ActiveHL = tab:CreateTexture(nil, "ARTWORK", nil, -6)
            tab.EUI_ActiveHL:SetColorTexture(1, 1, 1, 0.04)
            tab.EUI_ActiveHL:SetBlendMode("ADD")
            tab.EUI_ActiveHL:SetAllPoints(tab)
        end

        -- 3. 1px active underline along the bottom edge
        if not tab.EUI_Underline then
            tab.EUI_Underline = tab:CreateTexture(nil, "OVERLAY", nil, 6)
            tab.EUI_Underline:SetColorTexture(1, 1, 1, 1)
            tab.EUI_Underline:SetHeight(1)
            tab.EUI_Underline:SetPoint("BOTTOMLEFT", tab, "BOTTOMLEFT", 0, 0)
            tab.EUI_Underline:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", 0, 0)
        end

        -- 4. Compact GSI icon + "GSI" label matching sibling tab typography
        local padX, iconSize, iconGap = 10, 16, 5
        if not tab.EUI_Icon then
            tab.EUI_Icon = tab:CreateTexture(nil, "ARTWORK")
        end
        tab.EUI_Icon:ClearAllPoints()
        tab.EUI_Icon:SetSize(iconSize, iconSize)
        tab.EUI_Icon:SetPoint("LEFT", tab, "LEFT", padX, 0)
        local okTex, res = pcall(tab.EUI_Icon.SetTexture, tab.EUI_Icon, GSI_ICON_TEXTURE)
        if not okTex or res == false then
            tab.EUI_Icon:SetTexture(GSI_FALLBACK_ICON)
        end
        if tab.EUI_Icon.SetTexCoord then
            tab.EUI_Icon:SetTexCoord(0.04, 0.96, 0.04, 0.96)
        end
        tab.EUI_Icon:Show()

        if not tab.EUI_Label then
            tab.EUI_Label = tab:CreateFontString(nil, "OVERLAY")
        end
        local fontPath, fontSize, fontFlags = FindTabLabelFont(sourceTab)
        pcall(tab.EUI_Label.SetFont, tab.EUI_Label, fontPath, fontSize, fontFlags)
        tab.EUI_Label:ClearAllPoints()
        tab.EUI_Label:SetPoint("LEFT", tab.EUI_Icon, "RIGHT", iconGap, 0)
        tab.EUI_Label:SetText("GSI")
        tab.EUI_Label:Show()

        local tabH = (sourceTab and sourceTab.GetHeight and sourceTab:GetHeight()) or 30
        if tabH < 20 or tabH > 38 then tabH = 30 end
        local textW = (tab.EUI_Label.GetStringWidth and tab.EUI_Label:GetStringWidth()) or 22
        local tabW = math.max(56, math.ceil(padX + iconSize + iconGap + textW + padX))
        tab:SetSize(tabW, tabH)

    elseif tab.isLargeSideTab then
        -- ================================================================
        -- MODE C1: WoW Forever Native "LargeSideTabButtonTemplate"
        -- ================================================================
        tab.isCCSSkinned = false
        tab.isEllesmereBottomTab = false

        -- Hide CCS and EllesmereUI bottom-tab elements if previously active
        if tab.CCS_BG then tab.CCS_BG:Hide() end
        if tab.CCS_Icon then tab.CCS_Icon:Hide() end
        if tab.CCS_mask then tab.CCS_mask:Hide() end
        if tab.CCS_Highlight then tab.CCS_Highlight:Hide() end
        HideEllesmereBottomElements(tab)

        if tab.nativeWidth and tab.nativeHeight and tab.nativeWidth > 10 and tab.nativeHeight > 10 then
            tab:SetSize(tab.nativeWidth, tab.nativeHeight)
        end

        if tab.Background then
            tab.Background:Show()
        end
        if tab.Mask then
            tab.Mask:Show()
        end

        -- Fill the octagonal interior (50x50) with our addon icon (icon.png)
        if tab.Icon then
            local okTex, res = pcall(tab.Icon.SetTexture, tab.Icon, GSI_ICON_TEXTURE)
            if not okTex or res == false then
                tab.Icon:SetTexture(GSI_FALLBACK_ICON)
            end
            if tab.SetFillToInterior then
                tab:SetFillToInterior(true, 50)
            else
                tab.fillToInterior = true
                tab.Icon:SetSize(50, 50)
            end
            if tab.Icon.SetTexCoord then
                tab.Icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            end
            tab.Icon:Show()
        end

    else
        -- ================================================================
        -- MODE C2: Fallback when LargeSideTabButtonTemplate is unavailable
        -- ================================================================
        tab.isCCSSkinned = false
        tab.isEllesmereBottomTab = false

        if tab.CCS_BG then tab.CCS_BG:Hide() end
        if tab.CCS_Icon then tab.CCS_Icon:Hide() end
        if tab.CCS_mask then tab.CCS_mask:Hide() end
        if tab.CCS_Highlight then tab.CCS_Highlight:Hide() end
        HideEllesmereBottomElements(tab)

        local width, height = 43, 55
        if sourceTab and sourceTab.GetSize then
            local sw, sh = sourceTab:GetSize()
            if sw and sw > 10 and sh and sh > 10 then
                width, height = sw, sh
            end
        end
        tab:SetSize(width, height)

        if not tab.Background then
            tab.Background = tab:CreateTexture(nil, "BACKGROUND")
        end
        tab.Background:ClearAllPoints()
        tab.Background:SetAllPoints(tab)
        tab.Background:Show()

        if not tab.Icon then
            tab.Icon = tab:CreateTexture(nil, "ARTWORK")
        end
        tab.Icon:ClearAllPoints()
        tab.Icon:SetSize(width - 8, width - 8)
        tab.Icon:SetPoint("CENTER", tab, "CENTER")
        tab.Icon:SetTexture(GSI_ICON_TEXTURE)
        tab.Icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        tab.Icon:Show()
    end

    self:SyncState()
end

-- Coalesces multiple re-anchor / re-style triggers within the same frame into one pass
function GSI_SideTab:ScheduleRefresh(withStyle)
    if withStyle then
        self._pendingStyleRefresh = true
    end
    if not (C_Timer and C_Timer.After) then
        self:HookExternalTabs()
        if self._pendingStyleRefresh then
            self._pendingStyleRefresh = false
            self:ApplyStyle()
        end
        self:UpdateTabAnchor()
        return
    end
    if self._refreshScheduled then return end
    self._refreshScheduled = true
    C_Timer.After(0, function()
        self._refreshScheduled = false
        local doStyle = self._pendingStyleRefresh
        self._pendingStyleRefresh = false
        self:HookExternalTabs()
        if doStyle then
            self:ApplyStyle()
        end
        self:UpdateTabAnchor()
    end)
end

-- Hooks dynamically created third-party tabs (e.g. TalentsForeverBookCharacterTab)
-- so our tab immediately re-chains when they move, show, or hide
function GSI_SideTab:HookExternalTabs()
    local tfbTab = _G["TalentsForeverBookCharacterTab"]
    if tfbTab and not self.hookedTFBTab then
        self.hookedTFBTab = true
        if hooksecurefunc and tfbTab.SetPoint then
            hooksecurefunc(tfbTab, "SetPoint", function()
                if not self.isUpdatingAnchor then
                    self:ScheduleRefresh(false)
                end
            end)
        end
        if tfbTab.HookScript then
            tfbTab:HookScript("OnShow", function()
                if not self.isUpdatingAnchor then
                    self:ScheduleRefresh(false)
                end
            end)
            tfbTab:HookScript("OnHide", function()
                if not self.isUpdatingAnchor then
                    self:ScheduleRefresh(false)
                end
            end)
        end
    end
end

local function SetTabPointIfNeeded(tab, targetParent, targetLevel, point, relTo, relPoint, offsetX, offsetY)
    if targetParent and tab:GetParent() ~= targetParent then
        tab:SetParent(targetParent)
    end
    if targetLevel and tab.GetFrameLevel and tab:GetFrameLevel() ~= targetLevel then
        tab:SetFrameLevel(targetLevel)
    end
    local needsPoint = true
    if tab.GetNumPoints and tab:GetNumPoints() == 1 and tab.GetPoint then
        local curP, curRel, curRP, curX, curY = tab:GetPoint(1)
        if curP == point and curRel == relTo and curRP == relPoint
            and math.abs((curX or 0) - (offsetX or 0)) < 0.5
            and math.abs((curY or 0) - (offsetY or 0)) < 0.5 then
            needsPoint = false
        end
    end
    if needsPoint then
        tab:ClearAllPoints()
        tab:SetPoint(point, relTo, relPoint, offsetX, offsetY)
    end
    if tab.IsShown and not tab:IsShown() then
        tab:Show()
    end
end

-- Anchors our tab cleanly after the last visible ModeTab (horizontally or vertically)
function GSI_SideTab:UpdateTabAnchor()
    local tab = self.tabButton
    if not tab or not CharacterFrame or self.isUpdatingAnchor then return end

    self.isUpdatingAnchor = true

    local lastTab, point, relPoint, offsetX, offsetY, isHorizontal = GetLastModeTabAndSpacing()
    local modeTabsContainer = GetModeTabsContainer()

    -- If layout orientation or flat-bottom-tab mode changed (e.g. EllesmereUI skinned
    -- CharacterFrame lazily on OnShow), immediately re-apply styling before anchoring.
    local wantFlatBottom = IsFlatBottomTabStyle(lastTab, isHorizontal)
    if self.isHorizontal ~= isHorizontal or (tab.isEllesmereBottomTab == true) ~= wantFlatBottom then
        self.isHorizontal = isHorizontal
        self:ApplyStyle()
    end

    -- Case A: WoW Forever ModeTabs present
    if lastTab then
        local targetParent = modeTabsContainer or lastTab:GetParent() or CharacterFrame
        local targetLevel = lastTab.GetFrameLevel and lastTab:GetFrameLevel() or nil
        -- Match sibling tab scale (e.g. EllesmereUI "Use Side Tabs" uses 0.9; bottom tabs / default use 1.0)
        if lastTab.GetScale and tab.GetScale and tab.SetScale then
            local targetScale = lastTab:GetScale()
            if targetScale and targetScale > 0 and math.abs(tab:GetScale() - targetScale) > 0.001 then
                tab:SetScale(targetScale)
            end
        end
        SetTabPointIfNeeded(tab, targetParent, targetLevel, point, lastTab, relPoint, offsetX, offsetY)
        self.isUpdatingAnchor = false
        return
    elseif modeTabsContainer then
        SetTabPointIfNeeded(tab, modeTabsContainer, nil, "TOPLEFT", modeTabsContainer, "TOPLEFT", 0, 0)
        self.isUpdatingAnchor = false
        return
    end

    -- Case B: Fallback directly on the right side of CharacterFrame
    local ccsRightAnchor = _G["CCS_StatsFrame"] or _G["ChonkyCharacterSheetFrame"] or CharacterFrame
    if ccsRightAnchor and ccsRightAnchor.IsShown and not ccsRightAnchor:IsShown() then
        ccsRightAnchor = CharacterFrame
    end
    local fallbackLevel = CharacterFrame.GetFrameLevel and (CharacterFrame:GetFrameLevel() + 10) or nil
    SetTabPointIfNeeded(tab, CharacterFrame, fallbackLevel, "TOPLEFT", ccsRightAnchor, "TOPRIGHT", 2, -40)
    self.isUpdatingAnchor = false
end

function GSI_SideTab:Initialize()
    if self.tabButton or not CharacterFrame then return end

    local parentFrame = GetModeTabsContainer() or CharacterFrame

    -- Try native WoW Forever "LargeSideTabButtonTemplate" first
    local ok, tab = pcall(CreateFrame, "Frame", GSI_TAB_NAME, parentFrame, "LargeSideTabButtonTemplate")
    if ok and tab then
        tab.isLargeSideTab = true
        if tab.GetSize then
            tab.nativeWidth, tab.nativeHeight = tab:GetSize()
        end
    else
        tab = CreateFrame("CheckButton", GSI_TAB_NAME, parentFrame)
        tab.isLargeSideTab = false
    end
    self.tabButton = tab

    -- Initial styling and anchoring
    self:HookExternalTabs()
    self:ApplyStyle()
    self:UpdateTabAnchor()

    -- Click handler: toggle main GSI window
    local function OnTabClick()
        if PlaySound then
            local soundID = (SOUNDKIT and SOUNDKIT.IG_CHARACTER_INFO_TAB) or 841
            pcall(PlaySound, soundID)
        end
        if GSI_UI and GSI_UI.Toggle then
            GSI_UI:Toggle()
        elseif GSI_UI and GSI_UI.mainFrame then
            if GSI_UI.mainFrame:IsShown() then
                GSI_UI.mainFrame:Hide()
            else
                GSI_UI.mainFrame:Show()
            end
        end
        self:SyncState()
    end

    local hasCustomMouseUp = false
    if tab.SetCustomOnMouseUpHandler then
        tab:SetCustomOnMouseUpHandler(function(_, button, upInside)
            if button == "LeftButton" and upInside then
                OnTabClick()
            end
        end)
        hasCustomMouseUp = true
    end
    if tab.RegisterForClicks then
        tab:RegisterForClicks("LeftButtonUp")
    end
    if tab.HasScript and tab:HasScript("OnClick") then
        tab:SetScript("OnClick", OnTabClick)
    elseif not hasCustomMouseUp then
        -- Fallback for basic frames that support OnMouseUp
        tab:EnableMouse(true)
        tab:SetScript("OnMouseUp", function(_, button)
            if button == "LeftButton" then
                OnTabClick()
            end
        end)
    end

    -- Tooltip with GearScore preview & hover highlight (English)
    local function OnTabEnter(selfBtn)
        tab.isHovered = true
        if tab.HighlightTexture and not tab.isCCSSkinned and not tab.isEllesmereBottomTab then
            tab.HighlightTexture:Show()
        end
        self:SyncState()

        if GameTooltip then
            GameTooltip:SetOwner(selfBtn, self.isHorizontal and "ANCHOR_TOP" or "ANCHOR_RIGHT")
            GameTooltip:ClearLines()
            GameTooltip:AddLine("|cffffcc00GearSetImprover Forever|r", 1, 1, 1)
            GameTooltip:AddLine(L["Gear optimization & Best Available Gear."], 0.9, 0.9, 0.9, true)

            if GSI_OptimizationEngine and GSI_OptimizationEngine.EvaluateSetup then
                local okScore, score, quality = pcall(function()
                    local setup = GSI_OptimizationEngine:GetCurrentSetup()
                    local s = GSI_OptimizationEngine:EvaluateSetup(setup)
                    return s, (GSI_ScoreColor:OfSetup(setup, s))
                end)
                if okScore and type(score) == "number" and score > 0 then
                    GameTooltip:AddLine(GSI_ScoreColor:Paint(string.format(L["Gear Score: |cffffffff%.1f|r"], score), quality),
                        0.2, 1, 0.2)
                end
            end

            GameTooltip:AddLine(L["|cff00ff00Left-Click:|r Toggle Addon window"], 0.6, 0.6, 0.6)
            GameTooltip:Show()
        end
    end

    local function OnTabLeave()
        tab.isHovered = false
        if tab.HighlightTexture then
            tab.HighlightTexture:Hide()
        end
        self:SyncState()

        if GameTooltip then
            GameTooltip:Hide()
        end
    end

    if tab:GetScript("OnEnter") and tab.HookScript then
        tab:HookScript("OnEnter", OnTabEnter)
    else
        tab:SetScript("OnEnter", OnTabEnter)
    end

    if tab:GetScript("OnLeave") and tab.HookScript then
        tab:HookScript("OnLeave", OnTabLeave)
    else
        tab:SetScript("OnLeave", OnTabLeave)
    end

    -- Hooks on main GSI window: sync active state
    if GSI_UI and GSI_UI.mainFrame then
        GSI_UI.mainFrame:HookScript("OnShow", function() self:SyncState() end)
        GSI_UI.mainFrame:HookScript("OnHide", function() self:SyncState() end)
    end

    -- Consolidated CharacterFrame & external addon hooks for re-anchoring and re-skinning
    if CharacterFrame then
        if hooksecurefunc and type(CharacterFrame.UpdateTabLayout) == "function" then
            hooksecurefunc(CharacterFrame, "UpdateTabLayout", function()
                self:ScheduleRefresh(false)
            end)
        end
        if CharacterFrame.HookScript then
            CharacterFrame:HookScript("OnShow", function()
                self:HookExternalTabs()
                self:ApplyStyle()
                self:UpdateTabAnchor()
                self:ScheduleRefresh(true)
            end)
            CharacterFrame:HookScript("OnSizeChanged", function()
                self:ScheduleRefresh(false)
            end)
        end
    end

    -- Hook ModeTabs container itself so skins that re-layout on host OnShow / OnSizeChanged
    -- (e.g. EllesmereUI BuildBottomModeTabs) trigger an immediate re-anchor and style sync.
    local modeTabs = GetModeTabsContainer()
    if modeTabs and modeTabs.HookScript then
        modeTabs:HookScript("OnShow", function()
            self:ScheduleRefresh(true)
        end)
        modeTabs:HookScript("OnSizeChanged", function()
            self:ScheduleRefresh(true)
        end)
    end

    -- Delayed check after PLAYER_LOGIN for TalentsForeverBook (creates its tab via C_Timer.After(1, MakeCharacterTab))
    if C_Timer and C_Timer.After then
        C_Timer.After(1.1, function()
            self:HookExternalTabs()
            self:ApplyStyle()
            self:UpdateTabAnchor()
            if not self.hookedTFBTab then
                C_Timer.After(1.1, function()
                    self:HookExternalTabs()
                    if self.hookedTFBTab then
                        self:ApplyStyle()
                        self:UpdateTabAnchor()
                    end
                end)
            end
        end)
    end

    -- ChonkyCharacterSheet (CCS) skinning hooks
    if CCS then
        if type(CCS.SkinCharacterButtons) == "function" then
            hooksecurefunc(CCS, "SkinCharacterButtons", function()
                self:ScheduleRefresh(true)
            end)
        end
        if type(CCS.CharacterButtonsRevert) == "function" then
            hooksecurefunc(CCS, "CharacterButtonsRevert", function()
                self:ScheduleRefresh(true)
            end)
        end
    end
end

-- Auto-start on PLAYER_LOGIN
local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_LOGIN" then
        GSI_SideTab:Initialize()
    end
end)
