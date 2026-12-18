-- ============================================================
-- GearSetImprover - JunkTab.lua (WoW Forever)
-- Lists bag gear that is weaker for the player's gear profiles.
-- Supports quick selling at merchants and disenchanting.
-- ============================================================

local L = GSI_L
-- WoW Forever has only C_Spell.IsCurrentSpell; older clients the global
local IsCurrentSpell = (C_Spell and C_Spell.IsCurrentSpell) or IsCurrentSpell

GSI_UI = GSI_UI or {}

local GetItemInfo = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo or function() return nil end
local GetItemInfoInstant = (C_Item and C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant or function() return nil end
local GetItemIcon = _G.GSI_GetItemIcon or function() return "Interface\\Icons\\INV_Misc_QuestionMark" end

local print = function(...)
    if GSI_Print then
        GSI_Print(...)
    elseif not (GearSetImproverDB and (GearSetImproverDB.disableChatOutput or GearSetImproverDB.disableChat)) then
        _G.print(...)
    end
end

local _BackdropTemplateMixin = _G.BackdropTemplateMixin
local _BACKDROP_TEMPLATE = _BackdropTemplateMixin and "BackdropTemplate" or nil

local function SafeGetNumBagSlots(bag)
    if C_Container and C_Container.GetContainerNumSlots then
        return C_Container.GetContainerNumSlots(bag) or 0
    elseif GetContainerNumSlots then
        return GetContainerNumSlots(bag) or 0
    end
    return 0
end

local function SafeGetBagItemLink(bag, slot)
    if C_Container and C_Container.GetContainerItemLink then
        return C_Container.GetContainerItemLink(bag, slot)
    elseif GetContainerItemLink then
        return GetContainerItemLink(bag, slot)
    end
    return nil
end

local function SafeUseBagItem(bag, slot)
    if C_Container and C_Container.UseContainerItem then
        C_Container.UseContainerItem(bag, slot)
    elseif UseContainerItem then
        UseContainerItem(bag, slot)
    end
end

-- The tab has no refresh button: while it is on screen the list follows what
-- it is made from. The bags, the worn gear it is measured against, the
-- Equipment Sets that protect their items, a merchant opening or closing, the
-- end of combat (nothing is listed during it) and learning Disenchant. The
-- window also fills the tab when it opens and after each of its bag scans.
local _junkEventFrame = CreateFrame("Frame")
local function SafeRegister(evt)
    pcall(function() _junkEventFrame:RegisterEvent(evt) end)
end
SafeRegister("BAG_UPDATE_DELAYED")
SafeRegister("PLAYER_EQUIPMENT_CHANGED")
SafeRegister("EQUIPMENT_SETS_CHANGED")
SafeRegister("MERCHANT_SHOW")
SafeRegister("MERCHANT_CLOSED")
SafeRegister("MERCHANT_UPDATE")
SafeRegister("PLAYER_REGEN_ENABLED")
SafeRegister("SPELLS_CHANGED")
SafeRegister("SKILL_LINES_CHANGED")

-- One list rebuild per burst (selling all fires a bag and merchant update per item sold)
local _junkUpdateQueued = false
_junkEventFrame:SetScript("OnEvent", function(self, event, ...)
    if not (GSI_UI.activeTab == "JUNK" and GSI_UI.mainFrame and GSI_UI.mainFrame:IsShown()) then return end
    if _junkUpdateQueued then return end
    _junkUpdateQueued = true
    C_Timer.After(0.2, function()
        _junkUpdateQueued = false
        if not (GSI_UI.activeTab == "JUNK" and GSI_UI.mainFrame and GSI_UI.mainFrame:IsShown()) then return end
        local frame = GSI_UI.mainFrame.tabFrames and GSI_UI.mainFrame.tabFrames["JUNK"]
        if frame and not (InCombatLockdown and InCombatLockdown()) then
            GSI_UI:UpdateJunkList(frame)
        end
    end)
end)

local function _SkinFrame(frame, style, hasTop)
    if GSI_UI and GSI_UI.SkinFrame then
        return GSI_UI:SkinFrame(frame, style, hasTop)
    end
end

local function _SkinButton(btn, isRed, isPrimary)
    if GSI_UI and GSI_UI.SkinButton then
        return GSI_UI:SkinButton(btn, isRed, isPrimary)
    end
end

GSI_Config.JunkThreshold = (GearSetImproverDB and GearSetImproverDB.junkThreshold) or GSI_Config.JunkThreshold or 5

local JUNK_EQUIPLOC = {
    INVTYPE_HEAD           = { INVSLOT_HEAD },
    INVTYPE_NECK           = { INVSLOT_NECK },
    INVTYPE_SHOULDER       = { INVSLOT_SHOULDER },
    INVTYPE_CLOAK          = { INVSLOT_BACK },
    INVTYPE_CHEST          = { INVSLOT_CHEST },
    INVTYPE_ROBE           = { INVSLOT_CHEST },
    INVTYPE_WRIST          = { INVSLOT_WRIST },
    INVTYPE_HAND           = { INVSLOT_HAND },
    INVTYPE_WAIST          = { INVSLOT_WAIST },
    INVTYPE_LEGS           = { INVSLOT_LEGS },
    INVTYPE_FEET           = { INVSLOT_FEET },
    INVTYPE_FINGER         = { INVSLOT_FINGER1, INVSLOT_FINGER2 },
    INVTYPE_TRINKET        = { INVSLOT_TRINKET1, INVSLOT_TRINKET2 },
    INVTYPE_WEAPON         = { INVSLOT_MAINHAND, INVSLOT_OFFHAND },
    INVTYPE_WEAPONMAINHAND = { INVSLOT_MAINHAND },
    INVTYPE_2HWEAPON       = { INVSLOT_MAINHAND },
    INVTYPE_WEAPONOFFHAND  = { INVSLOT_OFFHAND },
    INVTYPE_HOLDABLE       = { INVSLOT_OFFHAND },
    INVTYPE_SHIELD         = { INVSLOT_OFFHAND },
    INVTYPE_RANGED         = { INVSLOT_RANGED },
    INVTYPE_RANGEDRIGHT    = { INVSLOT_RANGED },
    INVTYPE_THROWN         = { INVSLOT_RANGED },
    INVTYPE_RELIC          = { INVSLOT_RANGED },
}

local function HasDisenchantSpell()
    local spellID = 13262 -- Disenchant

    if C_SpellBook and C_SpellBook.IsSpellKnown then
        local ok, known = pcall(C_SpellBook.IsSpellKnown, spellID)
        if ok and known then return true end
    end
    if C_Spell and C_Spell.IsSpellKnown then
        local ok, known = pcall(C_Spell.IsSpellKnown, spellID)
        if ok and known then return true end
    end
    if IsSpellKnown then
        local ok, known = pcall(IsSpellKnown, spellID)
        if ok and known then return true end
    end
    if IsPlayerSpell then
        local ok, known = pcall(IsPlayerSpell, spellID)
        if ok and known then return true end
    end
    if FindSpellBookSlotBySpellID then
        local ok, slot = pcall(FindSpellBookSlotBySpellID, spellID)
        if ok and slot and slot > 0 then return true end
    end

    local targetName = (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spellID))
                    or (GetSpellInfo and GetSpellInfo(spellID))
    if GetNumSpellTabs then
        local numTabs = GetNumSpellTabs() or 0
        for tab = 1, numTabs do
            local _, _, offset, numSpells = GetSpellTabInfo(tab)
            if offset and numSpells then
                for s = offset + 1, offset + numSpells do
                    if GetSpellBookItemInfo then
                        local sType, id = GetSpellBookItemInfo(s, BOOKTYPE_SPELL or "spell")
                        if sType == "SPELL" and id == spellID then
                            return true
                        end
                    end
                    if targetName and GetSpellBookItemName then
                        local sName = GetSpellBookItemName(s, BOOKTYPE_SPELL or "spell")
                        if sName and sName == targetName then
                            return true
                        end
                    end
                end
            end
        end
    end

    if GetNumSkillLines and GetSkillLineInfo then
        local enchSpellName = (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(7411))
                           or (GetSpellInfo and GetSpellInfo(7411))
        local numSkills = GetNumSkillLines() or 0
        for i = 1, numSkills do
            local skillName, isHeader = GetSkillLineInfo(i)
            if not isHeader and skillName then
                if (enchSpellName and skillName == enchSpellName)
                   or skillName == "Enchanting"
                   or skillName == "Verzauberkunst" then
                    return true
                end
            end
        end
    end

    if GetProfessions and GetProfessionInfo then
        local prof1, prof2 = GetProfessions()
        for _, p in ipairs({prof1, prof2}) do
            if p then
                local pName, _, _, _, _, _, skillLine = GetProfessionInfo(p)
                if skillLine == 333 or pName == "Enchanting" or pName == "Verzauberkunst" then
                    return true
                end
            end
        end
    end

    return false
end

local function GetEquippedScore(slotID)
    local link = GetInventoryItemLink("player", slotID)
    if not link then return 0 end
    return GSI_ItemScore:Calculate(link, nil, nil, nil, slotID) or 0
end

local ARMOR_SLOTS = {
    INVTYPE_HEAD     = true,
    INVTYPE_SHOULDER = true,
    INVTYPE_CHEST    = true,
    INVTYPE_ROBE     = true,
    INVTYPE_WRIST    = true,
    INVTYPE_HAND     = true,
    INVTYPE_WAIST    = true,
    INVTYPE_LEGS     = true,
    INVTYPE_FEET     = true,
}

-- Weapon usability centralized in GSI_ClassicData:IsWeaponUsable

local GSI_CLASS_MAX_ARMOR = {
    MAGE    = 1, -- Cloth
    PRIEST  = 1, -- Cloth
    WARLOCK = 1, -- Cloth
    ROGUE   = 2, -- Leather
    DRUID   = 2, -- Leather
    HUNTER  = 3, -- Mail
    SHAMAN  = 3, -- Mail
    WARRIOR = 4, -- Plate
    PALADIN = 4, -- Plate
}

local function IsItemUnusableForPlayer(link, bagID, slotID)
    if not link then return false end
    local _, _, _, ilvl, reqLevel, itemType, itemSubType, _, equipLoc, _, _, classID, subClassID = GetItemInfo(link)
    if not classID and (C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant) then
        local _, _, _, eLoc, _, cID, scID = (C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant)(link)
        equipLoc = equipLoc or eLoc
        classID = classID or cID
        subClassID = subClassID or scID
    end
    if not equipLoc or equipLoc == "" or equipLoc == "INVTYPE_NON_EQUIP" then return false end

    local playerClass = (GSI_ClassicData and GSI_ClassicData.GetPlayerClass and GSI_ClassicData:GetPlayerClass()) or select(2, UnitClass("player")) or "WARRIOR"
    local playerLevel = UnitLevel("player") or 60

    -- 1. Weapons (classID == 2)
    if classID == 2 then
        if (not subClassID or subClassID == 0) and itemSubType then
            local s = string.lower(itemSubType)
            if s:find("gun") or s:find("schuss") then subClassID = 3
            elseif s:find("crossbow") or s:find("armbrust") then subClassID = 18
            elseif s:find("bow") or s:find("bogen") then subClassID = 2
            elseif s:find("wand") or s:find("zauberstab") then subClassID = 19
            elseif s:find("dagger") or s:find("dolch") then subClassID = 15
            elseif s:find("polearm") or s:find("stange") then subClassID = 6
            elseif s:find("staff") or s:find("staebe") or s:find("stab") then subClassID = 10
            elseif s:find("thrown") or s:find("wurf") then subClassID = 16
            elseif s:find("fist") or s:find("faust") then subClassID = 13
            elseif s:find("fishing") or s:find("angel") then subClassID = 20
            elseif s:find("sword") or s:find("schwert") then
                subClassID = (equipLoc == "INVTYPE_2HWEAPON") and 8 or 7
            elseif s:find("axe") or s:find("axt") then
                subClassID = (equipLoc == "INVTYPE_2HWEAPON") and 1 or 0
            elseif s:find("mace") or s:find("kolben") then
                subClassID = (equipLoc == "INVTYPE_2HWEAPON") and 5 or 4
            end
        end

        local allowed = GSI_ClassicData and GSI_ClassicData.ClassAllowedWeapons and GSI_ClassicData.ClassAllowedWeapons[playerClass]
        if allowed and subClassID and not allowed[subClassID] then
            return true, "Weapon"
        end
        if equipLoc == "INVTYPE_WEAPONOFFHAND" then
            if GSI_ClassicData and GSI_ClassicData.CanDualWield and not GSI_ClassicData:CanDualWield() then
                return true, "Off-Hand"
            end
        end
    end

    -- 2. Shields (subClassID == 6 or INVTYPE_SHIELD)
    if equipLoc == "INVTYPE_SHIELD" or (classID == 4 and subClassID == 6) then
        if playerClass ~= "WARRIOR" and playerClass ~= "PALADIN" and playerClass ~= "SHAMAN" then
            return true, "Shield"
        end
    end

    -- 3. Armor slots (classID == 4)
    if classID == 4 and ARMOR_SLOTS[equipLoc] then
        if (not subClassID or subClassID == 0) and itemSubType then
            local s = string.lower(itemSubType)
            if s:find("cloth") or s:find("stoff") then subClassID = 1
            elseif s:find("leather") or s:find("leder") then subClassID = 2
            elseif s:find("mail") or s:find("schwere") then subClassID = 3
            elseif s:find("plate") or s:find("platte") then subClassID = 4
            end
        end

        if subClassID and subClassID > 0 then
            local maxArmor = GSI_CLASS_MAX_ARMOR[playerClass] or 4
            if subClassID > maxArmor then
                return true, "Armor"
            end
            if (playerClass == "HUNTER" or playerClass == "SHAMAN") and playerLevel < 40 and subClassID == 3 then
                if not (reqLevel and reqLevel >= 40) then
                    return true, "Armor"
                end
            end
            if (playerClass == "WARRIOR" or playerClass == "PALADIN") and playerLevel < 40 and subClassID == 4 then
                if not (reqLevel and reqLevel >= 40) then
                    return true, "Armor"
                end
            end
        end
    end

    -- 4. Relics (INVTYPE_RELIC)
    if equipLoc == "INVTYPE_RELIC" then
        if subClassID == 7 and playerClass ~= "PALADIN" then return true, "Relic" end
        if subClassID == 8 and playerClass ~= "DRUID" then return true, "Relic" end
        if subClassID == 9 and playerClass ~= "SHAMAN" then return true, "Relic" end
    end

    -- 5. Deep inspection via OptimizationEngine / Tooltip (armor lighter than the main type is wearable here
    -- whatever the upgrade Settings say: Clean-up has its own "other armor classes" option)
    if GSI_OptimizationEngine and GSI_OptimizationEngine.IsItemUsableForPlayer then
        if not GSI_OptimizationEngine:IsItemUsableForPlayer(link, bagID, slotID, true, nil, true) then
            if classID == 2 then return true, "Weapon"
            elseif equipLoc == "INVTYPE_SHIELD" then return true, "Shield"
            elseif classID == 4 and ARMOR_SLOTS[equipLoc] then return true, "Armor"
            elseif equipLoc == "INVTYPE_RELIC" then return true, "Relic"
            else return true, "Class"
            end
        end
    end

    return false
end

local function IsOtherArmorClass(link)
    if not link then return false end
    local _, _, _, ilvl, reqLevel, itemType, itemSubType, _, equipLoc, _, _, classID, subClassID = GetItemInfo(link)
    if not classID and (C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant) then
        local _, _, _, eLoc, _, cID, scID = (C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant)(link)
        equipLoc = equipLoc or eLoc
        classID = classID or cID
        subClassID = subClassID or scID
    end
    if not equipLoc or equipLoc == "" or equipLoc == "INVTYPE_NON_EQUIP" then return false end

    local playerClass = (GSI_ClassicData and GSI_ClassicData.GetPlayerClass and GSI_ClassicData:GetPlayerClass()) or select(2, UnitClass("player")) or "WARRIOR"
    local playerLevel = UnitLevel("player") or 60

    if equipLoc == "INVTYPE_SHIELD" then
        if playerClass ~= "WARRIOR" and playerClass ~= "PALADIN" and playerClass ~= "SHAMAN" then
            return true
        end
        return false
    end

    if ARMOR_SLOTS[equipLoc] then
        if (not subClassID or subClassID == 0) and itemSubType then
            local s = string.lower(itemSubType)
            if s:find("cloth") or s:find("stoff") then subClassID = 1
            elseif s:find("leather") or s:find("leder") then subClassID = 2
            elseif s:find("mail") or s:find("schwere") then subClassID = 3
            elseif s:find("plate") or s:find("platte") then subClassID = 4
            end
        end

        if subClassID and subClassID > 0 then
            local myArmorSub
            if playerClass == "WARRIOR" or playerClass == "PALADIN" then
                if playerLevel >= 40 then
                    myArmorSub = 4
                else
                    if subClassID == 4 and (reqLevel and reqLevel >= 40) then
                        return false
                    end
                    myArmorSub = 3
                end
            elseif playerClass == "HUNTER" or playerClass == "SHAMAN" then
                if playerLevel >= 40 then
                    myArmorSub = 3
                else
                    if subClassID == 3 and (reqLevel and reqLevel >= 40) then
                        return false
                    end
                    myArmorSub = 2
                end
            elseif playerClass == "ROGUE" or playerClass == "DRUID" then
                myArmorSub = 2
            else
                myArmorSub = 1
            end

            if subClassID ~= myArmorSub then
                return true
            end
        end
    end

    return false
end

-- Profession tools that are weapons too: sold, they take the profession with
-- them. The tools that are not gear (enchanting rods, Philosopher's Stone,
-- Gyromatic Micro-Adjustor) never reach Clean-up.
local CLEANUP_PROTECTED_TOOLS = {
    [2901]  = true, -- Mining Pick
    [5956]  = true, -- Blacksmith Hammer
    [6219]  = true, -- Arclight Spanner
    [7005]  = true, -- Skinning Knife
    [12709] = true, -- Pip's Skinner (Increased Skinning +10)
}

-- Weapons that are not gear to Clean-up, whatever they score: profession
-- tools, fishing poles (weapon subclass 20), and quest items (class 12, a
-- quest objective, or an item that starts a quest).
local function IsProtectedFromCleanUp(link, itemID, bagID, slotID)
    if itemID and CLEANUP_PROTECTED_TOOLS[itemID] then return true end
    local getInstant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    if getInstant then
        local _, _, _, _, _, classID, subClassID = getInstant(link)
        if classID == 12 then return true end
        if classID == 2 and subClassID == 20 then return true end
    end
    if C_Container and C_Container.GetContainerItemQuestInfo then
        local ok, info = pcall(C_Container.GetContainerItemQuestInfo, bagID, slotID)
        if ok and type(info) == "table" and (info.isQuestItem or info.questID) then
            return true
        end
    end
    return false
end

-- Protect exact bag slots when the game can locate the saved item.
local function GetEquipmentSetProtection()
    local setItemIDs, setBagSlots = {}, {}

    if C_EquipmentSet and C_EquipmentSet.GetEquipmentSetIDs then
        local ok, setIDs = pcall(C_EquipmentSet.GetEquipmentSetIDs)
        if ok and type(setIDs) == "table" then
            for _, setID in ipairs(setIDs) do
                local itemIDs, locations = GSI_CompareEngine:GetEquipmentSetItems(setID)
                if not itemIDs then return nil end
                for equipSlot, id in pairs(itemIDs) do
                    if type(id) == "number" and id > 0 then
                        local link, bag, slot = GSI_CompareEngine:GetEquipmentSetItemLink(locations[equipSlot], id)
                        if not link then
                            setItemIDs[id] = true
                        elseif bag ~= nil then
                            setBagSlots[bag] = setBagSlots[bag] or {}
                            setBagSlots[bag][slot] = true
                        end
                    end
                end
            end
            return setItemIDs, setBagSlots
        end
    end

    if GetNumEquipmentSets and GetEquipmentSetInfo then
        local ok, numSets = pcall(GetNumEquipmentSets)
        if ok and numSets then
            for i = 1, numSets do
                local ok2, name = pcall(GetEquipmentSetInfo, i)
                if ok2 and name and GetEquipmentSetItemIDs then
                    local ok3, ids = pcall(GetEquipmentSetItemIDs, name)
                    if ok3 and ids then
                        for _, id in pairs(ids) do
                            if id and type(id) == "number" and id > 0 then
                                setItemIDs[id] = true
                            end
                        end
                    end
                end
            end
        end
    end

    return setItemIDs, setBagSlots
end

local function GetCleanUpComparisons(playerClass, activeSpec)
    local weights = GSI_StatWeights
    local specs = { [activeSpec] = true }
    local numSpecs = playerClass == "DRUID" and 4 or 3
    local numGroups = weights:GetNumTalentGroups()
    if numGroups > 1 then
        local current, fromTalents = weights:DetectCurrentSpec()
        local alternate = GSI_UI:GetDualSpecTarget()
        if fromTalents and alternate then
            specs[current] = true
            specs[alternate] = true
        else
            -- Talent data can arrive after login or a spec switch.
            for spec = 1, numSpecs do specs[spec] = true end
        end
        for spec = 1, numSpecs do
            local bound = GSI_UI:GetSpecTalentGroup(spec)
            if bound and bound <= numGroups then specs[spec] = true end
        end
    end
    -- Both Feral roles use the same talent tree.
    if playerClass == "DRUID" and (specs[2] or specs[3]) then
        specs[2], specs[3] = true, true
    end

    local comparisons = {}
    for spec = 1, numSpecs do
        local mode = weights:ResolveActiveMode(playerClass, spec)
        local hasModeSet = false
        for _, set in ipairs(GSI_UI:GetCompareSetsForProfile(spec, mode)) do
            local setMode = weights:ResolveActiveMode(playerClass, spec, set.mode)
            hasModeSet = hasModeSet or setMode == mode
            local setup, score, complete = GSI_CompareEngine:GetSetSetup(set.name, spec, setMode)
            comparisons[#comparisons + 1] = {
                spec = spec, mode = setMode, setup = setup, score = score,
                incomplete = not setup or not complete,
            }
        end
        if spec == activeSpec or (specs[spec] and not hasModeSet) then
            comparisons[#comparisons + 1] = { spec = spec, mode = mode }
        end
    end
    return comparisons
end

local function IsWorseForCleanUp(link, comparisons, threshold, anyArmorType)
    for _, baseline in ipairs(comparisons) do
        if baseline.incomplete then return false end
        local _, _, _, delta, _, slot, _, _, complete = GSI_CompareEngine:Compare(
            link, baseline.setup, baseline.score, baseline.spec, baseline.mode, anyArmorType)
        if not complete or not slot or not delta or not (delta < 0 and -delta >= threshold) then
            return false
        end
    end
    return true
end

local function ScanBagsForJunk(target)
    local threshold = (GearSetImproverDB and GearSetImproverDB.junkThreshold) or (GSI_Config and GSI_Config.JunkThreshold) or 5
    local includeOtherArmor = (GearSetImproverDB and GearSetImproverDB.junkIncludeOtherArmor) or false
    local includeWhiteGear = true
    if GearSetImproverDB and GearSetImproverDB.junkIncludeWhiteGear ~= nil then
        includeWhiteGear = GearSetImproverDB.junkIncludeWhiteGear
    elseif GSI_Config and GSI_Config.JunkIncludeWhiteGear ~= nil then
        includeWhiteGear = GSI_Config.JunkIncludeWhiteGear
    end
    local includeUnusableGear = true
    if GearSetImproverDB and GearSetImproverDB.junkIncludeUnusableGear ~= nil then
        includeUnusableGear = GearSetImproverDB.junkIncludeUnusableGear
    elseif GSI_Config and GSI_Config.JunkIncludeUnusableGear ~= nil then
        includeUnusableGear = GSI_Config.JunkIncludeUnusableGear
    end
    local minQuality = includeWhiteGear and 1 or 2
    local junkItems = {}
    local equipSetItems, equipSetBagSlots = GetEquipmentSetProtection()
    if not equipSetItems then return junkItems end
    local playerClass = UnitClass and (GSI_ClassicData and GSI_ClassicData.GetPlayerClass and GSI_ClassicData:GetPlayerClass()) or select(2, UnitClass("player"))
    local activeSpec = (GSI_StatWeights and GSI_StatWeights.GetActiveSpecIndex and GSI_StatWeights:GetActiveSpecIndex()) or 1
    local isShieldTank = (playerClass == "WARRIOR" and activeSpec == 3) or (playerClass == "PALADIN" and activeSpec == 2)
    local isFeralDruid = (playerClass == "DRUID" and (activeSpec == 2 or activeSpec == 3))

    local comparisons
    local function IsWorseForAllProfiles(link, anyArmorType)
        comparisons = comparisons or GetCleanUpComparisons(playerClass, activeSpec)
        return IsWorseForCleanUp(link, comparisons, threshold, anyArmorType)
    end

    local firstBag = target and target.bagID or 0
    local lastBag = target and target.bagID or NUM_BAG_SLOTS or 5
    for bagID = firstBag, lastBag do
        local protectedSlots = equipSetBagSlots[bagID]
        local firstSlot = target and target.slotID or 1
        local lastSlot = target and target.slotID or SafeGetNumBagSlots(bagID)
        for slotID = firstSlot, lastSlot do
            local link = SafeGetBagItemLink(bagID, slotID)
            if link and (not target or link == target.link) then
                local _, _, quality, ilvl, _, _, _, _, equipLoc, _, sellPrice = GetItemInfo(link)
                if equipLoc and equipLoc ~= "" and equipLoc ~= "INVTYPE_NON_EQUIP"
                    and equipLoc ~= "INVTYPE_BODY" and equipLoc ~= "INVTYPE_TABARD" and equipLoc ~= "INVTYPE_BAG"
                    and quality and quality >= minQuality then
                    if quality >= 2 or (sellPrice and sellPrice > 0) then
                        local slots = JUNK_EQUIPLOC[equipLoc]
                        if equipLoc == "INVTYPE_WEAPON" and ((GSI_ClassicData and GSI_ClassicData.CanDualWield and not GSI_ClassicData:CanDualWield()) or isShieldTank) then
                            slots = { INVSLOT_MAINHAND }
                        end
                        if slots then
                            -- 1. Tier set protection
                            local isTierSet = GSI_SetBonus and GSI_SetBonus:GetSetNameFromLink(link)

                            -- 2. Equipment set protection (WoW Gearsets)
                            local itemID = tonumber(link:match("item:(%d+)"))
                            local isInEquipmentSet = (protectedSlots and protectedSlots[slotID])
                                or (itemID and equipSetItems[itemID])

                            -- 3. Locked / ignored items
                            local itemKey = GSI_UI and GSI_UI.GetItemKey and GSI_UI:GetItemKey(link)
                            local isLocked = false
                            if itemID and GearSetImproverDB and GearSetImproverDB.lockedCleanUpItems and GearSetImproverDB.lockedCleanUpItems[itemID] then
                                isLocked = true
                            end
                            if itemKey and GearSetImproverDB and GearSetImproverDB.ignoredItems and GearSetImproverDB.ignoredItems[itemKey] then
                                isLocked = true
                            end

                            -- 4. Profession tools, fishing poles, quest items
                            local isProtected = IsProtectedFromCleanUp(link, itemID, bagID, slotID)

                            if not isTierSet and not isInEquipmentSet and not isLocked and not isProtected then
                                local isUnusable, unusableType = IsItemUnusableForPlayer(link, bagID, slotID)
                                if isUnusable then
                                    if includeUnusableGear then
                                        local bestEquipped = 0
                                        for _, sid in ipairs(slots) do
                                            local eq = GetEquippedScore(sid)
                                            if eq > bestEquipped then bestEquipped = eq end
                                        end
                                        local delta = (bestEquipped > 0 and bestEquipped) or (ilvl and ilvl > 0 and ilvl) or 1
                                        table.insert(junkItems, {
                                            link         = link,
                                            ilvl         = ilvl or 0,
                                            score        = 0,
                                            delta        = delta,
                                            bagID        = bagID,
                                            slotID       = slotID,
                                            quality      = quality,
                                            isUnusable   = true,
                                            unusableType = unusableType or "Unusable",
                                        })
                                    end
                                else
                                    local otherArmor = IsOtherArmorClass(link)
                                    if otherArmor then
                                        if includeOtherArmor and IsWorseForAllProfiles(link, true) then
                                            local bestEquipped = 0
                                            for _, sid in ipairs(slots) do
                                                local eq = GetEquippedScore(sid)
                                                if eq > bestEquipped then bestEquipped = eq end
                                            end
                                            local delta = (bestEquipped > 0 and bestEquipped) or (ilvl and ilvl > 0 and ilvl) or 1
                                            table.insert(junkItems, {
                                                link         = link,
                                                ilvl         = ilvl or 0,
                                                score        = 0,
                                                delta        = delta,
                                                bagID        = bagID,
                                                slotID       = slotID,
                                                quality      = quality,
                                                isOtherArmor = true,
                                            })
                                        end
                                    else
                                        -- Multi-slot comparison: evaluate against each target slot using its slot-specific weight
                                        -- Protect off-spec 2H/DW/Holdable items in Shield-Tank specs (and Holdables in Feral) from Clean-up
                                        local skipOffspecWeapon = (isShieldTank and (equipLoc == "INVTYPE_2HWEAPON" or equipLoc == "INVTYPE_WEAPONOFFHAND" or equipLoc == "INVTYPE_HOLDABLE"))
                                            or (isFeralDruid and equipLoc == "INVTYPE_HOLDABLE")
                                        if not skipOffspecWeapon then
                                            local minDelta = nil
                                            local matchedCandScore = 0
                                            local allSlotsEquipped = true
                                            for _, sid in ipairs(slots) do
                                                local eq = GetEquippedScore(sid)
                                                if eq <= 0 then
                                                    allSlotsEquipped = false
                                                    break
                                                end
                                                local candScore = GSI_ItemScore:Calculate(link, nil, nil, nil, sid)
                                                if candScore == nil then
                                                    allSlotsEquipped = false
                                                    break
                                                end
                                                local slotDelta = eq - candScore
                                                if minDelta == nil or slotDelta < minDelta then
                                                    minDelta = slotDelta
                                                    matchedCandScore = candScore
                                                end
                                            end
                                            if allSlotsEquipped and minDelta and minDelta >= threshold
                                                and IsWorseForAllProfiles(link) then
                                                table.insert(junkItems, {
                                                    link    = link,
                                                    ilvl    = ilvl or 0,
                                                    score   = matchedCandScore,
                                                    delta   = minDelta,
                                                    bagID   = bagID,
                                                    slotID  = slotID,
                                                    quality = quality,
                                                })
                                            end
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    -- equal deltas keep the bags' order: table.sort is not stable, and the list is made again on every scan
    table.sort(junkItems, function(a, b)
        if a.delta ~= b.delta then return a.delta > b.delta end
        if a.bagID ~= b.bagID then return a.bagID < b.bagID end
        return a.slotID < b.slotID
    end)
    return junkItems
end
function GSI_UI:ScanBagsForJunk()
    return ScanBagsForJunk()
end

local function IsStillCleanUpItem(item)
    return item and #ScanBagsForJunk(item) > 0
end

function GSI_UI:SellCleanUpItem(item)
    if not (MerchantFrame and MerchantFrame:IsShown()) or not IsStillCleanUpItem(item) then
        return false
    end
    local sellPrice = select(11, GetItemInfo(item.link))
    if not sellPrice or sellPrice <= 0 then return false end
    SafeUseBagItem(item.bagID, item.slotID)
    return true
end

local function IsSellSkipDisenchantableEnabled()
    if GearSetImproverDB and GearSetImproverDB.sellSkipDisenchantable ~= nil then
        return GearSetImproverDB.sellSkipDisenchantable == true
    end
    if GSI_Config and GSI_Config.SellSkipDisenchantable ~= nil then
        return GSI_Config.SellSkipDisenchantable == true
    end
    return true
end

local function ShouldKeepForDisenchant(item)
    if not IsSellSkipDisenchantableEnabled() then return false end
    if not HasDisenchantSpell() then return false end
    if not item or not item.quality or item.quality < 2 or item.isWhiteGear then return false end
    if GSI_UI.IsBagItemDisenchantable and not GSI_UI.IsBagItemDisenchantable(item.bagID, item.slotID) then
        return false
    end
    if GSI_UI.ShouldWarnBeforeDisenchant and GSI_UI.ShouldWarnBeforeDisenchant(item) then
        return false
    end
    return true
end

function GSI_UI:ExecuteSellAll(forceAll)
    local items = ScanBagsForJunk()
    if #items == 0 then return end
    if not (MerchantFrame and MerchantFrame:IsShown()) then
        print(L["|cffff4444GSI:|r Please open a merchant first!"])
        return
    end
    local sellAll = forceAll or (IsShiftKeyDown and IsShiftKeyDown())
    local queue = {}
    local skippedDE = 0
    for _, item in ipairs(items) do
        if not sellAll and ShouldKeepForDisenchant(item) then
            skippedDE = skippedDE + 1
        else
            table.insert(queue, item)
        end
    end
    if #queue == 0 then
        print(string.format(L["|cffffcc00GSI:|r 0 item(s) sold (%d kept for disenchanting). Hold Shift to sell all."], skippedDE))
        return
    end
    local soldCount = 0
    local function SellNext()
        if #queue == 0 then
            if skippedDE > 0 then
                print(string.format(L["|cffffcc00GSI:|r %d item(s) sold to merchant (%d kept for disenchanting)."], soldCount, skippedDE))
            else
                print(string.format(L["|cffffcc00GSI:|r %d item(s) sold to merchant."], soldCount))
            end
            if GSI_UI.activeTab == "JUNK" and GSI_UI.mainFrame then
                local frame = GSI_UI.mainFrame.tabFrames and GSI_UI.mainFrame.tabFrames["JUNK"]
                if frame then GSI_UI:UpdateJunkList(frame) end
            end
            if GSI_UI.UpdateMerchantPanel then
                GSI_UI:UpdateMerchantPanel()
            end
            return
        end
        if not (MerchantFrame and MerchantFrame:IsShown()) then
            print(string.format(L["|cffffcc00GSI:|r Selling stopped (merchant closed). %d sold."], soldCount))
            return
        end
        local item = table.remove(queue, 1)
        if GSI_UI:SellCleanUpItem(item) then
            soldCount = soldCount + 1
        end
        C_Timer.After(0.08, SellNext)
    end
    SellNext()
end

-- Sell All asks in a dialog of the addon's own, never in a Blizzard StaticPopup. On WoW Forever's
-- gamepad interface every StaticPopup joins the controller's binding stack: the handlers of
-- PopupOpened and PopupClosed (Blizzard_StaticPopup/StaticPopupGamepad.lua) run in the context of
-- the code that opens or closes the popup, and a popup's OnAccept is that code. For an addon's popup
-- the stack and its "only core bindings active" state are then written in the addon's name, and the
-- next secure change of the stack (opening a radial menu) reads them and has the client refuse the
-- gamepad action bar's SetPreferredGamepadInteractTarget, blaming GearSetImprover.
local SELL_CONFIRM_WIDTH = 400
local SELL_CONFIRM_PAD = 16

local function LayOutSellConfirm(f)
    local inner = SELL_CONFIRM_WIDTH - 2 * SELL_CONFIRM_PAD
    f._title:SetWidth(inner)
    f._text:SetWidth(inner)
    local textHeight = (f._text.GetStringHeight and f._text:GetStringHeight()) or 0
    local titleHeight = (f._title.GetStringHeight and f._title:GetStringHeight()) or 0
    -- top padding, title, gap, text, gap above the buttons, buttons, bottom padding
    f:SetHeight(math.max(130, 14 + titleHeight + 10 + textHeight + 18 + 26 + 14))
end

function GSI_UI:ConfirmSellAll()
    if not (MerchantFrame and MerchantFrame:IsShown()) then return end
    local shiftHeld = (IsShiftKeyDown and IsShiftKeyDown()) and true or false

    local f = self.sellAllConfirm
    if not f then
        f = CreateFrame("Frame", "GSI_SellAllConfirm", UIParent, _BACKDROP_TEMPLATE)
        f:SetWidth(SELL_CONFIRM_WIDTH)
        f:SetPoint("CENTER", 0, 120)
        f:SetFrameStrata("FULLSCREEN_DIALOG")
        f:SetFrameLevel(560)
        f:SetClampedToScreen(true)
        f:EnableMouse(true)
        f:SetMovable(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", f.StopMovingOrSizing)
        _SkinFrame(f, "dialog", true)

        local title = GSI_UI:CreateText(f, "TITLE", L["Sell All"])
        title:SetPoint("TOPLEFT", SELL_CONFIRM_PAD, -14)
        title:SetJustifyH("LEFT")
        f._title = title

        local text = GSI_UI:CreateText(f, "BODY", L["Are you sure you want to sell all listed obsolete gear items to the merchant?\n\n|cff88ff88Note:|r Equipment sets and locked items are safe and will not be sold."])
        text:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -10)
        text:SetJustifyH("LEFT")
        if text.SetWordWrap then text:SetWordWrap(true) end
        f._text = text

        local cancelBtn = CreateFrame("Button", nil, f, _BACKDROP_TEMPLATE)
        cancelBtn:SetSize(110, 26)
        cancelBtn:SetPoint("BOTTOMRIGHT", -SELL_CONFIRM_PAD, 14)
        cancelBtn:SetText(L["Cancel"])
        _SkinButton(cancelBtn, false)
        cancelBtn:SetScript("OnClick", function() f:Hide() end)

        local sellBtn = CreateFrame("Button", nil, f, _BACKDROP_TEMPLATE)
        sellBtn:SetSize(170, 26)
        sellBtn:SetPoint("RIGHT", cancelBtn, "LEFT", -8, 0)
        sellBtn:SetText(L["Sell Obsolete Gear"])
        _SkinButton(sellBtn, nil, "PRIMARY")
        sellBtn:SetScript("OnClick", function()
            f:Hide()
            GSI_UI:ExecuteSellAll(f._forceSellAll)
        end)

        -- Without the merchant there is nothing left to confirm
        f:RegisterEvent("MERCHANT_CLOSED")
        f:SetScript("OnEvent", function(selfF) selfF:Hide() end)

        f:Hide()
        if self.RegisterModalForEscape then self:RegisterModalForEscape(f) end
        self.sellAllConfirm = f
    end

    f._forceSellAll = shiftHeld
    LayOutSellConfirm(f)
    f:Show()
    if f.Raise then f:Raise() end
end

GSI_UI.HasDisenchantSpell = HasDisenchantSpell

local _sessionSkippedDE = {}
local _sessionApprovedDE = {}
local _lastDEBusyTime = 0

local GOLD_ICON = "|TInterface\\MoneyFrame\\UI-GoldIcon:12:12:0:0|t"
local SILVER_ICON = "|TInterface\\MoneyFrame\\UI-SilverIcon:12:12:0:0|t"
local COPPER_ICON = "|TInterface\\MoneyFrame\\UI-CopperIcon:12:12:0:0|t"

local function FormatCopperMoney(copper)
    if type(copper) ~= "number" or copper ~= copper then
        return "0 " .. COPPER_ICON
    end
    copper = math.floor(copper + 0.5)
    if copper <= 0 then
        return "0 " .. COPPER_ICON
    end
    local SDT = _G.SimpleDisenchantTooltip
    if SDT and SDT.Pricing and SDT.Pricing.FormatMoney then
        local ok, formatted = pcall(SDT.Pricing.FormatMoney, SDT.Pricing, copper)
        if ok and type(formatted) == "string" and formatted ~= "" then
            return formatted
        end
    end
    local gold = math.floor(copper / 10000)
    local silver = math.floor((copper % 10000) / 100)
    local copperPart = copper % 100
    local parts = {}
    if gold > 0 then
        parts[#parts + 1] = tostring(gold) .. " " .. GOLD_ICON
    end
    if silver > 0 then
        local sTxt = (gold > 0) and string.format("%02d", silver) or tostring(silver)
        parts[#parts + 1] = sTxt .. " " .. SILVER_ICON
    end
    if copperPart > 0 or #parts == 0 then
        local cTxt = (gold > 0 or silver > 0) and string.format("%02d", copperPart) or tostring(copperPart)
        parts[#parts + 1] = cTxt .. " " .. COPPER_ICON
    end
    return table.concat(parts, " ")
end

local function IsBagItemSoulbound(bagID, slotID, link)
    if bagID ~= nil and slotID ~= nil then
        if C_Container and C_Container.GetContainerItemInfo then
            local ok, info = pcall(C_Container.GetContainerItemInfo, bagID, slotID)
            if ok and type(info) == "table" and info.isBound ~= nil then
                return info.isBound == true
            end
        end
        if ItemLocation and ItemLocation.CreateFromBagAndSlot and C_Item and C_Item.IsBound then
            local okLoc, loc = pcall(ItemLocation.CreateFromBagAndSlot, ItemLocation, bagID, slotID)
            if okLoc and loc then
                local okBound, isBound = pcall(C_Item.IsBound, loc)
                if okBound and isBound ~= nil then
                    return isBound == true
                end
            end
        end
        if C_TooltipInfo and C_TooltipInfo.GetBagItem then
            local okTip, data = pcall(C_TooltipInfo.GetBagItem, bagID, slotID)
            if okTip and data and data.lines then
                for _, line in ipairs(data.lines) do
                    local left = line.leftText
                    if left then
                        if (ITEM_SOULBOUND and left == ITEM_SOULBOUND)
                           or (ITEM_ACCOUNTBOUND and left == ITEM_ACCOUNTBOUND)
                           or (ITEM_BNETACCOUNTBOUND and left == ITEM_BNETACCOUNTBOUND)
                           or (ITEM_BIND_QUEST and left == ITEM_BIND_QUEST)
                           or left == "Soulbound"
                           or left == "Seelengebunden" then
                            return true
                        end
                    end
                end
            end
        end
    end
    if link then
        local bindType = select(14, GetItemInfo(link))
        if bindType == 1 then -- LE_ITEM_BIND_ON_ACQUIRE
            return true
        end
    end
    return false
end

local function GetExternalAuctionPrice(itemID, itemLink)
    if type(itemID) ~= "number" then return nil end

    -- 1. TradeSkillMaster (TSM_API)
    local tsm = _G.TSM_API
    if type(tsm) == "table" and type(tsm.GetCustomPriceValue) == "function" then
        local itemString = "i:" .. tostring(itemID)
        if itemLink and type(tsm.ToItemString) == "function" then
            local okLink, converted = pcall(tsm.ToItemString, itemLink)
            if okLink and type(converted) == "string" and converted ~= "" then
                itemString = converted
            end
        end
        local SDT = _G.SimpleDisenchantTooltip
        local primarySource = (SDT and SDT.Config and SDT.Config.TSM_PRICE_SOURCE) or "DBMarket"
        local ok, price = pcall(tsm.GetCustomPriceValue, primarySource, itemString)
        if ok and type(price) == "number" and price > 0 then
            return price
        end
        if primarySource ~= "DBMinBuyout" then
            local ok2, price2 = pcall(tsm.GetCustomPriceValue, "DBMinBuyout", itemString)
            if ok2 and type(price2) == "number" and price2 > 0 then
                return price2
            end
        end
    end

    -- 2. Auctionizer (AuctionizerApi) - supports itemLink with random suffixes
    local aucApi = _G.AuctionizerApi
    if type(aucApi) == "table" and type(aucApi.GetPrice) == "function" then
        if itemLink then
            local ok, price = pcall(aucApi.GetPrice, aucApi, itemLink)
            if ok and type(price) == "number" and price > 0 then
                return price
            end
        end
        local ok, price = pcall(aucApi.GetPrice, aucApi, itemID)
        if ok and type(price) == "number" and price > 0 then
            return price
        end
    end

    -- 3. Auctionator (Auctionator.API.v1)
    local ator = _G.Auctionator and _G.Auctionator.API and _G.Auctionator.API.v1
    if type(ator) == "table" then
        if itemLink and type(ator.GetAuctionPriceByItemLink) == "function" then
            local ok, price = pcall(ator.GetAuctionPriceByItemLink, "GearSetImprover", itemLink)
            if ok and type(price) == "number" and price > 0 then
                return price
            end
        end
        if type(ator.GetAuctionPriceByItemID) == "function" then
            local ok, price = pcall(ator.GetAuctionPriceByItemID, "GearSetImprover", itemID)
            if ok and type(price) == "number" and price > 0 then
                return price
            end
        end
    end

    -- 4. Blackthornes_TS (BlackthornesTS / BlackthornesTS_API)
    local bts = _G.BlackthornesTS
    if type(bts) == "table" and type(bts.Prices) == "table" and type(bts.Prices.GetValue) == "function" then
        local ok, price = pcall(bts.Prices.GetValue, bts.Prices, itemID, "market", itemLink)
        if ok and type(price) == "number" and price > 0 then
            return math.floor(price + 0.5)
        end
    end
    local btsApi = _G.BlackthornesTS_API
    if type(btsApi) == "table" and type(btsApi.GetPrice) == "function" then
        if itemLink then
            local ok, price = pcall(btsApi.GetPrice, itemLink)
            if ok and type(price) == "number" and price > 0 then
                return price
            end
        end
        local ok, price = pcall(btsApi.GetPrice, itemID)
        if ok and type(price) == "number" and price > 0 then
            return price
        end
    end

    return nil
end

local _vendorPriceMemo = {}
local function GetReliableVendorPrice(itemID, link)
    if type(itemID) == "number" and _vendorPriceMemo[itemID] ~= nil then
        return _vendorPriceMemo[itemID] or 0
    end
    local bts = _G.BlackthornesTS
    if type(bts) == "table" and type(bts.Util) == "table" and type(bts.Util.GetVendorSellPrice) == "function" and itemID then
        local ok, price = pcall(bts.Util.GetVendorSellPrice, itemID)
        if ok and type(price) == "number" and price > 0 then
            _vendorPriceMemo[itemID] = price
            return price
        end
    end
    if itemID and C_TooltipInfo and C_TooltipInfo.GetItemByID then
        local okTip, data = pcall(C_TooltipInfo.GetItemByID, itemID)
        if okTip and type(data) == "table" and type(data.lines) == "table" then
            local sellType = (Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.SellPrice) or 11
            for _, line in ipairs(data.lines) do
                if type(line) == "table" then
                    local price, kind = line.price, line.type
                    if type(line.args) == "table" then
                        for _, arg in ipairs(line.args) do
                            if type(arg) == "table" then
                                if arg.field == "type" and kind == nil then kind = arg.intVal end
                                if arg.field == "price" and price == nil then price = arg.intVal end
                            end
                        end
                    end
                    if kind == sellType and type(price) == "number" and price > 0 then
                        _vendorPriceMemo[itemID] = price
                        return price
                    end
                end
            end
        end
    end
    local sellPrice = link and select(11, GetItemInfo(link))
    if type(sellPrice) == "number" and sellPrice > 0 then
        if itemID then _vendorPriceMemo[itemID] = sellPrice end
        return sellPrice
    end
    return 0
end

local function GetMaterialUnitPrice(matItemID)
    if type(matItemID) ~= "number" then return nil end
    local SDT = _G.SimpleDisenchantTooltip
    if SDT and SDT.Pricing and type(SDT.Pricing.GetUnitPrice) == "function" then
        local ok, price = pcall(SDT.Pricing.GetUnitPrice, SDT.Pricing, matItemID)
        if ok and type(price) == "number" and price > 0 then
            return price
        end
    end
    return GetExternalAuctionPrice(matItemID, nil)
end

function GSI_UI:EvaluateDisenchantValue(link, bagID, slotID)
    local itemID = tonumber(type(link) == "string" and link:match("item:(%d+)"))
    if not itemID then return nil end

    local _, _, quality, ilvl, _, itemType, _, _, equipLoc, _, sellPrice, classID = GetItemInfo(link)
    if (not classID or not equipLoc) and GetItemInfoInstant then
        local _, _, _, eLoc, _, cID = GetItemInfoInstant(link)
        equipLoc = equipLoc or eLoc
        classID = classID or cID
    end
    local vendorPrice = GetReliableVendorPrice(itemID, link)
    if vendorPrice <= 0 and type(sellPrice) == "number" and sellPrice > 0 then
        vendorPrice = sellPrice
    end
    local isBound = IsBagItemSoulbound(bagID, slotID, link)
    local rawAhPrice = GetExternalAuctionPrice(itemID, link)
    local checkBoundAH = (GearSetImproverDB and GearSetImproverDB.deWarnSoulboundAH == true) or false
    local effectiveAhPrice = (rawAhPrice and rawAhPrice > 0 and (not isBound or checkBoundAH)) and rawAhPrice or nil

    local SDT = _G.SimpleDisenchantTooltip
    local hasSDT = (type(SDT) == "table" and type(SDT.Materials) == "table")
    local deValue = nil

    if hasSDT then
        local notDE = SDT.Materials.IsNotDisenchantable and SDT.Materials:IsNotDisenchantable(itemID)
        local isMat = SDT.Materials.IsTracked and SDT.Materials:IsTracked(itemID)
        if not notDE and not isMat then
            local outcomes = SDT.Materials.GetOutcomesForItem and SDT.Materials:GetOutcomesForItem(itemID)
            if (not outcomes or #outcomes == 0) and quality and ilvl and SDT.Materials.GetOutcomesForStats then
                local qKey = SDT.Materials.QualityKey and SDT.Materials:QualityKey(quality)
                local tKey = SDT.Materials.ClassifyItemType and (
                    SDT.Materials:ClassifyItemType(classID, equipLoc)
                    or SDT.Materials:ClassifyItemType(itemType, equipLoc)
                )
                if qKey and tKey then
                    outcomes = SDT.Materials:GetOutcomesForStats(qKey, tKey, ilvl)
                end
            end
            if type(outcomes) == "table" and #outcomes > 0 then
                -- Primary: Simple Disenchant Tooltip's MostLikelyOutcome EV
                local best = nil
                if SDT.Pricing and type(SDT.Pricing.MostLikelyOutcome) == "function" then
                    best = SDT.Pricing:MostLikelyOutcome(outcomes)
                else
                    local bestChance = -1
                    for i = 1, #outcomes do
                        local o = outcomes[i]
                        if o and (o.chance or -1) > bestChance then
                            best = o
                            bestChance = o.chance or -1
                        end
                    end
                end
                if best then
                    local uPrice = GetMaterialUnitPrice(best.id)
                    if type(uPrice) == "number" and uPrice > 0 then
                        local minQ = best.min or 1
                        local maxQ = best.max or minQ
                        local avgQ = (minQ + maxQ) / 2
                        local chance = best.chance or 0
                        deValue = (chance / 100) * avgQ * uPrice
                    end
                end
                -- Fallback: weighted sum over any priced outcomes if most likely material has no price
                if not deValue then
                    local total = 0
                    local pricedAny = false
                    for i = 1, #outcomes do
                        local o = outcomes[i]
                        if o and o.id then
                            local uPrice = GetMaterialUnitPrice(o.id)
                            if type(uPrice) == "number" and uPrice > 0 then
                                local minQ = o.min or 1
                                local maxQ = o.max or minQ
                                total = total + ((o.chance or 0) / 100) * ((minQ + maxQ) / 2) * uPrice
                                pricedAny = true
                            end
                        end
                    end
                    if pricedAny and total > 0 then
                        deValue = total
                    end
                end
            end
        end
    end

    local warnVendor = (deValue ~= nil and deValue > 0 and vendorPrice > 0 and deValue < vendorPrice)
    local warnAH = (deValue ~= nil and deValue > 0 and effectiveAhPrice ~= nil and effectiveAhPrice > 0 and deValue < effectiveAhPrice)
    local isWarning = warnVendor or warnAH
    local bestAltValue = math.max(warnVendor and vendorPrice or 0, warnAH and effectiveAhPrice or 0)
    local bestAltSource = (warnVendor and warnAH and "BOTH") or (warnAH and "AH") or (warnVendor and "VENDOR") or nil
    local lossCopper = isWarning and math.max(0, bestAltValue - deValue) or 0

    return {
        itemID           = itemID,
        link             = link,
        bagID            = bagID,
        slotID           = slotID,
        hasSDT           = hasSDT,
        deValue          = deValue,
        vendorPrice      = vendorPrice,
        rawAhPrice       = rawAhPrice,
        effectiveAhPrice = effectiveAhPrice,
        isBound          = isBound,
        warnVendor       = warnVendor,
        warnAH           = warnAH,
        isWarning        = isWarning,
        bestAltValue     = bestAltValue,
        bestAltSource    = bestAltSource,
        lossCopper       = lossCopper,
    }
end

local function ShouldWarnBeforeDisenchant(item)
    if not item or not item.link then return false, nil end
    if GearSetImproverDB and GearSetImproverDB.deValueWarning == false then
        return false, nil
    end
    if _sessionApprovedDE[item.link] then
        return false, nil
    end
    local eval = GSI_UI:EvaluateDisenchantValue(item.link, item.bagID, item.slotID)
    if eval and eval.isWarning then
        return true, eval
    end
    return false, eval
end

GSI_UI.FormatCopperMoney = FormatCopperMoney
GSI_UI.ShouldWarnBeforeDisenchant = ShouldWarnBeforeDisenchant

local function IsDisenchantCursorActive()
    return (SpellIsTargeting and SpellIsTargeting()) and (IsCurrentSpell and IsCurrentSpell(13262)) and true or false
end

local function SyncBagGuardPosition(guard, owner)
    if not guard or not owner or not owner.GetLeft then return false end
    local left, bottom = owner:GetLeft(), owner:GetBottom()
    local w, h = owner:GetWidth(), owner:GetHeight()
    if not left or not bottom or not w or not h or w <= 0 or h <= 0 then
        return false
    end
    local parentScale = (UIParent and UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()) or 1
    local ownerScale = (owner.GetEffectiveScale and owner:GetEffectiveScale()) or 1
    local scale = ownerScale / parentScale
    guard:ClearAllPoints()
    guard:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", left * scale, bottom * scale)
    guard:SetSize(w * scale, h * scale)
    return true
end

function GSI_UI:ArmBagDisenchantGuard(owner, item, eval)
    if InCombatLockdown and InCombatLockdown() then return end
    if not IsDisenchantCursorActive() then return end
    if not owner or type(owner) ~= "table" or not owner.IsVisible or not owner:IsVisible() or not owner.GetLeft then
        return
    end
    if owner == self.deWarningModal or (owner.GetName and owner:GetName() == "GSI_BagDisenchantGuard")
       or owner == _G["GSI_CleanUpDisenchantBtn"] or owner == _G["GSI_MerchantDisenchantBtn"]
       or owner._targetItem ~= nil then
        return
    end

    local guard = self._bagDisenchantGuard
    if not guard then
        guard = CreateFrame("Button", "GSI_BagDisenchantGuard", UIParent)
        guard:SetFrameStrata("TOOLTIP")
        guard:SetFrameLevel(100)
        guard:EnableMouse(true)
        guard:RegisterForClicks("AnyUp")
        guard:Hide()

        local bg = guard:CreateTexture(nil, "OVERLAY")
        bg:SetAllPoints()
        bg:SetColorTexture(1, 0.2, 0.1, 0.18)

        local function Edge(p1, p2, w, h)
            local t = guard:CreateTexture(nil, "OVERLAY")
            t:SetColorTexture(1, 0.3, 0.2, 0.9)
            t:SetPoint(p1, guard, p1, 0, 0)
            t:SetPoint(p2, guard, p2, 0, 0)
            if w then t:SetWidth(w) end
            if h then t:SetHeight(h) end
        end
        Edge("TOPLEFT", "TOPRIGHT", nil, 2)
        Edge("BOTTOMLEFT", "BOTTOMRIGHT", nil, 2)
        Edge("TOPLEFT", "BOTTOMLEFT", 2, nil)
        Edge("TOPRIGHT", "BOTTOMRIGHT", 2, nil)

        guard:SetScript("OnClick", function(selfGuard)
            if SpellIsTargeting and SpellIsTargeting() and SpellStopTargeting then
                pcall(SpellStopTargeting)
            end
            local targetItem, targetEval = selfGuard._item, selfGuard._eval
            selfGuard:Hide()
            if targetItem and targetEval then
                GSI_UI:ShowDisenchantWarningModal(targetItem, targetEval)
            end
        end)

        guard:SetScript("OnUpdate", function(selfGuard)
            if (InCombatLockdown and InCombatLockdown()) or not IsDisenchantCursorActive()
               or not selfGuard._owner or not selfGuard._owner:IsVisible() then
                selfGuard:Hide()
                return
            end
            if selfGuard.IsMouseOver and not selfGuard:IsMouseOver() and not selfGuard._owner:IsMouseOver() then
                selfGuard:Hide()
                return
            end
            SyncBagGuardPosition(selfGuard, selfGuard._owner)
        end)

        self._bagDisenchantGuard = guard
    end

    guard._owner = owner
    guard._item = item
    guard._eval = eval
    if SyncBagGuardPosition(guard, owner) then
        guard:Show()
    end
end

local function GetDisenchantSpellName()
    if C_Spell and C_Spell.GetSpellName then
        local name = C_Spell.GetSpellName(13262)
        if name and name ~= "" then return name end
    end
    if GetSpellInfo then
        local name = GetSpellInfo(13262)
        if name and name ~= "" then return name end
    end
    return "Disenchant"
end

local function GetDisenchantSpellIcon()
    if C_Spell and C_Spell.GetSpellTexture then
        local tex = C_Spell.GetSpellTexture(13262)
        if tex then return tex end
    end
    if GetSpellTexture then
        local tex = GetSpellTexture(13262)
        if tex then return tex end
    end
    return 132853
end

local function IsBagItemDisenchantable(bagID, slotID)
    if C_TooltipInfo and C_TooltipInfo.GetBagItem then
        local ok, data = pcall(C_TooltipInfo.GetBagItem, bagID, slotID)
        if ok and data and data.lines then
            local notDeText = ITEM_DISENCHANT_NOT_DISENCHANTABLE
            for _, line in ipairs(data.lines) do
                local left = line.leftText
                if left then
                    if notDeText and left == notDeText then
                        return false
                    end
                    if left:find("Cannot be disenchanted") or left:find("Kann nicht entzaubert werden") then
                        return false
                    end
                end
            end
        end
    end
    return true
end

GSI_UI.IsBagItemDisenchantable = IsBagItemDisenchantable

function GSI_UI:GetDisenchantableItems()
    local items = ScanBagsForJunk()
    local preferred = {}
    local warned = {}
    for _, item in ipairs(items) do
        if item.quality and item.quality >= 2 and not item.isWhiteGear then
            if not _sessionSkippedDE[item.link] and IsBagItemDisenchantable(item.bagID, item.slotID) then
                if ShouldWarnBeforeDisenchant(item) then
                    table.insert(warned, item)
                else
                    table.insert(preferred, item)
                end
            end
        end
    end
    for _, item in ipairs(warned) do
        table.insert(preferred, item)
    end
    return preferred
end

local function IsSpellOnCooldown(spellID)
    if C_Spell and C_Spell.GetSpellCooldown then
        local info = C_Spell.GetSpellCooldown(spellID)
        if info and info.startTime and info.duration and info.duration > 0 then
            return true
        end
    elseif GetSpellCooldown then
        local start, duration = GetSpellCooldown(spellID)
        if start and duration and duration > 0 then
            return true
        end
    end
    return false
end

local function ClearDEProxyAttributes(btn)
    if not btn or (InCombatLockdown and InCombatLockdown()) then return end
    btn:SetAttribute("type", nil)
    btn:SetAttribute("spell", nil)
    btn:SetAttribute("target-bag", nil)
    btn:SetAttribute("target-slot", nil)
    btn:SetAttribute("*type1", nil)
    btn:SetAttribute("*spell1", nil)
    btn:SetAttribute("*target-bag1", nil)
    btn:SetAttribute("*target-slot1", nil)
    for i = 1, 5 do
        btn:SetAttribute("type" .. i, nil)
        btn:SetAttribute("spell" .. i, nil)
        btn:SetAttribute("target-bag" .. i, nil)
        btn:SetAttribute("target-slot" .. i, nil)
    end
end

local function SetDEProxyTarget(btn, bagID, slotID)
    btn:SetAttribute("type", "spell")
    btn:SetAttribute("spell", 13262)
    btn:SetAttribute("target-bag", bagID)
    btn:SetAttribute("target-slot", slotID)
    btn:SetAttribute("*type1", "spell")
    btn:SetAttribute("*spell1", 13262)
    btn:SetAttribute("*target-bag1", bagID)
    btn:SetAttribute("*target-slot1", slotID)
    for i = 1, 5 do
        btn:SetAttribute("type" .. i, "spell")
        btn:SetAttribute("spell" .. i, 13262)
        btn:SetAttribute("target-bag" .. i, bagID)
        btn:SetAttribute("target-slot" .. i, slotID)
    end
end

local function DisenchantAction_PreClick(self)
    if InCombatLockdown and InCombatLockdown() then return end
    ClearDEProxyAttributes(self)
    self._activeCandidate = nil

    if not HasDisenchantSpell() then
        print(L["|cffff4444[GSI]|r You do not know Disenchant."])
        return
    end

    if (UnitCastingInfo and UnitCastingInfo("player")) or (UnitChannelInfo and UnitChannelInfo("player")) then
        return
    end
    if IsCurrentSpell and IsCurrentSpell(13262) then
        return
    end
    if LootFrame and LootFrame:IsShown() then
        return
    end
    if (GetTime() - _lastDEBusyTime) < 0.6 then
        return
    end
    if IsSpellOnCooldown(13262) or IsSpellOnCooldown(61304) then
        return
    end
    if GetUnitSpeed and GetUnitSpeed("player") > 0 then
        print(L["|cffffcc00[GSI]|r Stand still to disenchant."])
        return
    end
    if (IsMounted and IsMounted()) or (UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")) then
        return
    end

    if SpellIsTargeting and SpellIsTargeting() and SpellStopTargeting then
        SpellStopTargeting()
    end

    local deItems = GSI_UI:GetDisenchantableItems()
    local item = deItems[1]
    if not item then
        print(L["|cff00ff00[GSI]|r No more disenchantable items in the Clean-up list!"])
        return
    end

    if GSI_UI.deWarningModal and GSI_UI.deWarningModal:IsShown() then
        return
    end

    local currentLink = SafeGetBagItemLink(item.bagID, item.slotID)
    if not currentLink or currentLink ~= item.link then
        return
    end

    local warn, eval = ShouldWarnBeforeDisenchant(item)
    if warn then
        GSI_UI:ShowDisenchantWarningModal(item, eval, true)
        return
    end
    if _sessionApprovedDE[item.link] then
        _sessionApprovedDE[item.link] = nil
    end

    self._activeCandidate = item
    SetDEProxyTarget(self, item.bagID, item.slotID)
    print(string.format(L["|cff00ff00[GSI]|r Disenchanting %s (%d remaining)..."], item.link, #deItems))
end

local function DisenchantAction_PostClick(self)
    local candidate = self._activeCandidate
    self._activeCandidate = nil
    if not (InCombatLockdown and InCombatLockdown()) then
        ClearDEProxyAttributes(self)
    end
    if SpellIsTargeting and SpellIsTargeting() then
        if SpellStopTargeting then SpellStopTargeting() end
        if candidate and candidate.link then
            _sessionSkippedDE[candidate.link] = true
            print(string.format(L["|cffff4444[GSI]|r Could not disenchant %s (skill too low or not disenchantable) — skipping for this session."], candidate.link))
        end
    end
end

function GSI_UI:BindDisenchantActionButton(btn)
    if not btn then return end
    if btn.RegisterForClicks then btn:RegisterForClicks("AnyUp") end
    if btn.SetAttribute then btn:SetAttribute("useOnKeyDown", false) end
    if btn.SetScript then
        btn:SetScript("PreClick", DisenchantAction_PreClick)
        btn:SetScript("PostClick", DisenchantAction_PostClick)
    end
end

local deProxy = _G["GSI_DisenchantProxy"] or CreateFrame("Button", "GSI_DisenchantProxy", UIParent, "SecureActionButtonTemplate")
deProxy:SetSize(1, 1)
deProxy:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -400, 100)
deProxy:SetAlpha(0)
deProxy:EnableMouse(false)
deProxy:Show()
GSI_UI:BindDisenchantActionButton(deProxy)

local deStateFrame = CreateFrame("Frame")
deStateFrame:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
deStateFrame:RegisterEvent("LOOT_OPENED")
deStateFrame:RegisterEvent("LOOT_CLOSED")
deStateFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
pcall(deStateFrame.RegisterEvent, deStateFrame, "PLAYER_REGEN_DISABLED")
pcall(deStateFrame.RegisterEvent, deStateFrame, "BAG_UPDATE_DELAYED")
deStateFrame:SetScript("OnEvent", function(_, event, unit, _, spellID)
    if event == "UNIT_SPELLCAST_SUCCEEDED" then
        if unit == "player" and spellID == 13262 then
            _lastDEBusyTime = GetTime()
            if GSI_UI.deWarningModal and GSI_UI.deWarningModal:IsShown() then
                GSI_UI.deWarningModal:Hide()
            end
        end
    elseif event == "LOOT_OPENED" or event == "LOOT_CLOSED" then
        _lastDEBusyTime = GetTime()
    elseif event == "PLAYER_REGEN_DISABLED" then
        if GSI_UI._bagDisenchantGuard then
            GSI_UI._bagDisenchantGuard:Hide()
        end
        if GSI_UI.deWarningModal then
            if GSI_UI.deWarningModal.confirmBtn then
                ClearDEProxyAttributes(GSI_UI.deWarningModal.confirmBtn)
            end
            GSI_UI.deWarningModal:Hide()
        end
    elseif event == "BAG_UPDATE_DELAYED" then
        local modal = GSI_UI.deWarningModal
        if modal and modal:IsShown() and not (InCombatLockdown and InCombatLockdown()) then
            local cur = SafeGetBagItemLink(modal._bagID, modal._slotID)
            if not cur or cur ~= modal._itemLink then
                if modal.confirmBtn then
                    ClearDEProxyAttributes(modal.confirmBtn)
                end
                modal:Hide()
            end
        end
    elseif event == "PLAYER_ENTERING_WORLD" then
        C_Timer.After(2.0, function()
            if GSI_UI and GSI_UI.SyncExistingDisenchantMacro then
                GSI_UI:SyncExistingDisenchantMacro()
            end
        end)
    end
end)

function GSI_UI:BuildDisenchantMacroBody()
    local spellName = GetDisenchantSpellName()
    return string.format("#showtooltip %s\n/click GSI_DisenchantProxy", spellName)
end

function GSI_UI:SyncExistingDisenchantMacro()
    if InCombatLockdown and InCombatLockdown() then return end
    local macroName = "GSI: DE Clean"
    local existingIdx = self.FindMacro and self:FindMacro(macroName)
    if not existingIdx and GetMacroIndexByName then
        local idx = GetMacroIndexByName(macroName)
        if idx and idx > 0 then existingIdx = idx end
    end
    if existingIdx then
        local macroBody = self:BuildDisenchantMacroBody()
        local macroIcon = GetDisenchantSpellIcon()
        pcall(function()
            EditMacro(existingIdx, macroName, macroIcon, macroBody)
        end)
    end
end

function GSI_UI:EnsureDisenchantMacro()
    if InCombatLockdown and InCombatLockdown() then
        print(L["|cffff4444[GSI]|r Cannot create macros while in combat!"])
        return nil
    end

    local macroName = "GSI: DE Clean"
    local macroBody = self:BuildDisenchantMacroBody()
    local macroIcon = GetDisenchantSpellIcon()

    local existingIdx = self.FindMacro and self:FindMacro(macroName)
    if not existingIdx and GetMacroIndexByName then
        local idx = GetMacroIndexByName(macroName)
        if idx and idx > 0 then existingIdx = idx end
    end

    if existingIdx then
        local ok, err = pcall(function()
            EditMacro(existingIdx, macroName, macroIcon, macroBody)
        end)
        if not ok then
            print(string.format(L["|cffff4444[GSI]|r Error updating Disenchant macro: %s"], tostring(err)))
        end
        return existingIdx
    else
        local numAccount, numCharacter = GetNumMacros()
        numAccount = numAccount or 0
        numCharacter = numCharacter or 0
        local maxChar = MAX_CHARACTER_MACROS or 18
        local maxAccount = MAX_ACCOUNT_MACROS or 120
        local isChar = 1

        if numCharacter >= maxChar then
            if numAccount < maxAccount then
                isChar = nil
            else
                print(L["|cffff4444[GSI]|r Cannot create macro: Character and Account macro slots are full!"])
                return nil
            end
        end

        local newIdx = nil
        local ok, err = pcall(function()
            newIdx = CreateMacro(macroName, macroIcon, macroBody, isChar)
        end)
        if not ok or not newIdx then
            print(string.format(L["|cffff4444[GSI]|r Failed to create Disenchant macro: %s"], tostring(err or L["unknown error"])))
            return nil
        end
        print(string.format(L["|cff00ff00[GSI]|r Created macro '|cffffcc00%s|r' (%s)!"], macroName, isChar and L["Character"] or L["Account"]))
        return newIdx
    end
end

function GSI_UI:PickupDisenchantMacro()
    if InCombatLockdown and InCombatLockdown() then
        print(L["|cffff4444[GSI]|r Cannot pick up macros while in combat!"])
        return
    end

    wipe(_sessionSkippedDE)
    wipe(_sessionApprovedDE)
    local idx = self:EnsureDisenchantMacro()
    if not idx then return end

    local ok, err = pcall(function()
        PickupMacro(idx)
    end)
    if ok then
        print(L["|cff00ff00[GSI]|r Disenchant macro attached to cursor! Place it on your Action Bar and press it repeatedly to disenchant items one by one."])
    else
        print(string.format(L["|cffff4444[GSI]|r PickupMacro error: %s"], tostring(err)))
    end
end

local function RefreshCleanUpViews()
    if GSI_UI.activeTab == "JUNK" and GSI_UI.mainFrame and GSI_UI.mainFrame:IsShown() then
        local jf = GSI_UI.mainFrame.tabFrames and GSI_UI.mainFrame.tabFrames["JUNK"]
        if jf and GSI_UI.UpdateJunkList then
            pcall(GSI_UI.UpdateJunkList, GSI_UI, jf)
        end
    end
    if GSI_UI.merchantOverlay and GSI_UI.merchantOverlay:IsShown() and GSI_UI.UpdateMerchantPanel then
        pcall(GSI_UI.UpdateMerchantPanel, GSI_UI)
    end
end

-- The Settings tab shows the two disenchant switches below: when it is the tab on screen, it reads them again
local function RefreshSettingsTab()
    if GSI_UI.activeTab == "SETTINGS" and GSI_UI.mainFrame and GSI_UI.mainFrame:IsShown() then
        GSI_UI:RefreshPanel()
    end
end

function GSI_UI:SetDEValueWarning(enabled)
    local val = (enabled == true or enabled == 1)
    if not GearSetImproverDB then GearSetImproverDB = {} end
    GearSetImproverDB.deValueWarning = val
    if GSI_Config then GSI_Config.DEValueWarning = val end
    RefreshSettingsTab()
    RefreshCleanUpViews()
end

function GSI_UI:SetDEWarnSoulboundAH(enabled)
    local val = (enabled == true or enabled == 1)
    if not GearSetImproverDB then GearSetImproverDB = {} end
    GearSetImproverDB.deWarnSoulboundAH = val
    if GSI_Config then GSI_Config.DEWarnSoulboundAH = val end
    RefreshSettingsTab()
    RefreshCleanUpViews()
end

function GSI_UI:SetSellSkipDisenchantable(enabled)
    local val = (enabled == true or enabled == 1)
    if not GearSetImproverDB then GearSetImproverDB = {} end
    GearSetImproverDB.sellSkipDisenchantable = val
    if GSI_Config then GSI_Config.SellSkipDisenchantable = val end
    RefreshSettingsTab()
    RefreshCleanUpViews()
end

function GSI_UI:ShowDisenchantWarningModal(item, eval, fromCleanUp)
    if not item or not eval then return end
    if InCombatLockdown and InCombatLockdown() then
        print(string.format(L["|cffff6644[GSI]|r Warning: %s has lower disenchant value than Vendor/AH price!"], item.link or ""))
        return
    end

    if not self.deWarningModal then
        local f = CreateFrame("Frame", "GSI_DEWarningModal", UIParent, _BACKDROP_TEMPLATE)
        f:SetSize(440, 246)
        f:SetPoint("CENTER")
        f:SetMovable(true)
        f:EnableMouse(true)
        f:SetClampedToScreen(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", f.StopMovingOrSizing)
        f:SetFrameStrata("FULLSCREEN_DIALOG")
        f:SetFrameLevel(560)
        _SkinFrame(f, "dialog", true)

        local topAccent = f:CreateTexture(nil, "OVERLAY")
        topAccent:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
        topAccent:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
        topAccent:SetHeight(2)
        if topAccent.SetColorTexture then
            topAccent:SetColorTexture(0.96, 0.45, 0.12, 1)
        else
            topAccent:SetTexture("Interface\\Buttons\\WHITE8x8")
            topAccent:SetVertexColor(0.96, 0.45, 0.12, 1)
        end

        local closeBtn = CreateFrame("Button", nil, f, _BACKDROP_TEMPLATE)
        closeBtn:SetSize(22, 22)
        closeBtn:SetPoint("TOPRIGHT", -8, -8)
        closeBtn:SetText("X")
        _SkinButton(closeBtn, true)
        closeBtn:SetScript("OnClick", function()
            if f.confirmBtn and not (InCombatLockdown and InCombatLockdown()) then
                ClearDEProxyAttributes(f.confirmBtn)
            end
            f:Hide()
        end)

        local title = GSI_UI:CreateText(f, "TITLE", L["|cffff6644Disenchant Value Warning|r"])
        title:SetPoint("TOPLEFT", 16, -14)
        title:SetPoint("RIGHT", closeBtn, "LEFT", -8, 0)
        if title.SetWordWrap then title:SetWordWrap(false) end

        local itemRow = CreateFrame("Frame", nil, f)
        itemRow:SetPoint("TOPLEFT", 16, -42)
        itemRow:SetPoint("RIGHT", f, "RIGHT", -16, 0)
        itemRow:SetHeight(32)
        itemRow:EnableMouse(true)
        itemRow:SetScript("OnEnter", function(selfRow)
            if f._itemLink then
                GameTooltip:SetOwner(selfRow, "ANCHOR_RIGHT")
                GameTooltip:SetHyperlink(f._itemLink)
                GameTooltip:Show()
            end
        end)
        itemRow:SetScript("OnLeave", function() GameTooltip:Hide() end)

        local icon = itemRow:CreateTexture(nil, "ARTWORK")
        icon:SetSize(28, 28)
        icon:SetPoint("LEFT", 0, 0)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        f._icon = icon

        local itemText = GSI_UI:CreateText(itemRow, "CARD_TITLE", "")
        itemText:SetPoint("LEFT", icon, "RIGHT", 10, 0)
        itemText:SetPoint("RIGHT", itemRow, "RIGHT", 0, 0)
        itemText:SetJustifyH("LEFT")
        if itemText.SetWordWrap then itemText:SetWordWrap(false) end
        f._itemText = itemText

        local desc = GSI_UI:CreateText(f, "BODY", L["Disenchanting this item yields less value than selling it:"])
        desc:SetPoint("TOPLEFT", itemRow, "BOTTOMLEFT", 0, -8)
        desc:SetPoint("RIGHT", f, "RIGHT", -16, 0)
        desc:SetJustifyH("LEFT")
        if desc.SetWordWrap then desc:SetWordWrap(true) end

        local box = CreateFrame("Frame", nil, f, _BACKDROP_TEMPLATE)
        box:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", 0, -8)
        box:SetPoint("RIGHT", f, "RIGHT", -16, 0)
        box:SetHeight(76)
        _SkinFrame(box, "well")

        local function MakePriceRow(yOff, labelText)
            local lbl = GSI_UI:CreateText(box, "SMALL", labelText)
            lbl:SetPoint("TOPLEFT", box, "TOPLEFT", 12, yOff)
            lbl:SetJustifyH("LEFT")
            local val = GSI_UI:CreateText(box, "BODY", "")
            val:SetPoint("TOPRIGHT", box, "TOPRIGHT", -12, yOff + 1)
            val:SetJustifyH("RIGHT")
            return lbl, val
        end

        local _
        _, f._deValText = MakePriceRow(-10, L["Expected Disenchant Value:"])
        _, f._vendorValText = MakePriceRow(-32, L["Vendor Sell Price:"])
        _, f._ahValText = MakePriceRow(-54, L["Auction House Price:"])

        local deTemplates = "SecureActionButtonTemplate"
        if _BACKDROP_TEMPLATE then deTemplates = deTemplates .. ", " .. _BACKDROP_TEMPLATE end
        local confirmBtn = CreateFrame("Button", "GSI_DEWarningConfirmBtn", f, deTemplates)
        confirmBtn:SetSize(150, 26)
        confirmBtn:SetPoint("BOTTOMLEFT", 16, 14)
        confirmBtn:SetText(L["Disenchant Anyway"])
        _SkinButton(confirmBtn, true)
        confirmBtn:RegisterForClicks("AnyUp")
        confirmBtn:SetAttribute("useOnKeyDown", false)
        confirmBtn:SetScript("PreClick", function(selfBtn)
            if InCombatLockdown and InCombatLockdown() then return end
            ClearDEProxyAttributes(selfBtn)
            if not f._itemLink or f._bagID == nil or f._slotID == nil then return end
            local cur = SafeGetBagItemLink(f._bagID, f._slotID)
            if not cur or cur ~= f._itemLink then return end
            if f._cleanUpItem and not IsStillCleanUpItem(f._cleanUpItem) then return end
            _sessionApprovedDE[f._itemLink] = true
            SetDEProxyTarget(selfBtn, f._bagID, f._slotID)
        end)
        confirmBtn:SetScript("PostClick", function(selfBtn)
            if not (InCombatLockdown and InCombatLockdown()) then
                ClearDEProxyAttributes(selfBtn)
                f:Hide()
            end
            if SpellIsTargeting and SpellIsTargeting() then
                if SpellStopTargeting then SpellStopTargeting() end
                if f._itemLink then
                    _sessionSkippedDE[f._itemLink] = true
                    print(string.format(L["|cffff4444[GSI]|r Could not disenchant %s (skill too low or not disenchantable) — skipping for this session."], f._itemLink))
                end
            end
        end)
        GSI_UI:RegisterCombatSecureButton(confirmBtn)
        f.confirmBtn = confirmBtn

        local skipBtn = CreateFrame("Button", nil, f, _BACKDROP_TEMPLATE)
        skipBtn:SetSize(115, 26)
        skipBtn:SetPoint("LEFT", confirmBtn, "RIGHT", 8, 0)
        skipBtn:SetText(L["Skip Item"])
        _SkinButton(skipBtn, false)
        skipBtn:SetScript("OnClick", function()
            if f._itemLink then
                _sessionSkippedDE[f._itemLink] = true
                print(string.format(L["|cffffcc00[GSI]|r Skipped %s for disenchanting this session."], f._itemLink))
            end
            if f.confirmBtn and not (InCombatLockdown and InCombatLockdown()) then
                ClearDEProxyAttributes(f.confirmBtn)
            end
            f:Hide()
            RefreshCleanUpViews()
        end)

        local lockBtn = CreateFrame("Button", nil, f, _BACKDROP_TEMPLATE)
        lockBtn:SetSize(125, 26)
        lockBtn:SetPoint("BOTTOMRIGHT", -16, 14)
        lockBtn:SetText(L["Lock Item"])
        _SkinButton(lockBtn, false)
        lockBtn:SetScript("OnClick", function()
            if f._itemLink then
                local itemID = tonumber(f._itemLink:match("item:(%d+)"))
                if itemID then
                    GearSetImproverDB = GearSetImproverDB or {}
                    GearSetImproverDB.lockedCleanUpItems = GearSetImproverDB.lockedCleanUpItems or {}
                    local itemName = GetItemInfo(f._itemLink) or f._itemLink
                    GearSetImproverDB.lockedCleanUpItems[itemID] = itemName
                    print(string.format(L["|cffffcc00[GSI]|r %s locked. Excluded from clean-up list."], f._itemLink))
                end
            end
            if f.confirmBtn and not (InCombatLockdown and InCombatLockdown()) then
                ClearDEProxyAttributes(f.confirmBtn)
            end
            f:Hide()
            RefreshCleanUpViews()
        end)

        self.deWarningModal = f
    end

    local f = self.deWarningModal
    f._itemLink = item.link
    f._bagID = item.bagID
    f._slotID = item.slotID
    f._cleanUpItem = fromCleanUp and item or nil

    f._icon:SetTexture(GetItemIcon(item.link))
    if self.SkinItemIcon then
        self:SkinItemIcon(f._icon, f, item.quality)
    end
    f._itemText:SetText((self.ResolveItemDisplayText and self:ResolveItemDisplayText(item.link, nil, item.bagID, item.slotID)) or item.link)

    local deStr = FormatCopperMoney(eval.deValue)
    f._deValText:SetText("|cffff5555" .. deStr .. "|r")

    if eval.vendorPrice and eval.vendorPrice > 0 then
        local vStr = FormatCopperMoney(eval.vendorPrice)
        if eval.warnVendor and eval.deValue then
            local diffStr = FormatCopperMoney(eval.vendorPrice - eval.deValue)
            f._vendorValText:SetText(string.format("|cff40ff9e%s|r |cff88ff88(+%s)|r", vStr, diffStr))
        else
            f._vendorValText:SetText("|cffaaaaaa" .. vStr .. "|r")
        end
    else
        f._vendorValText:SetText(L["|cff888888No vendor price|r"])
    end

    if eval.effectiveAhPrice and eval.effectiveAhPrice > 0 then
        local aStr = FormatCopperMoney(eval.effectiveAhPrice)
        if eval.warnAH and eval.deValue then
            local diffStr = FormatCopperMoney(eval.effectiveAhPrice - eval.deValue)
            f._ahValText:SetText(string.format("|cff40ff9e%s|r |cff88ff88(+%s)|r", aStr, diffStr))
        else
            f._ahValText:SetText("|cffaaaaaa" .. aStr .. "|r")
        end
    elseif eval.isBound and eval.rawAhPrice and eval.rawAhPrice > 0 then
        f._ahValText:SetText(string.format(L["%s |cff888888(Soulbound)|r"], FormatCopperMoney(eval.rawAhPrice)))
    else
        f._ahValText:SetText(L["|cff888888No AH data|r"])
    end

    SetDEProxyTarget(f.confirmBtn, item.bagID, item.slotID)
    pcall(PlaySound, 847)
    print(string.format(L["|cffff6644[GSI]|r Disenchanting %s (%s) yields less than selling (%s). Confirm in the popup."],
        item.link, deStr, FormatCopperMoney(eval.bestAltValue)))
    f:Show()
    if f.Raise then f:Raise() end
end

function GSI_UI:OpenLockedCleanUpDialog(parent)
    if self._lockedCleanUpFrame and self._lockedCleanUpFrame:IsShown() then
        self._lockedCleanUpFrame:Hide()
        return
    end

    if not self._lockedCleanUpFrame then
        local f = CreateFrame("Frame", "GSI_LockedCleanUpFrame", parent, _BACKDROP_TEMPLATE)
        f:SetSize(430, 360)
        f:SetPoint("CENTER", parent, "CENTER", 0, 0)
        f:SetFrameStrata("FULLSCREEN_DIALOG")
        f:SetFrameLevel(500)
        _SkinFrame(f)
        f:SetBackdropColor(0.08, 0.08, 0.08, 0.98)
        f:SetBackdropBorderColor(1, 0.82, 0, 1)

        local title = GSI_UI:CreateText(f, "CARD_TITLE", L["Locked items"])
        title:SetPoint("TOPLEFT", 15, -15)

        local desc = GSI_UI:CreateText(f, "SMALL", L["These items are excluded from clean-up and will never be automatically sold."])
        desc:SetPoint("TOPLEFT", 15, -34)
        desc:SetPoint("RIGHT", -15, 0)
        desc:SetJustifyH("LEFT")

        local closeBtn = CreateFrame("Button", nil, f, _BACKDROP_TEMPLATE)
        closeBtn:SetSize(80, 22)
        closeBtn:SetPoint("BOTTOMRIGHT", -15, 12)
        closeBtn:SetText(L["Close"])
        _SkinButton(closeBtn)
        closeBtn:SetScript("OnClick", function() f:Hide() end)

        local unlockAllBtn = CreateFrame("Button", nil, f, _BACKDROP_TEMPLATE)
        unlockAllBtn:SetSize(115, 22)
        unlockAllBtn:SetPoint("BOTTOMLEFT", 15, 12)
        unlockAllBtn:SetText(L["Unlock All"])
        _SkinButton(unlockAllBtn)
        unlockAllBtn:SetScript("OnClick", function()
            if GearSetImproverDB then
                GearSetImproverDB.lockedCleanUpItems = {}
            end
            GSI_UI:RefreshLockedCleanUpList(f)
            GSI_UI:UpdateJunkList(parent)
        end)

        local scroll = CreateFrame("ScrollFrame", "GSI_LockedCleanUpScroll", f, "UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT", 15, -60)
        scroll:SetPoint("BOTTOMRIGHT", -32, 42)
        if GSI_UI and GSI_UI.SkinScrollBar then
            GSI_UI:SkinScrollBar(scroll)
        end

        local child = CreateFrame("Frame", nil, scroll)
        child:SetSize(370, 250)
        scroll:SetScrollChild(child)
        f._scrollChild = child
        f._rows = {}

        local emptyText = GSI_UI:CreateText(f, "BODY", L["No locked items."])
        emptyText:SetPoint("CENTER", f, "CENTER", 0, -10)
        emptyText:SetTextColor(0.5, 0.5, 0.5)
        emptyText:Hide()
        f._emptyText = emptyText

        self._lockedCleanUpFrame = f
    end

    self:RefreshLockedCleanUpList(self._lockedCleanUpFrame)
    self._lockedCleanUpFrame:Show()
end

function GSI_UI:RefreshLockedCleanUpList(f)
    if not f or not f._scrollChild then return end
    local child = f._scrollChild
    local rows = f._rows
    for _, r in ipairs(rows) do r:Hide() end

    local locked = GearSetImproverDB and GearSetImproverDB.lockedCleanUpItems or {}
    local list = {}
    for itemID, info in pairs(locked) do
        table.insert(list, { itemID = itemID, info = info })
    end
    table.sort(list, function(a, b) return tostring(a.info) < tostring(b.info) end)

    local yOff = 0
    for i, item in ipairs(list) do
        local row = rows[i]
        if not row then
            row = CreateFrame("Frame", nil, child)
            row:SetSize(360, 26)
            row:EnableMouse(true)

            local div = row:CreateTexture(nil, "ARTWORK")
            div:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 2, 0)
            div:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -2, 0)
            div:SetHeight(1)
            div:SetColorTexture(1, 1, 1, 0.08)
            row.divider = div

            row._icon = row:CreateTexture(nil, "OVERLAY")
            row._icon:SetSize(20, 20)
            row._icon:SetPoint("LEFT", 4, 0)
            row._icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

            local unlockBtn = CreateFrame("Button", nil, row, _BACKDROP_TEMPLATE)
            unlockBtn:SetSize(80, 18)
            unlockBtn:SetPoint("RIGHT", -4, 0)
            unlockBtn:SetText(L["Unlock"])
            _SkinButton(unlockBtn)
            row._unlockBtn = unlockBtn

            row._text = GSI_UI:CreateText(row, "SMALL", "")
            row._text:SetPoint("LEFT", row._icon, "RIGHT", 6, 0)
            row._text:SetPoint("RIGHT", unlockBtn, "LEFT", -6, 0)
            row._text:SetJustifyH("LEFT")
            row._text:SetWordWrap(false)

            rows[i] = row
        end

        local itemID = item.itemID
        local itemLink = "item:" .. itemID
        local itemName = GetItemInfo(itemID) or item.info or (L["Item "] .. itemID)

        row._icon:SetTexture(GetItemIcon(itemID))
        local q = select(3, GetItemInfo(itemID))
        if GSI_UI and GSI_UI.SkinItemIcon then
            GSI_UI:SkinItemIcon(row._icon, row, q)
        end
        row._text:SetText(itemName)
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -yOff)
        row:Show()

        row._unlockBtn:SetScript("OnClick", function()
            if GearSetImproverDB and GearSetImproverDB.lockedCleanUpItems then
                GearSetImproverDB.lockedCleanUpItems[itemID] = nil
            end
            GSI_UI:RefreshLockedCleanUpList(f)
            if GSI_UI.activeTab == "JUNK" and GSI_UI.mainFrame then
                local junkFrame = GSI_UI.mainFrame.tabFrames and GSI_UI.mainFrame.tabFrames["JUNK"]
                if junkFrame then GSI_UI:UpdateJunkList(junkFrame) end
            end
        end)

        row:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetHyperlink(itemLink)
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)

        yOff = yOff + 28
    end

    if #list == 0 then
        if f._emptyText then f._emptyText:Show() end
    else
        if f._emptyText then f._emptyText:Hide() end
    end
    child:SetHeight(math.max(yOff, 1))
end

-- ----------------------------------------------------------------------------
-- The Clean-up tab
-- From the top: the title with its two buttons, a line saying what the list
-- is, a strip with the status and the buttons that act on the whole list, the
-- filters (folded away until the player asks for them) and the list.
-- ----------------------------------------------------------------------------
local TAB_PAD = 16                 -- left and right margin
local FILTERS_TOP = 104            -- where the filters start; the list starts here while they are folded away
local FILTERS_HEIGHT = 88
local LIST_LEFT = 10               -- the scroll frame's left edge
local LIST_RIGHT = 28              -- from the tab's right edge to the scroll frame's
local ROW_GAP = 10                 -- from a row's right edge to the scroll frame's (the scroll bar's room)
local ROW_WIDTH = 700              -- in the smallest window; the rows widen with the window
local ROW_LOCK_WIDTH = 64          -- a row's Lock button
local ROW_ACTION_WIDTH = 110       -- a row's Sell or Disenchant button
local ROW_WHY_WIDTH = 150          -- why the item is listed
-- From a row's right edge to the right edge of its "why" text
local ROW_WHY_RIGHT = 6 + ROW_LOCK_WIDTH + 6 + ROW_ACTION_WIDTH + 10
local SELL_ALL_WIDTH = 110
local DISENCHANT_NEXT_WIDTH = 180

-- Shows the filters or folds them away (GearSetImproverDB.junkFiltersShown),
-- and gives the list the room that is left. Does nothing while the tab
-- already looks the way the saved choice says.
local function LayoutJunkFilters(parent, instant)
    local shown = (GearSetImproverDB and GearSetImproverDB.junkFiltersShown) == true
    if parent._filtersLaidOut == shown then return end
    parent._filtersLaidOut = shown
    parent._filters:SetShown(shown)
    parent._filtersBtn.arrow:SetExpanded(shown, instant)
    local top = shown and (FILTERS_TOP + FILTERS_HEIGHT + 8) or FILTERS_TOP
    local head = parent._listHead
    head:ClearAllPoints()
    head:SetPoint("TOPLEFT", parent, "TOPLEFT", TAB_PAD, -top)
    head:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -TAB_PAD, -top)
end

function GSI_UI:DrawJunk(parent)
    local title = GSI_UI:CreateText(parent, "TITLE", L["Clean-up"])
    title:SetPoint("TOPLEFT", TAB_PAD, -18)

    local filtersBtn = CreateFrame("Button", nil, parent, _BACKDROP_TEMPLATE)
    filtersBtn:SetSize(110, 24)
    filtersBtn:SetPoint("TOPRIGHT", -TAB_PAD, -12)
    filtersBtn:SetText(L["Filters"])
    _SkinButton(filtersBtn, nil, "SECONDARY")
    filtersBtn.arrow = GSI_UI:CreateChevron(filtersBtn, 14)
    filtersBtn.arrow:SetPoint("RIGHT", filtersBtn, "RIGHT", -8, 0)
    filtersBtn:SetScript("OnClick", function()
        if not GearSetImproverDB then GearSetImproverDB = {} end
        GearSetImproverDB.junkFiltersShown = (GearSetImproverDB.junkFiltersShown ~= true)
        LayoutJunkFilters(parent)
    end)
    parent._filtersBtn = filtersBtn

    local lockedBtn = CreateFrame("Button", nil, parent, _BACKDROP_TEMPLATE)
    lockedBtn:SetSize(180, 24)
    lockedBtn:SetPoint("RIGHT", filtersBtn, "LEFT", -8, 0)
    lockedBtn:SetText(string.format(L["Locked items (%d)"], 0))
    _SkinButton(lockedBtn, nil, "SECONDARY")
    lockedBtn:SetScript("OnClick", function() GSI_UI:OpenLockedCleanUpDialog(parent) end)
    parent._lockedBtn = lockedBtn

    -- What the list is; up to two lines in languages that need more room
    local about = GSI_UI:CreateText(parent, "SMALL", L["Gear in your bags that is worse than what you wear and is in no equipment set. Gray junk is not touched."])
    about:SetPoint("TOPLEFT", TAB_PAD, -40)
    about:SetPoint("TOPRIGHT", -TAB_PAD, -40)
    if about.SetMaxLines then about:SetMaxLines(2) end

    -- What the bags hold, in one line, and the buttons that act on the whole list
    local strip = CreateFrame("Frame", nil, parent)
    strip:SetPoint("TOPLEFT", TAB_PAD, -66)
    strip:SetPoint("TOPRIGHT", -TAB_PAD, -66)
    strip:SetHeight(30)

    local stripLine = strip:CreateTexture(nil, "ARTWORK")
    stripLine:SetPoint("BOTTOMLEFT", strip, "BOTTOMLEFT", 0, 0)
    stripLine:SetPoint("BOTTOMRIGHT", strip, "BOTTOMRIGHT", 0, 0)
    stripLine:SetHeight(GSI_UI:PP(1))
    stripLine:SetColorTexture(1, 1, 1, 0.08)

    local stripGlow = strip:CreateTexture(nil, "OVERLAY")
    stripGlow:SetPoint("BOTTOMLEFT", strip, "BOTTOMLEFT", 0, 0)
    stripGlow:SetSize(180, GSI_UI:PP(1))
    stripGlow:SetTexture("Interface\\Buttons\\WHITE8x8")
    local cr, cg, cb = GSI_UI:GetClassColor()
    GSI_UI:SetGradient(stripGlow, "HORIZONTAL", cr, cg, cb, 0.55, cr, cg, cb, 0.0)

    -- Works at a merchant only: UpdateJunkList switches it off elsewhere
    local sellAllBtn = CreateFrame("Button", nil, strip, _BACKDROP_TEMPLATE)
    sellAllBtn:SetSize(SELL_ALL_WIDTH, 24)
    sellAllBtn:SetPoint("RIGHT", 0, 2)
    sellAllBtn:SetText(L["Sell All"])
    _SkinButton(sellAllBtn, nil, "PRIMARY")
    sellAllBtn:SetScript("OnClick", function()
        if not (MerchantFrame and MerchantFrame:IsShown()) then
            print(L["|cffff4444[GSI]|r Please visit a merchant first!"])
            return
        end
        GSI_UI:ConfirmSellAll()
    end)
    parent._sellAllBtn = sellAllBtn

    -- Its right edge is set by UpdateJunkList: up to the buttons that are there
    local status = GSI_UI:CreateText(strip, "CARD_TITLE", "")
    status:SetPoint("LEFT", 2, 2)
    status:SetPoint("RIGHT", strip, "RIGHT", -(SELL_ALL_WIDTH + 10), 2)
    if status.SetMaxLines then status:SetMaxLines(2) end
    parent._junkStatus = status
    parent._junkStrip = strip

    -- Secure (it casts Disenchant): made and placed out of combat only, and out
    -- of the window during combat (GSI_UI:RegisterCombatSecureButton)
    local deferred = (InCombatLockdown and InCombatLockdown()) and true or false
    GSI_UI:WhenOutOfCombat(function()
        local deBtnTemplates = "SecureActionButtonTemplate"
        if _BACKDROP_TEMPLATE then deBtnTemplates = deBtnTemplates .. ", " .. _BACKDROP_TEMPLATE end
        local deMacroBtn = CreateFrame("Button", "GSI_CleanUpDisenchantBtn", parent, deBtnTemplates)
        deMacroBtn:SetSize(DISENCHANT_NEXT_WIDTH, 24)
        deMacroBtn:SetPoint("RIGHT", sellAllBtn, "LEFT", -8, 0)
        deMacroBtn:SetText(string.format(L["Disenchant next (%d)"], 0))
        _SkinButton(deMacroBtn)
        GSI_UI:BindDisenchantActionButton(deMacroBtn)
        deMacroBtn:HookScript("OnEnter", function(selfBtn)
            GameTooltip:SetOwner(selfBtn, "ANCHOR_TOP")
            GameTooltip:ClearLines()
            GameTooltip:AddLine(L["|cffffcc00Disenchant Next Item|r"], 1, 1, 1)
            GameTooltip:AddLine(L["Click repeatedly to disenchant listed obsolete gear items one by one."], 0.9, 0.9, 0.9, true)
            GameTooltip:AddLine(L["|cff888888Tip: the tab 'Macros & Sets' of the GSI window has this as a macro for your action bar.|r"], 0.7, 0.7, 0.7, true)
            GameTooltip:Show()
        end)
        deMacroBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)
        GSI_UI:RegisterCombatSecureButton(deMacroBtn)
        parent._deMacroBtn = deMacroBtn
        if deferred and parent:IsVisible() then GSI_UI:UpdateJunkList(parent) end
    end)

    -- The filters: how much worse gear must be to be listed, what else the
    -- list takes in, and the sell window at the merchant (that switch is on
    -- the Settings tab as well, UI_Tab_Settings.lua).
    local filters = CreateFrame("Frame", nil, parent)
    filters:SetPoint("TOPLEFT", TAB_PAD, -FILTERS_TOP)
    filters:SetPoint("TOPRIGHT", -TAB_PAD, -FILTERS_TOP)
    filters:SetHeight(FILTERS_HEIGHT)
    filters:Hide()
    parent._filters = filters

    local filtersLine = filters:CreateTexture(nil, "ARTWORK")
    filtersLine:SetPoint("BOTTOMLEFT", filters, "BOTTOMLEFT", 0, 0)
    filtersLine:SetPoint("BOTTOMRIGHT", filters, "BOTTOMRIGHT", 0, 0)
    filtersLine:SetHeight(GSI_UI:PP(1))
    filtersLine:SetColorTexture(1, 1, 1, 0.08)

    local currentThreshold = (GearSetImproverDB and GearSetImproverDB.junkThreshold) or GSI_Config.JunkThreshold or 5
    local sliderLabel = GSI_UI:CreateText(filters, "BODY", string.format(L["List gear that is worse by at least %d score"], currentThreshold))
    sliderLabel:SetPoint("TOPLEFT", 0, 0)
    sliderLabel:SetWidth(335)
    sliderLabel:SetWordWrap(false)

    local sliderBg = CreateFrame("Frame", nil, filters, _BACKDROP_TEMPLATE)
    sliderBg:SetPoint("TOPLEFT", 0, -22)

    local slider = CreateFrame("Slider", "GSI_JunkSlider", filters)
    slider:SetPoint("TOPLEFT", 0, -17)
    GSI_UI:SkinSlider(slider, sliderBg, 240, 6)
    slider:SetMinMaxValues(1, 50)
    slider:SetValue(currentThreshold)
    slider:SetValueStep(1)

    -- The slider saves the threshold, its text follows and the list is made again
    slider:SetScript("OnValueChanged", function(self, val)
        local v = math.floor(val)
        GSI_Config.JunkThreshold = v
        if GearSetImproverDB then GearSetImproverDB.junkThreshold = v end
        sliderLabel:SetText(string.format(L["List gear that is worse by at least %d score"], v))
        GSI_UI:UpdateJunkList(parent)
    end)
    parent._junkSlider = slider

    local minLbl = GSI_UI:CreateText(filters, "SMALL", "1")
    minLbl:SetPoint("TOPLEFT", 0, -36)

    local maxLbl = GSI_UI:CreateText(filters, "SMALL", "50")
    maxLbl:SetPoint("TOPLEFT", 220, -36)

    local merchantOverlayCheck = CreateFrame("CheckButton", "GSI_JunkMerchantOverlayCheck", filters, "UICheckButtonTemplate")
    merchantOverlayCheck:SetSize(28, 20)
    merchantOverlayCheck:SetPoint("TOPLEFT", 0, -58)
    GSI_UI:SkinCheckbox(merchantOverlayCheck)
    merchantOverlayCheck.text = GSI_UI:CreateText(merchantOverlayCheck, "BODY", L["Show Clean-up sell window at merchant"])
    merchantOverlayCheck.text:SetPoint("LEFT", merchantOverlayCheck, "RIGHT", 8, 0)
    merchantOverlayCheck.text:SetWordWrap(false)
    merchantOverlayCheck:SetChecked(not (GearSetImproverDB and GearSetImproverDB.merchantOverlayEnabled == false))
    merchantOverlayCheck:SetScript("OnClick", function(self)
        local isChecked = self:GetChecked() and true or false
        if GSI_UI and GSI_UI.SetMerchantOverlayEnabled then
            GSI_UI:SetMerchantOverlayEnabled(isChecked)
        else
            if not GearSetImproverDB then GearSetImproverDB = {} end
            GearSetImproverDB.merchantOverlayEnabled = isChecked
        end
    end)
    merchantOverlayCheck:SetScript("OnEnter", function(selfBtn)
        GameTooltip:SetOwner(selfBtn, "ANCHOR_RIGHT")
        GameTooltip:AddLine(L["Show Clean-up sell window at merchant"], 1, 0.82, 0)
        GameTooltip:AddLine(L["Automatically docks a Clean-up sell panel next to the Merchant window with quick 'Sell' and 'Sell All' buttons."], 1, 1, 1, true)
        GameTooltip:Show()
    end)
    merchantOverlayCheck:SetScript("OnLeave", function() GameTooltip:Hide() end)
    GSI_UI.junkMerchantOverlayCheck = merchantOverlayCheck
    parent._merchantOverlayCheck = merchantOverlayCheck

    -- A switch for what else the list takes in. It saves the choice and lists again.
    local function AddIncludeSwitch(name, y, label, checked, dbKey, configKey)
        local cb = CreateFrame("CheckButton", name, filters, "UICheckButtonTemplate")
        cb:SetSize(28, 20)
        cb:SetPoint("TOPLEFT", 356, y)
        GSI_UI:SkinCheckbox(cb)
        cb.text = GSI_UI:CreateText(cb, "BODY", label)
        cb.text:SetPoint("LEFT", cb, "RIGHT", 8, 0)
        cb.text:SetWordWrap(false)
        cb:SetChecked(checked)
        cb:SetScript("OnClick", function(self)
            local isChecked = self:GetChecked()
            if GearSetImproverDB then GearSetImproverDB[dbKey] = isChecked end
            if GSI_Config then GSI_Config[configKey] = isChecked end
            GSI_UI:UpdateJunkList(parent)
        end)
        return cb
    end

    parent._armorCheck = AddIncludeSwitch("GSI_JunkArmorCheck", 0, L["Include armor lighter than your class's main type"],
        (GearSetImproverDB and GearSetImproverDB.junkIncludeOtherArmor) or false,
        "junkIncludeOtherArmor", "JunkIncludeOtherArmor")
    parent._whiteCheck = AddIncludeSwitch("GSI_JunkWhiteGearCheck", -24, L["Include Common (White) gear"],
        (GearSetImproverDB and GearSetImproverDB.junkIncludeWhiteGear ~= false),
        "junkIncludeWhiteGear", "JunkIncludeWhiteGear")
    parent._unusableCheck = AddIncludeSwitch("GSI_JunkUnusableCheck", -48, L["Include unusable gear"],
        (GearSetImproverDB and GearSetImproverDB.junkIncludeUnusableGear ~= false),
        "junkIncludeUnusableGear", "JunkIncludeUnusableGear")

    -- Column headings and the list under them; LayoutJunkFilters places both
    local listHead = CreateFrame("Frame", nil, parent)
    listHead:SetHeight(16)
    parent._listHead = listHead

    local function Heading(text, point, x)
        local fs = GSI_UI:CreateText(listHead, "SMALL", text)
        fs:SetPoint("LEFT", listHead, point, x, 1)
        fs:SetWordWrap(false)
    end
    -- over a row's icon, and over its "why" text, which keeps its place from the row's right edge
    Heading(L["Item"], "LEFT", LIST_LEFT + 8 - TAB_PAD)
    Heading(L["Why it is listed"], "RIGHT", -(LIST_RIGHT - TAB_PAD) - ROW_GAP - ROW_WHY_RIGHT - ROW_WHY_WIDTH)

    local listDivider = listHead:CreateTexture(nil, "ARTWORK")
    listDivider:SetPoint("BOTTOMLEFT", listHead, "BOTTOMLEFT", 0, 0)
    listDivider:SetPoint("BOTTOMRIGHT", listHead, "BOTTOMRIGHT", -12, 0)
    listDivider:SetHeight(GSI_UI:PP(1))
    listDivider:SetColorTexture(1, 1, 1, 0.08)

    local scroll = CreateFrame("ScrollFrame", "GSI_JunkScroll", parent, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", listHead, "BOTTOMLEFT", LIST_LEFT - TAB_PAD, -4)
    scroll:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -LIST_RIGHT, 10)
    GSI_UI:SkinScrollBar(scroll)

    -- as wide as a row: the rows are anchored to both of its sides
    local scrollChild = CreateFrame("Frame", nil, scroll)
    scrollChild:SetSize(ROW_WIDTH, 1)
    scroll:SetScrollChild(scrollChild)
    GSI_UI:FitScrollChild(scroll, scrollChild, ROW_GAP)

    LayoutJunkFilters(parent, true)

    -- Set last: UpdateJunkList fills the tab only when all of it was built
    parent._junkRows = {}
    parent._junkScrollChild = scrollChild
end

function GSI_UI:UpdateJunkList(parent)
    if not parent or not parent._junkScrollChild then return end
    if InCombatLockdown and InCombatLockdown() then return end
    local T = GSI_UI.THEME

    -- The filters show what is saved, whoever changed it
    LayoutJunkFilters(parent, true)
    if parent._armorCheck then
        local isChecked = (GearSetImproverDB and GearSetImproverDB.junkIncludeOtherArmor) or false
        if parent._armorCheck:GetChecked() ~= isChecked then
            parent._armorCheck:SetChecked(isChecked)
        end
    end
    if parent._whiteCheck then
        local isChecked = (GearSetImproverDB and GearSetImproverDB.junkIncludeWhiteGear ~= false)
        if parent._whiteCheck:GetChecked() ~= isChecked then
            parent._whiteCheck:SetChecked(isChecked)
        end
    end
    if parent._unusableCheck then
        local isChecked = (GearSetImproverDB and GearSetImproverDB.junkIncludeUnusableGear ~= false)
        if parent._unusableCheck:GetChecked() ~= isChecked then
            parent._unusableCheck:SetChecked(isChecked)
        end
    end
    if parent._merchantOverlayCheck then
        local isChecked = not (GearSetImproverDB and GearSetImproverDB.merchantOverlayEnabled == false)
        if parent._merchantOverlayCheck:GetChecked() ~= isChecked then
            parent._merchantOverlayCheck:SetChecked(isChecked)
        end
    end

    local countLocked = 0
    if GearSetImproverDB and GearSetImproverDB.lockedCleanUpItems then
        for _ in pairs(GearSetImproverDB.lockedCleanUpItems) do countLocked = countLocked + 1 end
    end
    if parent._lockedBtn then
        parent._lockedBtn:SetText(string.format(L["Locked items (%d)"], countLocked))
    end

    local scrollChild = parent._junkScrollChild
    local items = {}
    pcall(function() items = ScanBagsForJunk() end)
    items = items or {}
    local merchantOpen = MerchantFrame and MerchantFrame:IsShown()
    local hasSpell = HasDisenchantSpell()

    -- How many, and what can be done with them here and now
    local status = parent._junkStatus
    if #items == 0 then
        status:SetText(L["No old gear in your bags."])
        status:SetTextColor(unpack(T.textSecondary))
    elseif merchantOpen then
        status:SetText(string.format(L["Old gear in your bags: %d. Sell it to the merchant."], #items))
        status:SetTextColor(unpack(T.success))
    elseif hasSpell then
        status:SetText(string.format(L["Old gear in your bags: %d. Disenchant it, or sell it at a merchant."], #items))
        status:SetTextColor(unpack(T.textPrimary))
    else
        status:SetText(string.format(L["Old gear in your bags: %d. Open a merchant to sell it."], #items))
        status:SetTextColor(unpack(T.textPrimary))
    end

    -- Headings over nothing say nothing
    parent._listHead:SetShown(#items > 0)

    if parent._sellAllBtn then
        if merchantOpen and #items > 0 then
            parent._sellAllBtn:Enable()
            parent._sellAllBtn:SetAlpha(1.0)
        else
            parent._sellAllBtn:Disable()
            parent._sellAllBtn:SetAlpha(0.5)
        end
    end

    if parent._deMacroBtn then
        if hasSpell then
            parent._deMacroBtn:Show()
            local deItems = GSI_UI:GetDisenchantableItems()
            if #deItems > 0 then
                parent._deMacroBtn:Enable()
                parent._deMacroBtn:SetAlpha(1.0)
            else
                parent._deMacroBtn:Disable()
                parent._deMacroBtn:SetAlpha(0.5)
            end
            parent._deMacroBtn:SetText(string.format(L["Disenchant next (%d)"], #deItems))
            if GSI_UI.SyncExistingDisenchantMacro then
                GSI_UI:SyncExistingDisenchantMacro()
            end
        else
            parent._deMacroBtn:Hide()
        end
    end

    -- The status text ends where the buttons begin; it has the room of the Disenchant button while that is hidden
    local buttonsWidth = SELL_ALL_WIDTH
    if hasSpell and parent._deMacroBtn then buttonsWidth = buttonsWidth + 8 + DISENCHANT_NEXT_WIDTH end
    status:SetPoint("RIGHT", parent._junkStrip, "RIGHT", -(buttonsWidth + 10), 2)

    local rows = parent._junkRows
    for _, row in ipairs(rows) do row:Hide() end

    local yOff = 0
    for i, item in ipairs(items) do
        local row = rows[i]
        if not row then
            row = CreateFrame("Frame", nil, scrollChild)
            row:SetHeight(30)
            row:EnableMouse(true)

            local div = row:CreateTexture(nil, "ARTWORK")
            div:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 4, 0)
            div:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -4, 0)
            div:SetHeight(GSI_UI:PP(1))
            div:SetColorTexture(1, 1, 1, 0.08)
            row.divider = div

            row._icon = row:CreateTexture(nil, "OVERLAY")
            row._icon:SetSize(22, 22)
            row._icon:SetPoint("LEFT", 8, 0)
            row._icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

            local lockBtn = CreateFrame("Button", nil, row, _BACKDROP_TEMPLATE)
            lockBtn:SetSize(ROW_LOCK_WIDTH, 20)
            lockBtn:SetPoint("RIGHT", -6, 0)
            lockBtn:SetFrameLevel(row:GetFrameLevel() + 5)
            lockBtn:SetText(L["Lock"])
            _SkinButton(lockBtn)
            lockBtn:HookScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine(L["Lock Item"], 1, 0.82, 0)
                GameTooltip:AddLine(L["Permanently excludes this item from the clean-up list so it will never be sold."], 0.8, 0.8, 0.8, true)
                GameTooltip:Show()
            end)
            lockBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)
            row._lockBtn = lockBtn

            local sellBtn = CreateFrame("Button", nil, row, _BACKDROP_TEMPLATE)
            sellBtn:SetSize(ROW_ACTION_WIDTH, 20)
            sellBtn:SetPoint("RIGHT", lockBtn, "LEFT", -6, 0)
            sellBtn:SetFrameLevel(row:GetFrameLevel() + 5)
            sellBtn:SetText(L["Sell"])
            _SkinButton(sellBtn)
            sellBtn:HookScript("OnEnter", function()
                if row._currentItemLink then
                    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
                    GameTooltip:SetHyperlink(row._currentItemLink)
                    GameTooltip:Show()
                end
            end)
            sellBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)
            row._sellBtn = sellBtn

            local deTemplates = "SecureActionButtonTemplate"
            if _BACKDROP_TEMPLATE then deTemplates = deTemplates .. ", " .. _BACKDROP_TEMPLATE end
            local deBtn = CreateFrame("Button", nil, row, deTemplates)
            deBtn:SetSize(ROW_ACTION_WIDTH, 20)
            deBtn:SetPoint("RIGHT", lockBtn, "LEFT", -6, 0)
            deBtn:SetFrameLevel(row:GetFrameLevel() + 5)
            deBtn:SetText(L["Disenchant"])
            deBtn:RegisterForClicks("AnyUp")
            deBtn:SetAttribute("useOnKeyDown", false)
            _SkinButton(deBtn)
            deBtn:SetScript("PreClick", function(selfBtn)
                if InCombatLockdown and InCombatLockdown() then return end
                ClearDEProxyAttributes(selfBtn)
                local target = selfBtn._targetItem
                if not IsStillCleanUpItem(target) then return end
                local warn, eval = ShouldWarnBeforeDisenchant(target)
                if warn then
                    GSI_UI:ShowDisenchantWarningModal(target, eval, true)
                    return
                end
                if _sessionApprovedDE[target.link] then
                    _sessionApprovedDE[target.link] = nil
                end
                SetDEProxyTarget(selfBtn, target.bagID, target.slotID)
            end)
            deBtn:SetScript("PostClick", function(selfBtn)
                if not (InCombatLockdown and InCombatLockdown()) then
                    ClearDEProxyAttributes(selfBtn)
                end
                if SpellIsTargeting and SpellIsTargeting() then
                    if SpellStopTargeting then SpellStopTargeting() end
                    local target = selfBtn._targetItem
                    if target and target.link then
                        _sessionSkippedDE[target.link] = true
                        print(string.format(L["|cffff4444[GSI]|r Could not disenchant %s (skill too low or not disenchantable) — skipping for this session."], target.link))
                    end
                end
            end)
            deBtn:HookScript("OnEnter", function()
                if row._currentItemLink then
                    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
                    GameTooltip:SetHyperlink(row._currentItemLink)
                    if row._deWarn and row._deEval then
                        GameTooltip:AddLine(" ")
                        GameTooltip:AddLine(L["|cffff6644Warning: Disenchanting loses value!|r"], 1, 0.4, 0.25)
                        GameTooltip:AddDoubleLine(L["Expected DE:"], FormatCopperMoney(row._deEval.deValue), 0.9, 0.9, 0.9, 1, 0.33, 0.33)
                        if row._deEval.warnVendor then
                            GameTooltip:AddDoubleLine(L["Vendor Price:"], FormatCopperMoney(row._deEval.vendorPrice), 0.9, 0.9, 0.9, 0.25, 1, 0.62)
                        end
                        if row._deEval.warnAH and row._deEval.effectiveAhPrice then
                            GameTooltip:AddDoubleLine(L["AH Price:"], FormatCopperMoney(row._deEval.effectiveAhPrice), 0.9, 0.9, 0.9, 0.25, 1, 0.62)
                        end
                    end
                    GameTooltip:Show()
                end
            end)
            deBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)
            GSI_UI:RegisterCombatSecureButton(deBtn)
            row._deBtn = deBtn

            row._whyText = GSI_UI:CreateText(row, "SMALL", "")
            row._whyText:SetPoint("RIGHT", row, "RIGHT", -ROW_WHY_RIGHT, 0)
            row._whyText:SetWidth(ROW_WHY_WIDTH)
            row._whyText:SetWordWrap(false)

            row._link = GSI_UI:CreateText(row, "CARD_TITLE", "")
            row._link:SetPoint("LEFT", row._icon, "RIGHT", 8, 0)
            row._link:SetPoint("RIGHT", row._whyText, "LEFT", -8, 0)
            row._link:SetWordWrap(false)

            rows[i] = row
        end

        row._currentItemLink = item.link

        -- Why the item is here, in the words of the filter that let it in
        if item.isUnusable then
            row._whyText:SetText(L["You cannot use it"])
            row._whyText:SetTextColor(unpack(T.danger))
        elseif item.isOtherArmor then
            row._whyText:SetText(L["Lighter armor type"])
            row._whyText:SetTextColor(unpack(T.warning))
        else
            row._whyText:SetText(string.format(L["Score %.0f, worse by %.0f"], item.score, item.delta))
            row._whyText:SetTextColor(unpack(T.textSecondary))
        end
        row._link:SetText((GSI_UI and GSI_UI.ResolveItemDisplayText and GSI_UI:ResolveItemDisplayText(item.link, nil, item.bagID, item.slotID)) or item.link)
        row._icon:SetTexture(GetItemIcon(item.link))
        if GSI_UI and GSI_UI.SkinItemIcon then
            GSI_UI:SkinItemIcon(row._icon, row, item.quality)
        end
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 0, -yOff)
        row:SetPoint("TOPRIGHT", scrollChild, "TOPRIGHT", 0, -yOff)
        row:Show()

        row:SetScript("OnEnter", function(self)
            if self.divider then self.divider:SetColorTexture(1, 1, 1, 0.20) end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetHyperlink(item.link)
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", function(self)
            if self.divider then self.divider:SetColorTexture(1, 1, 1, 0.08) end
            GameTooltip:Hide()
        end)

        local bagID, slotID = item.bagID, item.slotID
        local itemLink = item.link

        row._lockBtn:SetScript("OnClick", function()
            local itemID = tonumber(itemLink:match("item:(%d+)"))
            if itemID then
                GearSetImproverDB.lockedCleanUpItems = GearSetImproverDB.lockedCleanUpItems or {}
                local itemName = GetItemInfo(itemLink) or itemLink
                GearSetImproverDB.lockedCleanUpItems[itemID] = itemName
                print(string.format(L["|cffffcc00[GSI]|r %s locked. Excluded from clean-up list."], itemLink))
                GSI_UI:UpdateJunkList(parent)
            end
        end)

        if merchantOpen then
            row._deBtn:Hide()
            row._sellBtn:Show()
            row._sellBtn:Enable()
            row._sellBtn:SetText(L["Sell"])
            row._sellBtn:SetScript("OnClick", function()
                GSI_UI:SellCleanUpItem(item)
                C_Timer.After(0.15, function()
                    if GSI_UI.activeTab == "JUNK" and GSI_UI.mainFrame and GSI_UI.mainFrame:IsShown() then
                        local frame = GSI_UI.mainFrame.tabFrames and GSI_UI.mainFrame.tabFrames["JUNK"]
                        if frame then GSI_UI:UpdateJunkList(frame) end
                    end
                end)
            end)
        elseif hasSpell and item.quality and item.quality >= 2 then
            local warn, eval = ShouldWarnBeforeDisenchant(item)
            row._deWarn = warn
            row._deEval = eval
            row._deBtn._targetItem = item
            row._sellBtn:Hide()
            row._deBtn:Show()
            row._deBtn:Enable()
            if warn then
                row._deBtn:SetText(L["! Disenchant"])
                _SkinButton(row._deBtn, true)
                ClearDEProxyAttributes(row._deBtn)
            else
                row._deBtn:SetText(L["Disenchant"])
                _SkinButton(row._deBtn, false)
                SetDEProxyTarget(row._deBtn, bagID, slotID)
            end
        else
            -- No merchant is open and the item cannot be disenchanted here:
            -- the button says where it can be sold
            row._deWarn = false
            row._deEval = nil
            row._deBtn._targetItem = nil
            row._deBtn:Hide()
            row._sellBtn:Show()
            row._sellBtn:SetText(L["At a merchant"])
            row._sellBtn:Disable()
            row._sellBtn:SetScript("OnClick", nil)
        end

        yOff = yOff + 32
    end

    scrollChild:SetHeight(math.max(yOff, 1))
end
