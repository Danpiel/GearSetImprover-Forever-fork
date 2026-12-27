-- ============================================================
-- GearSetImprover - TooltipHook.lua (WoW Forever)
-- Appends GSI Scores, comparison deltas, talent hints, overrides,
-- and set progression lines to item tooltips.
-- ============================================================
-- The lines are worked out every time a tooltip is drawn, from the items
-- worn and the items of the saved sets as they are now; no finished line or
-- difference is kept from one tooltip to the next.

-- WoW Forever has only C_Spell.IsCurrentSpell; older clients the global
local IsCurrentSpell = (C_Spell and C_Spell.IsCurrentSpell) or IsCurrentSpell

GSI_TooltipHook = {
    _initialized = false,
    _hooksInstalled = false,
}

local L = GSI_L

local GetItemInfo = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo or function() return nil end
local GetItemInfoInstant = (C_Item and C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant or function() return nil end

local COLOR_BETTER  = "|cff44ff44"
local COLOR_WORSE   = "|cffff4444"
local COLOR_VALUE   = "|cffffffff"
local COLOR_SUB     = "|cffaaaaaa"
local COLOR_END     = "|r"

local GSI_IsProcessing = false
local SKIP_TOOLTIPS = {
    GSI_ScanTooltip = true,
    GSI_SetScanTooltip = true,
    GSI_OptScanTooltip = true,
}

local function GetResolvedPlayerClass()
    if GSI_ClassicData and GSI_ClassicData.GetPlayerClass then
        return GSI_ClassicData:GetPlayerClass()
    end
    return select(2, UnitClass("player")) or "WARRIOR"
end

-- Whether the build that plays specIndex has a talent, by its English or German name (GSI_TalentIntegration finds
-- the talents it knows in every client language)
local function HasTalentRank(specIndex, enPattern, dePattern)
    local TI = GSI_TalentIntegration
    if not (TI and TI.GetTalentRankByPattern) then return false end
    local counted, configID = GSI_StatWeights:GetSpecTalents(specIndex)
    if not counted then return false end
    for _, pattern in ipairs({ enPattern, dePattern }) do
        local r = TI:GetTalentRankByPattern(pattern, nil, nil, nil, nil, configID)
        if r and r > 0 then return true end
    end
    return false
end

-- The lines GSI wrote, font string -> its text: the duplicate guard finds
-- them without a tag in the text.
local ownLines = setmetatable({}, { __mode = "k" })
-- Font strings drawn bold, tooltip -> { [fontString] = true }
local boldLines = setmetatable({}, { __mode = "k" })
-- Each font string's font from before GSI first drew it bold. Bold is always
-- this plus one point, so it cannot grow when a restore was missed.
local baseFonts = setmetatable({}, { __mode = "k" })
local clearHooked = setmetatable({}, { __mode = "k" })
local deWarnTipShown = setmetatable({}, { __mode = "k" })

local function RestoreFont(fs)
    local base = baseFonts[fs]
    if not base then return end
    -- SetFontObject with the object the string already has can do nothing,
    -- so the size and outline are put back by value when they still differ
    if base.object then fs:SetFontObject(base.object) end
    local _, size, flags = fs:GetFont()
    if size ~= base.size or (flags or "") ~= (base.flags or "") then
        fs:SetFont(base.font, base.size, base.flags or "")
    end
end

local function RestoreFonts(tip)
    deWarnTipShown[tip] = nil
    local list = boldLines[tip]
    if not list then return end
    boldLines[tip] = nil
    for fs in pairs(list) do RestoreFont(fs) end
end

-- bold: the string's own font one point larger with an outline, put back
-- when the tooltip is cleared (OnTooltipCleared) or GSI writes to it again.
local function SetBold(tip, fs, bold)
    local list = boldLines[tip]
    if not bold then
        if list and list[fs] then
            list[fs] = nil
            RestoreFont(fs)
        end
        return
    end
    if not clearHooked[tip] then
        if not (tip.HasScript and tip:HasScript("OnTooltipCleared")) then return end
        tip:HookScript("OnTooltipCleared", RestoreFonts)
        clearHooked[tip] = true
    end
    local base = baseFonts[fs]
    if not base then
        local font, size, flags = fs:GetFont()
        if not font then return end
        base = { object = fs:GetFontObject(), font = font, size = size, flags = flags }
        baseFonts[fs] = base
    end
    if not list then
        list = {}
        boldLines[tip] = list
    end
    list[fs] = true
    -- EllesmereUI's outline when it is installed (none: only one point larger)
    local flags = (GSI_UI and GSI_UI.GetOutlineFlag and GSI_UI:GetOutlineFlag("OUTLINE")) or "OUTLINE"
    -- The shared library's font keeps a file for every alphabet: after a SetFont the game's line would stay
    -- with this one file, and a Russian name in a later tooltip would be boxes on a western client
    local shared = _G.LibDanpielUI_1
    if shared and shared.Font then
        shared:Font(fs, base.size + 1, flags, base.font)
    else
        fs:SetFont(base.font, base.size + 1, flags)
    end
end

-- Adds a line to the tooltip; with right, a two-column line (the score on
-- the right edge). bold: both columns drawn larger with an outline.
local function AddOwnLine(tip, text, r, g, b, wrap, bold, right)
    if right then
        tip:AddDoubleLine(text, right, r or 1, g or 1, b or 1, r or 1, g or 1, b or 1)
    elseif r then
        tip:AddLine(text, r, g, b, wrap)
    else
        tip:AddLine(text)
    end
    local name = tip.GetName and tip:GetName()
    local n = name and tip.NumLines and tip:NumLines()
    if not n then return end
    local fs = _G[name .. "TextLeft" .. n]
    if not fs then return end
    ownLines[fs] = fs:GetText()
    SetBold(tip, fs, bold)
    local fsRight = _G[name .. "TextRight" .. n]
    if fsRight then SetBold(tip, fsRight, right and bold) end
end

-- An empty line between the spec played and the others. Not one of the
-- duplicate guard's lines: tooltips have blank lines of their own.
local function AddBlankLine(tip)
    tip:AddLine(" ")
    local name = tip.GetName and tip:GetName()
    local n = name and tip.NumLines and tip:NumLines()
    local fs = n and _G[name .. "TextLeft" .. n]
    if fs then
        ownLines[fs] = nil
        SetBold(tip, fs, false)
    end
end

local MODE_SHORT = { ST = "ST", AOE = "AoE", DPS = "DPS", SURVIVAL = "Survival", THREAT = "Threat", DMG = "Threat" }
local function ModeShort(mode)
    local m = tostring(mode or "")
    return MODE_SHORT[m:upper()] or m
end

-- What an item's Use and proc effects amount to on average (GSI_ItemScore:GetEffectValue), as text: "wowsims,
-- 12.3 damage per second, stats up 9% of the time"; nil when there is nothing to say
local EFFECT_RATES = {
    { key = "damage", text = L["%.1f damage per second"] },
    { key = "heal", text = L["%.1f healing per second"] },
    { key = "absorb", text = L["%.1f absorbed per second"] },
    { key = "mana", text = L["%.1f mana per second"] },
    { key = "rage", text = L["%.1f rage per second"] },
    { key = "energy", text = L["%.1f energy per second"] },
    { key = "extraAttacks", text = L["%.1f extra attacks per minute"], perMinute = true },
}
local function EffectSummary(rates, simmed, uptime)
    local parts = {}
    if simmed then parts[#parts + 1] = L["wowsims sim"] end
    for _, r in ipairs(EFFECT_RATES) do
        local v = rates and rates[r.key]
        if v and r.perMinute then v = v * 60 end
        if v and v >= 0.05 then parts[#parts + 1] = string.format(r.text, v) end
    end
    if uptime and uptime >= 0.005 then
        parts[#parts + 1] = string.format(L["stats up %d%% of the time"], math.floor(uptime * 100 + 0.5))
    end
    if #parts == 0 then return nil end
    return table.concat(parts, ", ")
end

local function ResolveBagSlotFromOwner(tooltip, itemLink)
    local owner = tooltip and tooltip.GetOwner and tooltip:GetOwner()
    if not owner or type(owner) ~= "table" then return nil, nil end
    local b = owner.bagID or (owner.GetBagID and owner:GetBagID())
    local s = owner.slotID or (owner.GetSlotID and owner:GetSlotID()) or (owner.GetID and owner:GetID())
    if type(b) == "number" and type(s) == "number" and b >= 0 and s >= 1 then
        local bagLink = nil
        if C_Container and C_Container.GetContainerItemLink then
            local ok, l = pcall(C_Container.GetContainerItemLink, b, s)
            if ok then bagLink = l end
        elseif GetContainerItemLink then
            local ok, l = pcall(GetContainerItemLink, b, s)
            if ok then bagLink = l end
        end
        if bagLink and bagLink == itemLink then
            return b, s
        end
    end
    return nil, nil
end

local function AppendDisenchantWarningToTooltip(tooltip, itemLink, bagID, slotID, isEquippedSlot, isShoppingTip)
    if not tooltip or not itemLink or isEquippedSlot == true or isShoppingTip then return end
    local db = GearSetImproverDB
    if not db or db.enabled == false or db.deValueWarning == false then return end
    if not (GSI_UI and GSI_UI.EvaluateDisenchantValue and GSI_UI.FormatCopperMoney) then return end
    if deWarnTipShown[tooltip] == itemLink then return end

    local _, _, quality, _, _, _, _, _, equipLoc = GetItemInfo(itemLink)
    if not quality or quality < 2 then return end
    if not equipLoc or equipLoc == "" or equipLoc == "INVTYPE_NON_EQUIP"
       or equipLoc == "INVTYPE_BAG" or equipLoc == "INVTYPE_BODY" or equipLoc == "INVTYPE_TABARD" then
        return
    end

    if bagID == nil or slotID == nil then
        bagID, slotID = ResolveBagSlotFromOwner(tooltip, itemLink)
    end

    local eval = GSI_UI:EvaluateDisenchantValue(itemLink, bagID, slotID)
    if eval and eval.isWarning then
        deWarnTipShown[tooltip] = itemLink
        local deTxt = GSI_UI.FormatCopperMoney(eval.deValue)
        local betterLabel
        if eval.warnAH and eval.effectiveAhPrice and (not eval.warnVendor or eval.effectiveAhPrice >= eval.vendorPrice) then
            betterLabel = string.format(L["AH %s > DE %s"], GSI_UI.FormatCopperMoney(eval.effectiveAhPrice), deTxt)
        else
            betterLabel = string.format(L["Vendor %s > DE %s"], GSI_UI.FormatCopperMoney(eval.vendorPrice), deTxt)
        end
        local isDeCursor = (SpellIsTargeting and SpellIsTargeting() and IsCurrentSpell and IsCurrentSpell(13262)) and true or false
        AddOwnLine(tooltip, L["|cffff5544! Do not disenchant|r"], 1, 0.33, 0.27, nil, isDeCursor, "|cff40ff9e" .. betterLabel .. "|r")
        tooltip:Show()

        if bagID ~= nil and slotID ~= nil and GSI_UI.ShouldWarnBeforeDisenchant and GSI_UI.ArmBagDisenchantGuard then
            local itemObj = { link = itemLink, bagID = bagID, slotID = slotID, quality = quality }
            local shouldBlock, freshEval = GSI_UI.ShouldWarnBeforeDisenchant(itemObj)
            if shouldBlock then
                local owner = tooltip.GetOwner and tooltip:GetOwner()
                GSI_UI:ArmBagDisenchantGuard(owner, itemObj, freshEval or eval)
            end
        end
    end
end

local function AppendScoreToTooltip(tooltip, itemLink, bagID, slotID, isEquippedSlot)
    local okTotal = pcall(function()
        if not tooltip or not itemLink then return end
        if GSI_UI and GSI_UI._gearHoverTooltip and not (IsShiftKeyDown and IsShiftKeyDown()) then return end
        if GSI_IsProcessing then return end

        local tipName = (tooltip.GetName and tooltip:GetName()) or ""
        if SKIP_TOOLTIPS[tipName] then return end

        local db = GearSetImproverDB
        if not db or db.enabled == false then return end
        -- The score lines can be switched off on their own (Rating display settings)
        if db.tooltipScores == false then return end

        -- Duplicate guard: prevent appending duplicate score lines on repeated tooltip updates
        local numLines = (tooltip.NumLines and tooltip:NumLines()) or 0
        if numLines > 0 and tipName ~= "" then
            for i = numLines, math.max(1, numLines - 15), -1 do
                local lineObj = _G[tipName .. "TextLeft" .. i]
                local text = lineObj and lineObj.GetText and lineObj:GetText()
                if text and (ownLines[lineObj] == text or text:find("[GSI Override:", 1, true)
                    or text:find("[GSI Effect:", 1, true)) then
                    return
                end
            end
        end
        -- None of GSI's lines are in the tooltip now: a bold font left on one
        -- of its strings belongs to an earlier item
        RestoreFonts(tooltip)

        local isShoppingTip = (tipName:find("ShoppingTooltip", 1, true) ~= nil)
            or (tipName:find("Comparison", 1, true) ~= nil)
            or (tooltip.isShopping == true)

        local playerClass = GetResolvedPlayerClass()
        local activeSpecIndex = (GSI_StatWeights and GSI_StatWeights.GetActiveSpecIndex and GSI_StatWeights:GetActiveSpecIndex()) or 1

        if GSI_SetBonus and GSI_SetBonus.EnsureEquippedSetsUpdated then
            GSI_SetBonus:EnsureEquippedSetsUpdated()
        end

        -- Verify item is equippable
        local isEquip = (C_Item and C_Item.IsEquippableItem and C_Item.IsEquippableItem(itemLink))
        if isEquip == nil then
            isEquip = (_G.IsEquippableItem and _G.IsEquippableItem(itemLink))
        end
        if isEquip == false then return end

        local equipLoc = select(9, GetItemInfo(itemLink))
        if not equipLoc or equipLoc == "" or type(equipLoc) ~= "string" then
            equipLoc = select(4, (C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant)(itemLink))
        end
        if not equipLoc or type(equipLoc) ~= "string" or equipLoc == "" or equipLoc == "INVTYPE_NON_EQUIP" then
            return
        end

        -- Must map to a valid GSI equipment slot
        if not GSI_ClassicData or not GSI_ClassicData.EquipLocToSlot or not GSI_ClassicData.EquipLocToSlot[equipLoc] then
            return
        end

        local activeTankMode = db.tankMode or (GSI_Config and GSI_Config.TankMode) or "Survival"
        local activeWeightMode = db.weightMode or (GSI_Config and GSI_Config.WeightMode) or "ST"
        local classData = GSI_ClassicData.Classes and GSI_ClassicData.Classes[playerClass]

        -- Build available profiles for class
        local availableProfiles = {}
        if GSI_UI and GSI_UI.GetClassProfiles then
            availableProfiles = GSI_UI:GetClassProfiles(playerClass) or {}
        end

        -- Determine which profiles to display in tooltip
        local profilesToShow = {}
        local cfgProfiles = db.tooltipProfiles and db.tooltipProfiles[playerClass]
        local cfgSpecs = db.tooltipSpecs and db.tooltipSpecs[playerClass]

        if cfgProfiles and type(cfgProfiles) == "table" then
            for _, pInfo in ipairs(availableProfiles) do
                if cfgProfiles[pInfo.key] then
                    profilesToShow[#profilesToShow + 1] = pInfo
                end
            end
        elseif cfgSpecs and type(cfgSpecs) == "table" then
            -- Fallback migration from legacy tooltipSpecs
            for _, pInfo in ipairs(availableProfiles) do
                if cfgSpecs[pInfo.specIndex] then
                    if pInfo.mode == "ST" or pInfo.mode == "Survival" then
                        profilesToShow[#profilesToShow + 1] = pInfo
                    end
                end
            end
        end

        -- Fallback: show active spec + active mode
        if #profilesToShow == 0 then
            for _, pInfo in ipairs(availableProfiles) do
                if pInfo.specIndex == activeSpecIndex then
                    local isMatch = false
                    if pInfo.mode == "Survival" or pInfo.mode == "Threat" or pInfo.mode == "DMG" then
                        isMatch = (pInfo.mode == activeTankMode) or (activeTankMode == "DMG" and pInfo.mode == "Threat")
                    else
                        isMatch = (pInfo.mode == activeWeightMode)
                    end
                    if isMatch then
                        profilesToShow[#profilesToShow + 1] = pInfo
                        break
                    end
                end
            end
            if #profilesToShow == 0 then
                for _, pInfo in ipairs(availableProfiles) do
                    if pInfo.specIndex == activeSpecIndex and (pInfo.mode == "ST" or pInfo.mode == "Survival") then
                        profilesToShow[#profilesToShow + 1] = pInfo
                        break
                    end
                end
            end
            if #profilesToShow == 0 and #availableProfiles > 0 then
                profilesToShow[1] = availableProfiles[1]
            end
        end

        local function AddTipLine(text, r, g, b, wrap, bold, right)
            AddOwnLine(tooltip, text, r, g, b, wrap, bold, right)
        end

        local function AddTipBlank()
            AddBlankLine(tooltip)
        end

        -- Show saved sets for every spec, including the active one. Sets that
        -- keep the spec's weights use its selected tooltip modes or current mode.
        local linesToShow = profilesToShow
        if GSI_UI and GSI_UI.IsCompareSpecSets and GSI_UI:IsCompareSpecSets()
            and GSI_UI.GetCompareSetsForProfile and GSI_UI.GetCurrentModeFor and GSI_CompareEngine.GetSetSetup then
            local numSpecs = (playerClass == "DRUID") and 4 or 3
            local tickedModes, tickedLines, specOrder, inOrder = {}, {}, {}, {}
            for _, pInfo in ipairs(profilesToShow) do
                local s = pInfo.specIndex
                tickedModes[s] = tickedModes[s] or {}
                tickedModes[s][#tickedModes[s] + 1] = pInfo.mode
                tickedLines[s] = tickedLines[s] or {}
                tickedLines[s][#tickedLines[s] + 1] = pInfo
                if not inOrder[s] then inOrder[s] = true; specOrder[#specOrder + 1] = s end
            end
            for s = 1, numSpecs do
                if not inOrder[s] then inOrder[s] = true; specOrder[#specOrder + 1] = s end
            end

            local seenLine = {}
            local setLines, setModes = {}, {}
            for s = 1, numSpecs do
                for _, lineMode in ipairs(tickedModes[s] or { GSI_UI:GetCurrentModeFor(s) }) do
                    for _, set in ipairs(GSI_UI:GetCompareSetsForProfile(s, lineMode)) do
                        local key = tostring(s) .. "|" .. tostring(set.mode) .. "|" .. set.name
                        if not seenLine[key] then
                            seenLine[key] = true
                            setLines[s] = setLines[s] or {}
                            setModes[s] = setModes[s] or {}
                            setModes[s][set.mode] = true
                            setLines[s][#setLines[s] + 1] = {
                                specIndex = s,
                                mode = set.mode,
                                setName = set.name,
                            }
                        end
                    end
                end
            end

            -- Keep worn-gear comparisons for specs without sets and for
            -- selected modes of the active spec without a matching set.
            linesToShow = {}
            for _, s in ipairs(specOrder) do
                for _, pInfo in ipairs(tickedLines[s] or {}) do
                    if not setModes[s] or (s == activeSpecIndex and not setModes[s][pInfo.mode]) then
                        linesToShow[#linesToShow + 1] = pInfo
                    end
                end
                for _, l in ipairs(setLines[s] or {}) do
                    linesToShow[#linesToShow + 1] = l
                end
            end
        end

        local addedAnyScore = false
        local canDW = (GSI_ClassicData.CanDualWield and GSI_ClassicData:CanDualWield()) == true
        local itemStats = nil
        local statsFetched = false
        local shownHints = nil
        -- Scored lines and talent notes, drawn once all are known: the spec
        -- played first, an empty line, the other specs, then the notes
        local rows = {}
        local hintLines = {}

        local function AddHintOnce(hintKey, text)
            if not shownHints then shownHints = {} end
            if shownHints[hintKey] then return end
            shownHints[hintKey] = true
            hintLines[#hintLines + 1] = text
        end

        for _, pInfo in ipairs(linesToShow) do
            local specIdx = pInfo.specIndex
            local modeVal = pInfo.mode
            local vsSetName = pInfo.setName

            GSI_IsProcessing = true
            local setComplete = true
            local ok, _, _, newScore, delta, _, targetSlotID, isLevelTooHigh, minLevel, baseComplete = pcall(function()
                local setSetup, setBase = nil, nil
                if vsSetName then
                    local complete
                    setSetup, setBase, complete = GSI_CompareEngine:GetSetSetup(vsSetName, specIdx, modeVal)
                    if not setSetup then vsSetName = nil end
                    setComplete = (complete ~= false)
                end
                return GSI_CompareEngine:Compare(itemLink, setSetup, setBase, specIdx, modeVal)
            end)
            GSI_IsProcessing = false

            -- An item of the gear compared with (the set, or the gear worn) has no data in the client yet, as a
            -- set item in the bank before it is first seen in a session: its slot counts as empty, and any item
            -- for that slot would look like an upgrade by its whole score. The line shows the item's own score
            -- and "(...)" for the difference; ItemData.lua draws open tooltips anew once the data arrives.
            local basePending = ok and (not setComplete or baseComplete == false)

            if ok and newScore ~= nil then
                addedAnyScore = true

                local color = COLOR_VALUE
                if not isShoppingTip and not basePending then
                    if delta > 0 then
                        color = COLOR_BETTER
                    elseif delta < 0 then
                        color = COLOR_WORSE
                    end
                end

                local deltaPart = ""
                if basePending and not isShoppingTip then
                    deltaPart = " " .. COLOR_SUB .. "(...)" .. COLOR_END
                elseif not isShoppingTip then
                    local sign = (delta >= 0) and "+" or ""
                    local absDelta = math.abs(delta)
                    local deltaFormatted = (absDelta < 10 and absDelta > 0)
                        and string.format("%.2f", delta)
                        or string.format("%.1f", delta)
                    local slotSuffix = ""
                    if equipLoc == "INVTYPE_WEAPON" and targetSlotID == 17 then
                        slotSuffix = L[" vs OH"]
                    elseif equipLoc == "INVTYPE_WEAPON" and targetSlotID == 16 and canDW then
                        slotSuffix = L[" vs MH"]
                    elseif equipLoc == "INVTYPE_FINGER" and targetSlotID then
                        local sNum = (targetSlotID == 12) and "2" or "1"
                        slotSuffix = string.format(L[" vs Finger %s"], sNum)
                    end
                    deltaPart = string.format(" %s(%s%s%s)%s", color, sign, deltaFormatted, slotSuffix, COLOR_END)
                end

                local levelNotice = ""
                if isLevelTooHigh and minLevel then
                    levelNotice = string.format(L[" %s[Req. Lvl %d]%s"], COLOR_WORSE, minLevel, COLOR_END)
                end

                local scoreFormatted = (newScore < 100)
                    and string.format("%.2f", newScore)
                    or string.format("%.1f", newScore)

                rows[#rows + 1] = {
                    key = pInfo.key,
                    idx = #rows + 1,
                    spec = specIdx,
                    mode = modeVal,
                    setName = vsSetName,
                    score = scoreFormatted,
                    tail = deltaPart .. levelNotice,
                }

                -- Talent dependency hints (EN + DE talent pattern detection, strictly English hints)
                if not statsFetched then
                    statsFetched = true
                    itemStats = GSI_ItemScore and GSI_ItemScore.GetParsedStats and GSI_ItemScore:GetParsedStats(itemLink)
                end

                if itemStats then
                    local hasInt = itemStats.Intellect and itemStats.Intellect > 0
                    local hasSpi = itemStats.Spirit and itemStats.Spirit > 0
                    local hasMana = itemStats.Mana and itemStats.Mana > 0

                    if playerClass == "SHAMAN" and specIdx == 2 and hasInt then
                        if not HasTalentRank(specIdx, "mental dexterity", "geistige gewandtheit") then
                            AddHintOnce("SHAMAN_MD", L["  |cffffaa00Note: INT assumes 'Mental Dexterity' talent|r"])
                        end
                    elseif playerClass == "HUNTER" and (specIdx == 2 or specIdx == 3) and hasInt then
                        if not HasTalentRank(specIdx, "careful aim", "sorgfältiges zielen") then
                            AddHintOnce("HUNTER_CA", L["  |cffffaa00Note: INT assumes 'Careful Aim' talent|r"])
                        end
                    elseif playerClass == "PALADIN" and specIdx == 1 and hasSpi then
                        if not HasTalentRank(specIdx, "reverence", "ehrfurcht") then
                            AddHintOnce("PALADIN_REV", L["  |cffffaa00Note: SPI assumes 'Reverence' talent|r"])
                        end
                    elseif playerClass == "PALADIN" and specIdx == 3 and hasInt then
                        if not HasTalentRank(specIdx, "champion of the light", "champion des lichts") then
                            AddHintOnce("PALADIN_COTL", L["  |cffffaa00Note: INT assumes 'Champion of the Light' talent|r"])
                        end
                    elseif playerClass == "MAGE" and specIdx == 1 and (hasInt or hasMana) then
                        local hasAB = HasTalentRank(specIdx, "arcane blast", "arkanschlag")
                        local hasAW = HasTalentRank(specIdx, "arcane wrath", "arkaner zorn")
                        if hasInt then
                            if not hasAB and not hasAW then
                                AddHintOnce("MAGE_ARC_BOTH", L["  |cffffaa00Note: INT assumes 'Arcane Blast' & 'Arcane Wrath'|r"])
                            elseif not hasAB then
                                AddHintOnce("MAGE_AB", L["  |cffffaa00Note: INT assumes 'Arcane Blast' talent|r"])
                            elseif not hasAW then
                                AddHintOnce("MAGE_AW_INT", L["  |cffffaa00Note: INT assumes 'Arcane Wrath' talent|r"])
                            end
                        elseif hasMana and not hasAW then
                            AddHintOnce("MAGE_AW_MANA", L["  |cffffaa00Note: Mana assumes 'Arcane Wrath' talent|r"])
                        end
                    end
                end
            end
        end

        -- One two-column line per score: "[icon] Restoration AoE" on the left,
        -- "11.19 (+4.05)" on the right edge. The spec played comes first, in
        -- the class colour, larger and outlined; an empty line; the other
        -- specs in grey. A line scored against a set names the set, GSI's own
        -- too: its "vs Finger N" is a slot of that set, not of the gear worn.
        if #rows > 0 then
            local classHex = "ffffff"
            if GSI_UI and GSI_UI.GetClassColor then
                local okC, _, _, _, hex = pcall(GSI_UI.GetClassColor, GSI_UI)
                if okC and type(hex) == "string" and #hex == 6 then classHex = hex end
            end

            local function RenderRow(r, isActive)
                local sData = classData and classData.specs and classData.specs[r.spec]
                local left = (sData and sData.icon) and ("|T" .. sData.icon .. ":0|t ") or ""
                left = left .. (isActive and ("|cff" .. classHex) or "|cffb4b4b4")
                    .. ((sData and sData.name and L[sData.name]) or string.format(L["Spec %s"], tostring(r.spec))) .. COLOR_END
                    .. (isActive and " |cffe6e6e6" or " |cff8c8c8c") .. L[ModeShort(r.mode)] .. COLOR_END
                if r.setName then
                    local shownSet = (r.setName:gsub("^GSI: ", ""))
                    left = left .. " |cff707070" .. shownSet .. COLOR_END
                end
                local right = (isActive and COLOR_VALUE or "|cffc8c8c8") .. r.score .. COLOR_END .. r.tail
                AddTipLine(left, 1, 1, 1, nil, isActive, right)
            end

            local customOrder = db.tooltipProfileOrder and db.tooltipProfileOrder[playerClass]
            if customOrder and #customOrder > 0 then
                local rank = {}
                for i, k in ipairs(customOrder) do rank[k] = i end
                table.sort(rows, function(a, b)
                    local ra = (a.key and rank[a.key]) or (1000 + (a.idx or 0))
                    local rb = (b.key and rank[b.key]) or (1000 + (b.idx or 0))
                    if ra ~= rb then return ra < rb end
                    return (a.idx or 0) < (b.idx or 0)
                end)
                for _, r in ipairs(rows) do
                    RenderRow(r, r.spec == activeSpecIndex)
                end
            else
                local anyActive, anyOther = false, false
                for _, r in ipairs(rows) do
                    if r.spec == activeSpecIndex then anyActive = true else anyOther = true end
                end
                for _, r in ipairs(rows) do
                    if r.spec == activeSpecIndex then RenderRow(r, true) end
                end
                if anyActive and anyOther then AddTipBlank() end
                for _, r in ipairs(rows) do
                    if r.spec ~= activeSpecIndex then RenderRow(r, false) end
                end
            end
            for _, h in ipairs(hintLines) do
                AddTipLine(h, 1, 0.67, 0, true)
            end
        end

        if addedAnyScore then
            -- Overrides & Situational Effects
            if GSI_Overrides and GSI_Overrides.GetOverride then
                local overrideScore, reason, _, isSituational, context = GSI_Overrides:GetOverride(itemLink, playerClass, db.contentMode, false, activeSpecIndex)
                if reason then
                    if isSituational then
                        local active = GSI_Overrides:IsSituationalActive(context)
                        if active and overrideScore and overrideScore > 0 then
                            AddTipLine(string.format(
                                L["|cffffaa00[Situational: +%.1f]|r |cffaaaaaa(%s: %s)|r"],
                                overrideScore, L[context or "Context"], L[reason]
                            ), 1, 1, 1, true)
                        else
                            AddTipLine(string.format(
                                L["|cffffaa00[Situational]|r |cffaaaaaa(%s: %s)|r"],
                                L[context or "Context"], L[reason]
                            ), 1, 1, 1, true)
                        end
                    elseif overrideScore and overrideScore > 0 then
                        AddTipLine(string.format(
                            "|cff00ffff[GSI Override: +%.1f]|r |cffaaaaaa(%s)|r",
                            overrideScore, L[reason]
                        ), 1, 1, 1, true)
                    end
                end
            end

            -- Use and proc effects (LibForeverTrinketData) for the spec played: what
            -- they add and what they amount to on average
            if GSI_ItemScore and GSI_ItemScore.GetEffectValue then
                local fxScore, rates, simmed, uptime = GSI_ItemScore:GetEffectValue(itemLink)
                local what = EffectSummary(rates, simmed, uptime)
                if fxScore and fxScore >= 0.05 and what then
                    AddTipLine(string.format("|cff00ffff[GSI Effect: +%.1f]|r |cffaaaaaa(%s)|r", fxScore, what),
                        1, 1, 1, true)
                end
            end

            -- Set Bonus Threshold Progression & Piece Limits
            if GSI_SetBonus and GSI_SetBonus.GetThresholdProgression then
                local prog = GSI_SetBonus:GetThresholdProgression(itemLink)
                if prog and prog.setName then
                    if prog.maxEquipped and prog.count >= prog.maxEquipped then
                        AddTipLine(string.format(
                            L["|cffff8800Set: %s (%d/%d Limit Reached)|r"],
                            prog.setName, prog.count, prog.maxEquipped
                        ), 1, 1, 1, true)
                    elseif prog.nextThreshold then
                        local gainText = (prog.nextScoreDelta and prog.nextScoreDelta > 0)
                            and string.format(L[" (+%.1f GSI)"], prog.nextScoreDelta)
                            or ""
                        AddTipLine(string.format(
                            L["|cff00ff00Set: %s|r |cffaaaaaa(%d pcs, next at %d)%s|r"],
                            prog.setName, prog.count, prog.nextThreshold, gainText
                        ), 1, 1, 1, true)
                    end
                end
            end

            -- Debug stat weights line
            if db.debug and GSI_StatWeights and GSI_StatWeights.GetWeights then
                local w = GSI_StatWeights:GetWeights()
                if w then
                    local dbg
                    if (w.SpellPower or 0) >= (w.AttackPower or 0) and (w.SpellPower or 0) > (w.Defense or 0) then
                        dbg = string.format(
                            "%sW: Int:%.2f Spi:%.2f SP:%.2f Crit:%.2f Hit:%.2f%s",
                            COLOR_SUB, w.Intellect or 0, w.Spirit or 0, w.SpellPower or 0, w.Crit or 0, w.Hit or 0, COLOR_END
                        )
                    else
                        dbg = string.format(
                            "%sW: Sta:%.2f Agi:%.2f Def:%.2f Arm:%.3f Str:%.2f%s",
                            COLOR_SUB, w.Stamina or 0, w.Agility or 0, w.Defense or 0, w.Armor or 0, w.Strength or 0, COLOR_END
                        )
                    end
                    AddTipLine(dbg, 0.67, 0.67, 0.67, true)
                end
            end
        end

        if addedAnyScore then
            tooltip:Show()
        end
        AppendDisenchantWarningToTooltip(tooltip, itemLink, bagID, slotID, isEquippedSlot, isShoppingTip)
    end)

    if not okTotal then
        GSI_IsProcessing = false
    end
end

-- Scores made before (the optimizer's, the gear worn with its score) start
-- over: they follow GSI_TooltipCache's revision (TooltipCache.lua)
function GSI_TooltipHook:ResetCache()
    if GSI_TooltipCache and GSI_TooltipCache.Invalidate then
        GSI_TooltipCache:Invalidate()
    end
end

-- An item tooltip that is already open keeps the score lines it was built
-- with. After a spec or talent change rebuild the open ones from fresh scores:
-- RefreshData (retail tooltip data) re-runs the item post-call, which appends
-- the new lines; older tooltips get the same link set again.
local OPEN_TIP_NAMES = {
    "GameTooltip", "ShoppingTooltip1", "ShoppingTooltip2",
    "ItemRefTooltip", "ItemRefShoppingTooltip1", "ItemRefShoppingTooltip2",
}
function GSI_TooltipHook:RefreshShownTooltips()
    self:ResetCache()
    for _, name in ipairs(OPEN_TIP_NAMES) do
        local tip = _G[name]
        if tip and tip.IsShown and tip:IsShown() and tip.GetItem then
            local okItem, _, link = pcall(tip.GetItem, tip)
            if okItem and link then
                if tip.RefreshData then
                    pcall(tip.RefreshData, tip)
                elseif tip.SetHyperlink then
                    pcall(tip.SetHyperlink, tip, link)
                end
            end
        end
    end
end

function GSI_TooltipHook.AppendScoreToTooltip(self_or_tip, tip_or_link, link_maybe)
    if link_maybe ~= nil then
        AppendScoreToTooltip(tip_or_link, link_maybe)
    elseif self_or_tip == GSI_TooltipHook then
        AppendScoreToTooltip(tip_or_link, nil)
    else
        AppendScoreToTooltip(self_or_tip, tip_or_link)
    end
end

-- The spec icons drawn inline in score lines. A texture the client has not
-- loaded yet comes out blank in the tooltip that first shows it, and the
-- tooltip is not redrawn when it arrives, so they are loaded once up front
-- and kept by textures on an invisible frame.
local function PreloadSpecIcons()
    if GSI_TooltipHook._iconPreload or not CreateFrame then return end
    local cd = GSI_ClassicData and GSI_ClassicData.Classes and GSI_ClassicData.Classes[GetResolvedPlayerClass()]
    if not (cd and cd.specs) then return end
    local holder = CreateFrame("Frame", nil, UIParent)
    holder:SetSize(16, 16)
    holder:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, 0)
    holder:SetAlpha(0)
    holder:EnableMouse(false)
    for _, sd in pairs(cd.specs) do
        if sd.icon then
            local t = holder:CreateTexture(nil, "ARTWORK")
            t:SetAllPoints(holder)
            t:SetTexture(sd.icon)
        end
    end
    GSI_TooltipHook._iconPreload = holder
end

function GSI_TooltipHook:Initialize()
    if self._initialized then return end
    self._initialized = true
    pcall(PreloadSpecIcons)

    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
            if not tooltip or not data then return end
            local link = data.hyperlink
            if not link and data.guid then
                link = C_Item and C_Item.GetItemLinkByGUID and C_Item.GetItemLinkByGUID(data.guid)
            end
            if not link and data.id then
                link = select(2, GetItemInfo(data.id)) or ("item:" .. data.id)
            end
            if not link and tooltip.GetItem then
                local _, itemLink = tooltip:GetItem()
                link = itemLink
            end

            if link then
                local bagID, slotID, isEquippedSlot
                if data.guid and C_Item and C_Item.GetItemLocation then
                    local okLoc, loc = pcall(C_Item.GetItemLocation, data.guid)
                    if okLoc and loc then
                        if loc.IsEquipmentSlot and loc:IsEquipmentSlot() then
                            isEquippedSlot = true
                        elseif loc.IsBagAndSlot and loc:IsBagAndSlot() then
                            bagID, slotID = loc:GetBagAndSlot()
                        end
                    end
                end
                AppendScoreToTooltip(tooltip, link, bagID, slotID, isEquippedSlot)
            end
        end)
    end

    local function HookTip(tip)
        if not tip then return end
        -- OnTooltipSetItem no longer exists on the WoW Forever client (retail
        -- tooltip system, items go through TooltipDataProcessor above); hooking
        -- it throws and aborted the rest of Initialize. Hook it only if present.
        if tip.HookScript and tip.HasScript and tip:HasScript("OnTooltipSetItem") then
            tip:HookScript("OnTooltipSetItem", function(selfTip)
                local _, link = selfTip:GetItem()
                if link then AppendScoreToTooltip(selfTip, link) end
            end)
        end
        if tip.SetHyperlink then
            hooksecurefunc(tip, "SetHyperlink", function(selfTip, link)
                if link then AppendScoreToTooltip(selfTip, link) end
            end)
        end
    end

    HookTip(GameTooltip)
    HookTip(ItemRefTooltip)
    HookTip(ShoppingTooltip1)
    HookTip(ShoppingTooltip2)
    HookTip(ItemRefShoppingTooltip1)
    HookTip(ItemRefShoppingTooltip2)

    -- Scores start over on equipment, talent, level, set and profile changes
    if not self._hooksInstalled then
        self._hooksInstalled = true

        -- A burst of events (a set swap, a respec, SPELLS_CHANGED on zoning) resets the cache once: each reset bumps
        -- the revision the optimizer's caches follow, so every one of them made all scores start over
        local resetQueued = false
        local function OnStateInvalidated()
            if resetQueued then return end
            resetQueued = true
            C_Timer.After(0.1, function()
                resetQueued = false
                GSI_TooltipHook:ResetCache()
            end)
        end

        if hooksecurefunc then
            if GSI_StatWeights then
                if GSI_StatWeights.SetActiveProfile then hooksecurefunc(GSI_StatWeights, "SetActiveProfile", OnStateInvalidated) end
                if GSI_StatWeights.SaveProfile then hooksecurefunc(GSI_StatWeights, "SaveProfile", OnStateInvalidated) end
                if GSI_StatWeights.DeleteProfile then hooksecurefunc(GSI_StatWeights, "DeleteProfile", OnStateInvalidated) end
                if GSI_StatWeights.RenameProfile then hooksecurefunc(GSI_StatWeights, "RenameProfile", OnStateInvalidated) end
                if GSI_StatWeights.SetSchoolEnabled then hooksecurefunc(GSI_StatWeights, "SetSchoolEnabled", OnStateInvalidated) end
            end
            if GSI_TalentIntegration and GSI_TalentIntegration.Invalidate then
                hooksecurefunc(GSI_TalentIntegration, "Invalidate", OnStateInvalidated)
            end
            if GSI_SetBonus and GSI_SetBonus.UpdateEquippedSets then
                hooksecurefunc(GSI_SetBonus, "UpdateEquippedSets", OnStateInvalidated)
            end
        end

        if CreateFrame then
            local evtFrame = CreateFrame("Frame", "GSI_TooltipCacheEventFrame")
            local events = {
                "PLAYER_EQUIPMENT_CHANGED",
                "EQUIPMENT_SWAP_FINISHED",
                "EQUIPMENT_SETS_CHANGED", -- a set tied to a spec was saved again
                "PLAYER_TALENT_UPDATE",
                "CHARACTER_POINTS_CHANGED",
                "PLAYER_LEVEL_UP",
                "PLAYER_ENTERING_WORLD",
                "ACTIVE_TALENT_GROUP_CHANGED",
                "LEARNED_SPELL_IN_TAB",
                "SPELLS_CHANGED",
            }
            for _, ev in ipairs(events) do
                pcall(function() evtFrame:RegisterEvent(ev) end)
            end
            evtFrame:SetScript("OnEvent", OnStateInvalidated)
            self._eventFrame = evtFrame
        end
    end
end
