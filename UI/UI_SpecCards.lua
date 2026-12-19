-- ============================================================
-- GearSetImprover -- UI_SpecCards.lua (WoW Forever)
-- The spec cards on the Sets page of the Macros & Sets tab: per spec, the
-- lines item tooltips show for it, its Equipment Sets with the weights each
-- one turns on, and its talent group; for a druid, a card under them with the
-- set Cat, Bear and Moonkin Form put on. The switches about specs and sets
-- are on the Settings tab (UI_Tab_Settings.lua).
-- ============================================================

GSI_UI = GSI_UI or {}
local L = GSI_L

local BackdropTemplateMixin = _G.BackdropTemplateMixin
local BACKDROP_TEMPLATE = BackdropTemplateMixin and 'BackdropTemplate' or nil

local function SkinFrame(f, s, t) if GSI_UI.SkinFrame then return GSI_UI:SkinFrame(f, s, t) end end
local function SkinButton(b, r, p) if GSI_UI.SkinButton then return GSI_UI:SkinButton(b, r, p) end end

-- Helper: Returns list of available profiles/orientations for a class
function GSI_UI:GetClassProfiles(playerClass)
    local classData = GSI_ClassicData and GSI_ClassicData.Classes and GSI_ClassicData.Classes[playerClass]
    local numSpecs = (playerClass == "DRUID") and 4 or 3
    local list = {}

    for i = 1, numSpecs do
        local specInfo = classData and classData.specs and classData.specs[i]
        local sName = (specInfo and specInfo.name) and L[specInfo.name] or string.format(L["Spec %d"], i)
        local role = specInfo and specInfo.role

        -- Check if spec has tank modes (Survival vs Threat)
        local hasTankModes = false
        if playerClass == "WARRIOR" and i == 3 then hasTankModes = true end
        if playerClass == "DRUID" and i == 2 then hasTankModes = true end
        if playerClass == "PALADIN" and i == 2 then hasTankModes = true end

        if hasTankModes then
            table.insert(list, {
                key = i .. ":Survival",
                specIndex = i,
                mode = "Survival",
                modeLabel = L["Survival"],
                label = string.format(L["%s (Survival)"], sName)
            })
            table.insert(list, {
                key = i .. ":Threat",
                specIndex = i,
                mode = "Threat",
                modeLabel = L["Threat"],
                label = string.format(L["%s (Threat / DMG)"], sName)
            })
        elseif role == "healer" then
            table.insert(list, {
                key = i .. ":ST",
                specIndex = i,
                mode = "ST",
                modeLabel = L["Single"],
                label = string.format(L["%s (Single Target / Direct)"], sName)
            })
            table.insert(list, {
                key = i .. ":AOE",
                specIndex = i,
                mode = "AOE",
                modeLabel = L["AoE / Raid"],
                label = string.format(L["%s (AoE / Raid)"], sName)
            })
            -- Played for damage (Discipline: Smite)
            if GSI_Config and GSI_Config.SpecHasMode and GSI_Config:SpecHasMode(playerClass, i, "DPS") then
                table.insert(list, {
                    key = i .. ":DPS",
                    specIndex = i,
                    mode = "DPS",
                    modeLabel = L["DPS"],
                    label = string.format(L["%s (DPS)"], sName)
                })
            end
        else
            -- Standard DPS specs
            table.insert(list, {
                key = i .. ":ST",
                specIndex = i,
                mode = "ST",
                modeLabel = L["ST"],
                label = string.format(L["%s (Single Target)"], sName)
            })
            table.insert(list, {
                key = i .. ":AOE",
                specIndex = i,
                mode = "AOE",
                modeLabel = L["AoE"],
                label = string.format(L["%s (AoE / Trash)"], sName)
            })
        end
    end

    return list
end

-- The space under a card
local CARD_GAP = 8

-- ---------------------------------------------------------------
-- The cards, one under the other from the top of scrollChild, which is
-- kept as tall as they are.
-- host: the frame the cards are on. While it is visible they follow the
-- game's events; when it hides, the set list of "+ Add set" closes.
-- Returns { Refresh() }.
-- ---------------------------------------------------------------
function GSI_UI:DrawSpecCards(scrollChild, host)
    local playerClass = (GSI_ClassicData and GSI_ClassicData.GetPlayerClass and GSI_ClassicData:GetPlayerClass())
        or select(2, UnitClass("player")) or "WARRIOR"
    local profiles = self:GetClassProfiles(playerClass)
    local profileCheckboxes = {}
    local UpdateCards

    -- Set picker popup (one shared list, re-filled on open)
    local picker = GSI_UI.specSetPicker
    if not picker then
        picker = CreateFrame("Frame", "GSI_SpecSetPicker", UIParent, BACKDROP_TEMPLATE)
        picker:SetFrameStrata("FULLSCREEN_DIALOG")
        picker:SetFrameLevel(520)
        picker:SetClampedToScreen(true)
        picker:EnableMouse(true)
        picker:Hide()
        SkinFrame(picker, GSI_UI.THEME and GSI_UI.THEME.bgCardBottom, true)
        picker.items = {}
        local catcher = CreateFrame("Button", nil, UIParent)
        catcher:SetFrameStrata("FULLSCREEN_DIALOG")
        catcher:SetFrameLevel(515)
        catcher:SetAllPoints(UIParent)
        catcher:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        catcher:SetScript("OnClick", function() picker:Hide() end)
        catcher:Hide()
        picker.catcher = catcher
        picker:SetScript("OnShow", function()
            catcher:Show()
            if picker._activeAnchor and picker._activeAnchor.pickArrow and picker._activeAnchor.pickArrow.SetExpanded then
                picker._activeAnchor.pickArrow:SetExpanded(true)
            end
        end)
        picker:SetScript("OnHide", function()
            catcher:Hide()
            if picker._activeAnchor and picker._activeAnchor.pickArrow and picker._activeAnchor.pickArrow.SetExpanded then
                picker._activeAnchor.pickArrow:SetExpanded(false)
            end
        end)
        GSI_UI.specSetPicker = picker
    end
    host:HookScript("OnHide", function() picker:Hide() end)

    local cards = {}
    local RefreshSetRows

    -- Sets, modes or the list changed: cards, their heights, open tooltips
    local function SpecSetsChanged()
        if UpdateCards then
            UpdateCards()
            if C_Timer and C_Timer.After then C_Timer.After(0, UpdateCards) end
        elseif RefreshSetRows then
            RefreshSetRows()
        end
        if GSI_TooltipHook and GSI_TooltipHook.RefreshShownTooltips then
            pcall(GSI_TooltipHook.RefreshShownTooltips, GSI_TooltipHook)
        end
    end

    -- The list under a button: entries { label =, icon =, value = }. An entry with an icon shows
    -- it; a click on one with a value (false counts) calls onPick(value).
    local function ShowPicker(anchor, entries, onPick)
        for i, e in ipairs(entries) do
            local b = picker.items[i]
            if not b then
                b = CreateFrame("Button", nil, picker, BACKDROP_TEMPLATE)
                b:SetSize(212, 24)
                b:SetPoint("TOP", 0, -4 - ((i - 1) * 26))
                b:SetFrameLevel(530)
                b:SetText(" ")
                SkinButton(b, nil, false)
                b.icon = b:CreateTexture(nil, "ARTWORK")
                b.icon:SetSize(16, 16)
                b.icon:SetPoint("LEFT", b, "LEFT", 6, 0)
                b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                picker.items[i] = b
            end
            b:SetText(e.label)
            b.icon:SetTexture(e.icon or 134400)
            b.icon:SetShown(e.icon ~= nil)
            b:SetScript("OnClick", function()
                picker:Hide()
                if e.value ~= nil then onPick(e.value) end
            end)
            b:Show()
        end
        for i = #entries + 1, #picker.items do picker.items[i]:Hide() end
        picker._activeAnchor = anchor
        picker:SetSize(220, (#entries * 26) + 8)
        picker:ClearAllPoints()
        picker:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
        picker:Show()
        if picker.Raise then picker:Raise() end
    end

    -- "+ Add set": the character's sets that are not on the card yet
    local function OpenAddPicker(anchor, specIndex)
        local sets = GSI_UI.GetEquipmentSetList and GSI_UI:GetEquipmentSetList() or {}
        local have = {}
        if GSI_UI.GetSpecSets then
            for _, n in ipairs((GSI_UI:GetSpecSets(specIndex))) do have[n] = true end
        end
        local entries = {}
        for _, s in ipairs(sets) do
            if not have[s.name] then
                entries[#entries + 1] = { value = s.name, label = s.name, icon = s.icon or 134400 }
            end
        end
        if #entries == 0 then
            entries[1] = { label = L["|cff888888No other Equipment Sets|r"] }
        end
        ShowPicker(anchor, entries, function(name)
            if GSI_UI.ToggleSpecSet then
                GSI_UI:ToggleSpecSet(specIndex, name)
                SpecSetsChanged()
            end
        end)
    end

    -- A form's set: Auto (the form's spec's set), none, or one of the character's sets. AUTO
    -- stands for Auto in the list, so no set's name can be taken for it.
    local AUTO = {}
    local function OpenFormPicker(anchor, form)
        local entries = {
            { value = AUTO, label = string.format(L["Auto: the %s set"], form.specName) },
            { value = false, label = L["None: the gear stays"] },
        }
        for _, s in ipairs(GSI_UI.GetEquipmentSetList and GSI_UI:GetEquipmentSetList() or {}) do
            entries[#entries + 1] = { value = s.name, label = s.name, icon = s.icon or 134400 }
        end
        ShowPicker(anchor, entries, function(value)
            if value == AUTO then value = nil end
            GSI_UI:SetFormSetChoice(form.key, value)
            if RefreshSetRows then RefreshSetRows() end
        end)
    end

    local function ModeButtonText(mode)
        if not mode then return L["|cff888888Weights: keep|r"] end
        return string.format(L["Weights: %s"], (GSI_UI.GetModeLabel and GSI_UI:GetModeLabel(mode)) or mode)
    end

    local function CreateSetRow(card)
        local r = CreateFrame("Frame", nil, card)
        r:SetHeight(22)

        r.icon = r:CreateTexture(nil, "ARTWORK")
        r.icon:SetSize(16, 16)
        r.icon:SetPoint("LEFT", r, "LEFT", 0, 0)
        r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

        r.remove = CreateFrame("Button", nil, r, BACKDROP_TEMPLATE)
        r.remove:SetSize(64, 20)
        r.remove:SetPoint("RIGHT", r, "RIGHT", 0, 0)
        r.remove:SetText(L["Remove"])
        SkinButton(r.remove, nil, false)

        r.wear = CreateFrame("Button", nil, r, BACKDROP_TEMPLATE)
        r.wear:SetSize(100, 20)
        r.wear:SetPoint("RIGHT", r.remove, "LEFT", -4, 0)
        r.wear:SetText(L["Wear set"])
        SkinButton(r.wear, nil, false)

        r.mode = CreateFrame("Button", nil, r, BACKDROP_TEMPLATE)
        r.mode:SetSize(170, 20)
        r.mode:SetPoint("RIGHT", r.wear, "LEFT", -8, 0)
        r.mode:SetText(" ")
        SkinButton(r.mode, nil, false)
        r.mode:SetScript("OnLeave", function() GameTooltip:Hide() end)

        r.name = GSI_UI:CreateText(r, "BODY", "")
        r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
        r.name:SetPoint("RIGHT", r.mode, "LEFT", -8, 0)
        r.name:SetJustifyH("LEFT")
        if r.name.SetWordWrap then r.name:SetWordWrap(false) end
        return r
    end

    local numSpecRows = (playerClass == "DRUID") and 4 or 3
    local classData = GSI_ClassicData and GSI_ClassicData.Classes and GSI_ClassicData.Classes[playerClass]
    for i = 1, numSpecRows do
        local specData = classData and classData.specs and classData.specs[i]
        local specIdx = i
        local card = CreateFrame("Frame", nil, scrollChild, BACKDROP_TEMPLATE)
        if i == 1 then
            card:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 0, 0)
        else
            card:SetPoint("TOPLEFT", cards[i - 1], "BOTTOMLEFT", 0, -CARD_GAP)
        end
        card:SetPoint("RIGHT", scrollChild, "RIGHT", 0, 0)
        card:SetHeight(120)
        SkinFrame(card, "well")
        card.specIndex = i
        card.rows = {}

        card.icon = card:CreateTexture(nil, "ARTWORK")
        card.icon:SetSize(20, 20)
        card.icon:SetPoint("TOPLEFT", card, "TOPLEFT", 10, -8)
        card.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        card.icon:SetTexture((specData and specData.icon) or 134400)

        card.title = self:CreateText(card, "CARD_TITLE", (specData and specData.name) and L[specData.name] or string.format(L["Spec %d"], i))
        card.title:SetPoint("LEFT", card.icon, "RIGHT", 8, 0)

        card.playing = self:CreateText(card, "SMALL", "")
        card.playing:SetPoint("LEFT", card.title, "RIGHT", 8, 0)

        -- Talent group (dual spec) for /gsi go: Auto -> 1 -> 2 -> Auto
        card.group = CreateFrame("Button", nil, card, BACKDROP_TEMPLATE)
        card.group:SetSize(150, 22)
        card.group:SetPoint("TOPRIGHT", card, "TOPRIGHT", -10, -7)
        card.group:SetText(" ")
        SkinButton(card.group, nil, false)
        card.group:SetScript("OnClick", function()
            if not GSI_UI.GetSpecTalentGroup then return end
            local cur = GSI_UI:GetSpecTalentGroup(specIdx)
            local nextGroup = (cur == nil and 1) or (cur == 1 and 2) or nil
            GSI_UI:SetSpecTalentGroup(specIdx, nextGroup)
            if RefreshSetRows then RefreshSetRows() end
        end)
        card.group:SetScript("OnEnter", function(selfBtn)
            local SW = GSI_StatWeights
            GameTooltip:SetOwner(selfBtn, "ANCHOR_RIGHT")
            GameTooltip:AddLine(L["Talent group for this spec"], 1, 0.82, 0)
            local n = (SW and SW.GetNumTalentGroups and SW:GetNumTalentGroups()) or 1
            if n < 2 then
                GameTooltip:AddLine(L["Dual specialization is not learned: /gsi go only puts on the gear."], 1, 1, 1, true)
            else
                local active = SW:GetActiveTalentGroup()
                for g = 1, n do
                    local points, names = SW:GetTalentGroupPoints(g)
                    local lead = SW:GetTalentGroupLeadTree(g)
                    local right = points and table.concat(points, " / ") or "?"
                    local left = string.format(L["Group %d"], g) .. ((lead and names and names[lead]) and (": " .. L[names[lead]]) or "")
                    if g == active then left = string.format(L["%s (active)"], left) end
                    GameTooltip:AddDoubleLine(left, right, 1, 1, 1, 0.8, 0.8, 0.8)
                end
                GameTooltip:AddLine(L["Click: Auto, Group 1, Group 2. Auto takes the only group whose most-used tree is this spec's; choose the group when both use the same tree (a Cat and a Bear build)."], 0.7, 0.9, 1, true)
            end
            GameTooltip:AddLine(L["Used by /gsi go <spec>. The 'GSI Dual Spec' macro (/gsi toggle) just switches to the other group and puts on the gear of the spec it plays."], 0.85, 0.85, 0.85, true)
            GameTooltip:Show()
        end)
        card.group:SetScript("OnLeave", function() GameTooltip:Hide() end)

        -- Choose the spec's tooltip modes, one tick per mode.
        card.tipLabel = self:CreateText(card, "SMALL", L["Show in item tooltips:"])
        card.tipLabel:SetPoint("TOPLEFT", card, "TOPLEFT", 38, -40)
        local prevTick = card.tipLabel
        for _, pInfo in ipairs(profiles) do
            if pInfo.specIndex == i then
                local cb = CreateFrame("CheckButton", nil, card, "UICheckButtonTemplate")
                cb:SetSize(22, 22)
                if self.SkinCheckbox then self:SkinCheckbox(cb) end
                cb:SetPoint("LEFT", prevTick, "RIGHT", (prevTick == card.tipLabel) and 6 or 8, 0)
                cb.text = self:CreateText(cb, "BODY", pInfo.modeLabel or pInfo.mode)
                cb.text:SetPoint("LEFT", cb, "RIGHT", 2, 0)
                cb.profileKey = pInfo.key
                cb:SetScript("OnClick", function(selfBtn)
                    if not GearSetImproverDB then GearSetImproverDB = {} end
                    if not GearSetImproverDB.tooltipProfiles then GearSetImproverDB.tooltipProfiles = {} end
                    if not GearSetImproverDB.tooltipProfiles[playerClass] then GearSetImproverDB.tooltipProfiles[playerClass] = {} end
                    GearSetImproverDB.tooltipProfiles[playerClass][selfBtn.profileKey] = selfBtn:GetChecked() and true or false
                    if GSI_TooltipCache and GSI_TooltipCache.Invalidate then
                        GSI_TooltipCache:Invalidate()
                    end
                end)
                cb:SetScript("OnEnter", function(selfBtn)
                    GameTooltip:SetOwner(selfBtn, "ANCHOR_RIGHT")
                    GameTooltip:AddLine(pInfo.label or "", 1, 0.82, 0)
                    GameTooltip:AddLine(L["Show this mode in item tooltips. With set comparisons enabled, the tooltip uses a matching saved set when available."], 1, 1, 1, true)
                    GameTooltip:Show()
                end)
                cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
                profileCheckboxes[#profileCheckboxes + 1] = cb
                prevTick = cb.text
            end
        end

        card.empty = self:CreateText(card, "SMALL", "")
        card.empty:SetJustifyH("LEFT")
        if card.empty.SetWordWrap then card.empty:SetWordWrap(true) end

        card.add = CreateFrame("Button", nil, card, BACKDROP_TEMPLATE)
        card.add:SetSize(110, 20)
        card.add:SetText(L["+ Add set"])
        SkinButton(card.add, nil, false)
        card.add:SetScript("OnClick", function(selfBtn)
            if picker:IsShown() then picker:Hide() return end
            GameTooltip:Hide()
            OpenAddPicker(selfBtn, specIdx)
        end)
        card.add:SetScript("OnEnter", function(selfBtn)
            GameTooltip:SetOwner(selfBtn, "ANCHOR_RIGHT")
            GameTooltip:AddLine(L["Add an Equipment Set to this spec"], 1, 0.82, 0)
            GameTooltip:AddLine(L["With several sets, switching to the spec asks which one to put on. A set's weights button says which weights it turns on."], 1, 1, 1, true)
            GameTooltip:Show()
        end)
        card.add:SetScript("OnLeave", function() GameTooltip:Hide() end)

        card.auto = CreateFrame("Button", nil, card, BACKDROP_TEMPLATE)
        card.auto:SetSize(120, 20)
        card.auto:SetPoint("LEFT", card.add, "RIGHT", 6, 0)
        card.auto:SetText(L["Back to Auto"])
        SkinButton(card.auto, nil, false)
        card.auto:SetScript("OnClick", function()
            if GSI_UI.SetSpecSets then GSI_UI:SetSpecSets(specIdx, nil) end
            SpecSetsChanged()
        end)
        card.auto:SetScript("OnEnter", function(selfBtn)
            GameTooltip:SetOwner(selfBtn, "ANCHOR_RIGHT")
            GameTooltip:AddLine(L["Back to Auto"], 1, 0.82, 0)
            GameTooltip:AddLine(L["The card lists the sets GSI saves for the spec again (\"Cat ST\", \"Resto AoE\", ...), also those it saves later."], 1, 1, 1, true)
            GameTooltip:Show()
        end)
        card.auto:SetScript("OnLeave", function() GameTooltip:Hide() end)

        card.note = self:CreateText(card, "SMALL", "")
        card.note:SetJustifyH("LEFT")

        cards[i] = card
    end

    local SET_ROW_TOP = -66
    local SET_ROW_STEP = 26

    -- Druids: the set each form puts on (SpecSets.lua), on a card under the specs' cards. The
    -- switch that turns it on is on the Settings tab; the card says whether it is on.
    local formCard
    if playerClass == "DRUID" and self.GetDruidForms then
        formCard = CreateFrame("Frame", nil, scrollChild, BACKDROP_TEMPLATE)
        formCard:SetPoint("TOPLEFT", cards[#cards], "BOTTOMLEFT", 0, -CARD_GAP)
        formCard:SetPoint("RIGHT", scrollChild, "RIGHT", 0, 0)
        SkinFrame(formCard, "well")

        formCard.icon = formCard:CreateTexture(nil, "ARTWORK")
        formCard.icon:SetSize(20, 20)
        formCard.icon:SetPoint("TOPLEFT", formCard, "TOPLEFT", 10, -8)
        formCard.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        formCard.icon:SetTexture(132115) -- Cat Form

        formCard.title = self:CreateText(formCard, "CARD_TITLE", L["Druid forms"])
        formCard.title:SetPoint("LEFT", formCard.icon, "RIGHT", 8, 0)

        formCard.status = self:CreateText(formCard, "SMALL", "")
        formCard.status:SetPoint("TOPLEFT", formCard, "TOPLEFT", 38, -40)
        formCard.status:SetPoint("RIGHT", formCard, "RIGHT", -10, 0)
        formCard.status:SetJustifyH("LEFT")
        if formCard.status.SetWordWrap then formCard.status:SetWordWrap(false) end

        formCard.rows = {}
        local y = SET_ROW_TOP
        for idx, form in ipairs(self:GetDruidForms()) do
            local specData = classData and classData.specs and classData.specs[form.spec]
            form.specName = (specData and specData.name) and L[specData.name] or string.format(L["Spec %d"], form.spec)

            local r = CreateFrame("Frame", nil, formCard)
            r:SetHeight(22)
            r:SetPoint("TOPLEFT", formCard, "TOPLEFT", 38, y)
            r:SetPoint("RIGHT", formCard, "RIGHT", -10, 0)
            r.form = form

            r.icon = r:CreateTexture(nil, "ARTWORK")
            r.icon:SetSize(16, 16)
            r.icon:SetPoint("LEFT", r, "LEFT", 0, 0)
            r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            r.icon:SetTexture(form.icon)

            r.set = CreateFrame("Button", nil, r, BACKDROP_TEMPLATE)
            r.set:SetSize(240, 20)
            r.set:SetPoint("RIGHT", r, "RIGHT", 0, 0)
            r.set:SetText(" ")
            SkinButton(r.set, nil, false)
            r.set:SetScript("OnClick", function(selfBtn)
                if picker:IsShown() then picker:Hide() return end
                GameTooltip:Hide()
                OpenFormPicker(selfBtn, form)
            end)
            r.set:SetScript("OnEnter", function(selfBtn)
                GameTooltip:SetOwner(selfBtn, "ANCHOR_RIGHT")
                GameTooltip:AddLine(string.format(L["The set %s puts on"], form.label), 1, 0.82, 0)
                GameTooltip:AddLine(string.format(L["Auto: the %s set for the weights it is scored with now, else its first set. None: this form leaves your gear as it is. Or pick any of your sets."], form.specName), 1, 1, 1, true)
                GameTooltip:Show()
            end)
            r.set:SetScript("OnLeave", function() GameTooltip:Hide() end)

            r.name = self:CreateText(r, "BODY", form.label)
            r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
            r.name:SetPoint("RIGHT", r.set, "LEFT", -8, 0)
            r.name:SetJustifyH("LEFT")
            if r.name.SetWordWrap then r.name:SetWordWrap(false) end

            formCard.rows[idx] = r
            y = y - SET_ROW_STEP
        end
        formCard:SetHeight(-y + 6)
    end

    local function RefreshFormCard()
        if not formCard then return end
        formCard.status:SetText(GSI_UI:IsFormSetAutoEquip()
            and L["On: shifting into a form puts on its set, after combat if you are fighting."]
            or ("|cff888888" .. L["Off: turn it on in Settings > General, under Spec and gear."] .. "|r"))
        local now = GSI_UI:GetDruidForm()
        for _, r in ipairs(formCard.rows) do
            local form = r.form
            r.name:SetText(form.key == now and (form.label .. "  |cff40ff9e" .. L["In this form now"] .. "|r") or form.label)
            local name, how = GSI_UI:GetFormSet(form.key)
            local exists = name and C_EquipmentSet and C_EquipmentSet.GetEquipmentSetID
                and C_EquipmentSet.GetEquipmentSetID(name)
            if how == "none" then
                r.set:SetText("|cff888888" .. L["None: the gear stays"] .. "|r")
            elseif not name then
                r.set:SetText("|cff888888" .. L["Auto: no set yet"] .. "|r")
            elseif not exists then
                r.set:SetText(string.format(L["|cffff4444%s (missing)|r"], name))
            elseif how == "auto" then
                r.set:SetText(string.format(L["Auto: %s"], name))
            else
                r.set:SetText(name)
            end
        end
    end

    local function LayoutCard(card, activeSpec)
        local i = card.specIndex
        local names, isManual = {}, false
        if GSI_UI.GetSpecSets then
            local modeNow = GSI_UI.GetCurrentModeFor and GSI_UI:GetCurrentModeFor(i)
            names, isManual = GSI_UI:GetSpecSets(i, modeNow)
        end

        local cardSpecName = (classData and classData.specs and classData.specs[i] and classData.specs[i].name)
        cardSpecName = cardSpecName and L[cardSpecName] or string.format(L["Spec %d"], i)
        card.title:SetText(i == activeSpec and ("|cff40ff9e" .. cardSpecName .. "|r") or cardSpecName)
        card.playing:SetText(i == activeSpec and ("|cff40ff9e" .. L["Playing now"] .. "|r") or "")

        local y = SET_ROW_TOP
        for idx, n in ipairs(names) do
            local r = card.rows[idx]
            if not r then
                r = CreateSetRow(card)
                card.rows[idx] = r
            end
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", card, "TOPLEFT", 38, y)
            r:SetPoint("RIGHT", card, "RIGHT", -10, 0)

            local setID = C_EquipmentSet and C_EquipmentSet.GetEquipmentSetID and C_EquipmentSet.GetEquipmentSetID(n)
            local okI, icon, isEquipped = false, nil, false
            if setID then
                local ok, _, ic, _, eq = pcall(C_EquipmentSet.GetEquipmentSetInfo, setID)
                okI, icon, isEquipped = ok, ic, eq
            end
            r.icon:SetTexture((okI and icon) or 134400)
            if not setID then
                r.name:SetText(string.format(L["|cffff4444%s (missing)|r"], n))
            elseif okI and isEquipped then
                r.name:SetText(n .. "  |cff40ff9e" .. L["Worn now"] .. "|r")
            else
                r.name:SetText(n)
            end

            local setName = n
            local mode = GSI_UI.GetSetMode and GSI_UI:GetSetMode(i, setName)
            r.mode:SetText(ModeButtonText(mode))
            r.mode:SetScript("OnClick", function()
                if GSI_UI.CycleSetMode then GSI_UI:CycleSetMode(i, setName) end
                if RefreshSetRows then RefreshSetRows() end
            end)
            r.mode:SetScript("OnEnter", function(selfBtn)
                local modes = GSI_UI.GetSpecModes and GSI_UI:GetSpecModes(i) or { "ST", "AOE" }
                GameTooltip:SetOwner(selfBtn, "ANCHOR_RIGHT")
                GameTooltip:AddLine(L["Weights this set turns on"], 1, 0.82, 0)
                GameTooltip:AddLine(L["When the set goes on while you play this spec (here, the \"which set?\" prompt, /gsi go, the dual spec macro or the character pane's Equipment Manager), GSI switches to these weights as the mode dropdown in the header does. Tooltip lines for this set are scored with them."], 1, 1, 1, true)
                if modes[3] then -- Discipline: ST, AoE, DPS
                    GameTooltip:AddLine(string.format(L["Click: %s, %s, %s, keep (the set leaves the weights as they are)."],
                        GSI_UI:GetModeLabel(modes[1]) or "?", GSI_UI:GetModeLabel(modes[2]) or "?",
                        GSI_UI:GetModeLabel(modes[3]) or "?"), 0.7, 0.9, 1, true)
                else
                    GameTooltip:AddLine(string.format(L["Click: %s, %s, keep (the set leaves the weights as they are)."],
                        GSI_UI:GetModeLabel(modes[1]) or "?", GSI_UI:GetModeLabel(modes[2]) or "?"), 0.7, 0.9, 1, true)
                end
                GameTooltip:Show()
            end)
            r.wear:SetEnabled(setID ~= nil)
            r.wear:SetScript("OnClick", function()
                if GSI_UI.EquipNamedSet then GSI_UI:EquipNamedSet(setName, i, true) end
            end)
            r.remove:SetScript("OnClick", function()
                if GSI_UI.ToggleSpecSet then GSI_UI:ToggleSpecSet(i, setName) end
                SpecSetsChanged()
            end)
            r:Show()
            y = y - SET_ROW_STEP
        end
        for idx = #names + 1, #card.rows do card.rows[idx]:Hide() end

        if #names == 0 then
            card.empty:SetText(isManual
                and L["No set: switching to this spec puts on the best gear in your bags (/gsi go)."]
                or L["No set yet: GSI saves one when it equips gear for the spec (/gsi equip), or add one of yours."])
            card.empty:ClearAllPoints()
            card.empty:SetPoint("TOPLEFT", card, "TOPLEFT", 38, y - 3)
            card.empty:SetPoint("RIGHT", card, "RIGHT", -10, 0)
            card.empty:Show()
            y = y - 22
        else
            card.empty:Hide()
        end

        card.add:ClearAllPoints()
        card.add:SetPoint("TOPLEFT", card, "TOPLEFT", 38, y - 4)
        card.auto:SetShown(isManual and true or false)
        card.note:ClearAllPoints()
        card.note:SetPoint("LEFT", isManual and card.auto or card.add, "RIGHT", 8, 0)
        card.note:SetText(isManual and L["|cff888888Your own list|r"] or L["|cff888888Auto: the sets GSI saved for the spec|r"])
        card:SetHeight(-(y - 4) + 20 + 10)
    end

    RefreshSetRows = function()
        local SW = GSI_StatWeights
        local activeSpec = SW and SW.GetActiveSpecIndex and SW:GetActiveSpecIndex()
        for _, card in ipairs(cards) do
            LayoutCard(card, activeSpec)

            local i = card.specIndex
            local numGroups = (SW and SW.GetNumTalentGroups and SW:GetNumTalentGroups()) or 1
            if numGroups < 2 or not GSI_UI.ResolveSpecTalentGroup then
                card.group:SetText(L["|cff888888Talents: -|r"])
            else
                local bound = GSI_UI:GetSpecTalentGroup(i)
                if bound then
                    card.group:SetText(string.format(L["Talents: Group %d"], bound))
                else
                    local g = GSI_UI:ResolveSpecTalentGroup(i)
                    card.group:SetText(string.format(L["Talents: Auto |cff888888(%s)|r"], g and tostring(g) or "?"))
                end
            end
        end
        RefreshFormCard()
    end
    GSI_UI.RefreshSpecSetRows = function()
        if UpdateCards then UpdateCards() else RefreshSetRows() end
    end

    if CreateFrame then
        local setsWatcher = CreateFrame("Frame")
        pcall(setsWatcher.RegisterEvent, setsWatcher, "EQUIPMENT_SETS_CHANGED")
        pcall(setsWatcher.RegisterEvent, setsWatcher, "PLAYER_EQUIPMENT_CHANGED")
        pcall(setsWatcher.RegisterEvent, setsWatcher, "ACTIVE_TALENT_GROUP_CHANGED")
        pcall(setsWatcher.RegisterEvent, setsWatcher, "PLAYER_TALENT_UPDATE")
        pcall(setsWatcher.RegisterEvent, setsWatcher, "EQUIPMENT_SWAP_FINISHED")
        -- The form card marks the form the druid is in
        if formCard then pcall(setsWatcher.RegisterEvent, setsWatcher, "UPDATE_SHAPESHIFT_FORM") end
        local queued = false
        setsWatcher:SetScript("OnEvent", function()
            if not host:IsVisible() or queued then return end
            queued = true
            local function Run()
                queued = false
                if host:IsVisible() and UpdateCards then UpdateCards() end
            end
            if C_Timer and C_Timer.After then C_Timer.After(0.2, Run) else Run() end
        end)
    end

    UpdateCards = function()
        for _, cb in ipairs(profileCheckboxes) do
            local checked = false
            if GearSetImproverDB and GearSetImproverDB.tooltipProfiles and GearSetImproverDB.tooltipProfiles[playerClass] then
                checked = (GearSetImproverDB.tooltipProfiles[playerClass][cb.profileKey] == true)
            end
            cb:SetChecked(checked)
        end
        pcall(RefreshSetRows)

        -- Each card has the height its rows gave it: the scroll child holds them all
        local height = 0
        for _, card in ipairs(cards) do height = height + card:GetHeight() + CARD_GAP end
        if formCard then height = height + formCard:GetHeight() + CARD_GAP end
        scrollChild:SetHeight(math.max(height, 10))
    end

    -- formCard: for the checks (tools/check/ui.lua)
    local section = { formCard = formCard }
    function section:Refresh()
        UpdateCards()
    end
    return section
end
