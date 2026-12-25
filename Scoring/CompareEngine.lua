-- ============================================================
-- GearSetImprover - CompareEngine.lua (WoW Forever)
-- Evaluates hovered / candidate items holistically against the
-- player's currently equipped setup using GSI_OptimizationEngine.
-- ============================================================

local INVSLOT_FINGER1  = _G.INVSLOT_FINGER1 or 11
local INVSLOT_FINGER2  = _G.INVSLOT_FINGER2 or 12
local INVSLOT_TRINKET1 = _G.INVSLOT_TRINKET1 or 13
local INVSLOT_TRINKET2 = _G.INVSLOT_TRINKET2 or 14
local INVSLOT_MAINHAND = _G.INVSLOT_MAINHAND or 16
local INVSLOT_OFFHAND  = _G.INVSLOT_OFFHAND or 17

local GetItemInfo = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo or function() return nil end
local GetItemInfoInstant = (C_Item and C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant or function() return nil end
local IsEquippableItemFn = (C_Item and C_Item.IsEquippableItem) or _G.IsEquippableItem

local DEFAULT_EQUIP_SLOTS = {
    1, 2, 3, 15, 5, 9, 10, 6, 7, 8, 11, 12, 13, 14, 16, 17, 18
}

GSI_CompareEngine = {}

-- The gear worn and its score, kept between comparisons: every comparison
-- checks the links worn against it first and makes it anew when one differs,
-- or when the optimizer's cache or GSI_TooltipCache's revision moved (weights,
-- talents, sets, item data)
local cachedSetup = nil
local cachedSlotLinks = {}
local cachedBaseScores = {}
local cachedOptVersion = -1
local cachedTooltipRev = -1
local reusableHoverObj = { link = nil, source = "hover", slot = nil }

local function GetItemEquipLoc(link)
    if not link or link == "" then return nil end
    local equipLoc = select(9, GetItemInfo(link))
    if not equipLoc or equipLoc == "" or type(equipLoc) ~= "string" then
        equipLoc = select(4, GetItemInfoInstant(link))
    end
    if type(equipLoc) == "string" and equipLoc ~= "" then
        return equipLoc
    end
    return nil
end

local function GetPlayerClassKey()
    if GSI_ClassicData and GSI_ClassicData.GetPlayerClass then
        return GSI_ClassicData:GetPlayerClass()
    end
    return select(2, UnitClass("player")) or "WARRIOR"
end

local function ResolveEffectiveMode(class, specIndex, overrideMode)
    local isTankSpec = (class == "WARRIOR" and specIndex == 3)
                    or (class == "PALADIN" and specIndex == 2)
                    or (class == "DRUID" and specIndex == 2)
    local mode = overrideMode
    if not mode or mode == "default" then
        if isTankSpec then
            mode = (GearSetImproverDB and GearSetImproverDB.tankMode)
                or (GSI_Config and GSI_Config.TankMode)
                or "Survival"
        else
            mode = (GearSetImproverDB and GearSetImproverDB.weightMode)
                or (GSI_Config and GSI_Config.WeightMode)
                or "ST"
        end
    end
    if not isTankSpec and GSI_Config and GSI_Config.NormalizeWeightMode then
        mode = GSI_Config:NormalizeWeightMode(class, specIndex, mode)
    end
    return mode
end

function GSI_CompareEngine:ResetCache()
    cachedSetup = nil
    for k in pairs(cachedBaseScores) do
        cachedBaseScores[k] = nil
    end
    for k in pairs(cachedSlotLinks) do
        cachedSlotLinks[k] = nil
    end
    cachedOptVersion = -1
    cachedTooltipRev = -1
    -- which hand items are usable can change with level, skills and settings: sorted again when asked
    if self._ClearHandPool then self._ClearHandPool() end
end

-- A setup's score and whether every item of it had data (OptimizationEngine:EvaluateSetup's 2nd value; kept
-- apart from "x and y or 0" expressions, which drop it)
local function EvaluateSetupFull(setup, specIndex, effectiveMode)
    if not (GSI_OptimizationEngine and GSI_OptimizationEngine.EvaluateSetup) then return 0, true end
    local score, complete = GSI_OptimizationEngine:EvaluateSetup(setup, specIndex, effectiveMode)
    return score or 0, complete ~= false
end

local function EnsureSetupSnapshot(specIndex, effectiveMode)
    local optVer = (GSI_OptimizationEngine and GSI_OptimizationEngine._cacheVersion) or 0
    local tipRev = (GSI_TooltipCache and GSI_TooltipCache.revision) or 0
    local equipSlots = (GSI_OptimizationEngine and GSI_OptimizationEngine.EQUIP_SLOTS)
                    or (GSI_ClassicData and GSI_ClassicData.EQUIP_SLOTS)
                    or DEFAULT_EQUIP_SLOTS

    local needsRefresh = (cachedSetup == nil) or (optVer ~= cachedOptVersion) or (tipRev ~= cachedTooltipRev)
    local equipmentChanged = false

    for _, slotID in ipairs(equipSlots) do
        local curLink = (GetInventoryItemLink and GetInventoryItemLink("player", slotID)) or ""
        if cachedSlotLinks[slotID] ~= curLink then
            equipmentChanged = true
            needsRefresh = true
            break
        end
    end

    if equipmentChanged and GSI_ItemScore and GSI_ItemScore.ResetScores then
        -- the items' own scores were made in the gear worn before
        GSI_ItemScore:ResetScores()
    end
    if equipmentChanged and GSI_OptimizationEngine and GSI_OptimizationEngine.ResetCache then
        -- Sync OptimizationEngine BaselineCapCache if an equipment swap occurred silently
        GSI_OptimizationEngine:ResetCache()
        optVer = GSI_OptimizationEngine._cacheVersion or optVer
        tipRev = (GSI_TooltipCache and GSI_TooltipCache.revision) or tipRev
    end

    if needsRefresh then
        if not cachedSetup then
            cachedSetup = {}
        else
            for k in pairs(cachedSetup) do
                cachedSetup[k] = nil
            end
        end
        for k in pairs(cachedBaseScores) do
            cachedBaseScores[k] = nil
        end

        for _, slotID in ipairs(equipSlots) do
            local curLink = (GetInventoryItemLink and GetInventoryItemLink("player", slotID)) or ""
            cachedSlotLinks[slotID] = curLink
            if curLink ~= "" then
                cachedSetup[slotID] = { link = curLink, source = "equipped", slot = slotID }
            end
        end

        cachedOptVersion = optVer
        cachedTooltipRev = tipRev
    end

    local baseKey = tostring(specIndex) .. ":" .. tostring(effectiveMode) .. ":" .. GSI_ClassicData:GetLevel()
    local baseScore = cachedBaseScores[baseKey]
    local complete = true
    if baseScore == nil then
        baseScore, complete = EvaluateSetupFull(cachedSetup, specIndex, effectiveMode)
        -- a score missing an item that has not loaded is not kept (ItemData.lua resets caches when it arrives)
        if complete then cachedBaseScores[baseKey] = baseScore end
    end

    return cachedSetup, baseScore, complete
end

-- ------------------------------------------------------------
-- An Equipment Manager set as a setup, so a tooltip line for another spec
-- can compare the item with that spec's own gear instead of what is worn.
-- Slots the set ignores, holds nothing in, or holds an item the player no
-- longer has in, keep the worn item: a set saved before the player had a
-- weapon, a cloak or rings, or before a belt was sold, would otherwise make
-- every item for those slots look better by its whole score, or by more than
-- it is. A worn item the set already holds in another slot (a ring moved to
-- the other finger) is not counted twice. Each set item is looked up by its
-- item ID: worn first, then the bags, then the bank as last seen; found
-- nowhere, it is missing once the bank has been seen, else its plain link
-- stands for it.
-- Made anew for every comparison, so it holds the set's items where they
-- are now; only the bank's links are remembered (below), as the bank cannot
-- be read while it is closed.
-- ------------------------------------------------------------

-- ------------------------------------------------------------
-- The bank's gear as last seen. While the bank is closed a set item kept
-- there has no link, and its plain item link (by ID) has none of the item's
-- random stats ("... of the Bear"), bonus IDs or enchant: a set in the bank
-- scored weaker than the same set worn, and an item compared with it looked
-- better than it is. The links are kept per character in
-- GearSetImproverDB.bankLinks[guid][itemID], made anew whenever the bank is
-- open and changes.
-- ------------------------------------------------------------
local bankOpen = false

local function BankCharKey()
    local guid = UnitGUID and UnitGUID("player")
    if guid and guid ~= "" then return guid end
    return ((UnitName and UnitName("player")) or "?") .. "-" .. ((GetRealmName and GetRealmName()) or "")
end

local function BankLinks()
    local db = GearSetImproverDB
    local all = type(db) == "table" and db.bankLinks
    return type(all) == "table" and all[BankCharKey()] or nil
end

local function ScanBank()
    local CC = C_Container
    if not (bankOpen and CC and CC.GetContainerNumSlots and CC.GetContainerItemID and CC.GetContainerItemLink) then return end
    if type(GearSetImproverDB) ~= "table" then return end
    local byID, count = {}, 0
    local function ScanBag(bag)
        local okN, n = pcall(CC.GetContainerNumSlots, bag)
        for slot = 1, (okN and n) or 0 do
            local id = CC.GetContainerItemID(bag, slot)
            local link = id and not byID[id] and CC.GetContainerItemLink(bag, slot)
            local loc = link and GetItemEquipLoc(link)
            if loc and loc ~= "INVTYPE_NON_EQUIP" and loc ~= "INVTYPE_BAG" then
                byID[id] = link
                count = count + 1
            end
        end
    end
    ScanBag(_G.BANK_CONTAINER or -1)
    local lastBag = _G.NUM_TOTAL_EQUIPPED_BAG_SLOTS or _G.NUM_BAG_SLOTS or 4
    for bag = lastBag + 1, lastBag + (_G.NUM_BANKBAGSLOTS or 7) do
        ScanBag(bag)
    end

    local all = GearSetImproverDB.bankLinks
    if type(all) ~= "table" then
        all = {}
        GearSetImproverDB.bankLinks = all
    end
    local key = BankCharKey()
    local old = all[key]
    local same = type(old) == "table"
    if same then
        local oldCount = 0
        for id, link in pairs(old) do
            oldCount = oldCount + 1
            if byID[id] ~= link then same = false; break end
        end
        same = same and oldCount == count
    end
    if same then return end
    all[key] = byID
end

if CreateFrame then
    local bankEvents = CreateFrame("Frame")
    for _, e in ipairs({ "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "PLAYERBANKSLOTS_CHANGED", "BAG_UPDATE_DELAYED" }) do
        pcall(bankEvents.RegisterEvent, bankEvents, e)
    end
    bankEvents:SetScript("OnEvent", function(_, event)
        if event == "BANKFRAME_OPENED" then
            bankOpen = true
            ScanBank()
            -- the bank bags' contents can come a moment after the frame
            if C_Timer and C_Timer.After then C_Timer.After(0.5, ScanBank) end
        elseif event == "BANKFRAME_CLOSED" then
            bankOpen = false
        else
            ScanBank()
        end
    end)
end

local function IndexBagLinksByID()
    local byID = {}
    local CC = C_Container
    if not (CC and CC.GetContainerNumSlots and CC.GetContainerItemID and CC.GetContainerItemLink) then return byID end
    local lastBag = _G.NUM_TOTAL_EQUIPPED_BAG_SLOTS or _G.NUM_BAG_SLOTS or 4
    for bag = 0, lastBag do
        local okN, n = pcall(CC.GetContainerNumSlots, bag)
        for slot = 1, (okN and n) or 0 do
            local id = CC.GetContainerItemID(bag, slot)
            if id and not byID[id] then
                byID[id] = CC.GetContainerItemLink(bag, slot)
            end
        end
    end
    return byID
end

function GSI_CompareEngine:GetEquipmentSetItems(setID)
    local CE = C_EquipmentSet
    if not (CE and CE.GetItemIDs) then return nil end
    local okIds, ids = pcall(CE.GetItemIDs, setID)
    if not okIds or type(ids) ~= "table" then return nil end
    if CE.GetItemLocations then
        local ok, locations = pcall(CE.GetItemLocations, setID)
        if ok and type(locations) == "table" then return ids, locations end
    end
    return ids, {}
end

-- Random suffixes share an item ID. The equipment manager tracks their locations.
function GSI_CompareEngine:GetEquipmentSetItemLink(location, itemID)
    if type(location) ~= "number" or location <= 1 or not EquipmentManager_GetLocationData then return end
    local data = EquipmentManager_GetLocationData(location)
    if not (data and (data.isPlayer or data.isBank) and data.slot) then return end
    local ok, link, bag
    if data.isBags then
        local getLink = (C_Container and C_Container.GetContainerItemLink) or GetContainerItemLink
        bag = data.bag
        if not getLink or bag == nil then return end
        ok, link = pcall(getLink, bag, data.slot)
    elseif GetInventoryItemLink then
        ok, link = pcall(GetInventoryItemLink, "player", data.slot)
    end
    if ok and link and tonumber(link:match("item:(%d+)")) == itemID then
        return link, bag, data.slot
    end
end

-- Whether the Equipment Manager places a set item in the bank (read while the bank is closed: its link is
-- not, but the place is)
local function LocationInBank(location)
    if type(location) ~= "number" or location <= 1 or not EquipmentManager_GetLocationData then return false end
    local ok, data = pcall(EquipmentManager_GetLocationData, location)
    return ok and type(data) == "table" and data.isBank == true
end

local function BuildSetSetup(setID)
    local CE = C_EquipmentSet
    local ids, locations = GSI_CompareEngine:GetEquipmentSetItems(setID)
    if not ids then return nil end
    local ignored = {}
    if CE.GetIgnoredSlots then
        local okIg, ig = pcall(CE.GetIgnoredSlots, setID)
        if okIg and type(ig) == "table" then ignored = ig end
    end
    local equipSlots = (GSI_OptimizationEngine and GSI_OptimizationEngine.EQUIP_SLOTS)
                    or (GSI_ClassicData and GSI_ClassicData.EQUIP_SLOTS)
                    or DEFAULT_EQUIP_SLOTS
    local worn, wornByID = {}, {}
    for _, slotID in ipairs(equipSlots) do
        local link = GetInventoryItemLink and GetInventoryItemLink("player", slotID)
        if link then
            worn[slotID] = link
            local id = GetInventoryItemID and GetInventoryItemID("player", slotID)
            if id and not wornByID[id] then wornByID[id] = link end
        end
    end
    local bagByID = nil
    local setup = {}
    local open, setItemIDs = {}, {}
    for _, slotID in ipairs(equipSlots) do
        local id = ids[slotID]
        local link = nil
        if ignored[slotID] or not (type(id) == "number" and id > 1) then
            open[#open + 1] = slotID
        else
            setItemIDs[id] = true
            link = GSI_CompareEngine:GetEquipmentSetItemLink(locations[slotID], id)
            if not link and GetInventoryItemID and GetInventoryItemID("player", slotID) == id then
                link = worn[slotID]
            end
            link = link or wornByID[id]
            if not link then
                bagByID = bagByID or IndexBagLinksByID()
                link = bagByID[id]
            end
            local missing = false
            if not link then
                local bank = BankLinks()
                link = bank and bank[id]
                -- not worn, not in the bags and not in the bank as last seen: the player no longer has it
                -- (sold, destroyed), unless the Equipment Manager places it in the bank
                missing = (not link) and bank ~= nil and not LocationInBank(locations[slotID])
            end
            if missing then
                open[#open + 1] = slotID
            else
                link = link or select(2, GetItemInfo(id)) or ("item:" .. id)
            end
        end
        if link then
            setup[slotID] = { link = link, source = "equipped", slot = slotID }
        end
    end
    for _, slotID in ipairs(open) do
        local link = worn[slotID]
        local id = link and tonumber(link:match("item:(%d+)"))
        if link and not (id and setItemIDs[id]) then
            setup[slotID] = { link = link, source = "equipped", slot = slotID }
        end
    end
    return setup
end

-- The slots whose items can trade places are weighed as one: the rings, the
-- trinkets and the two hands (a two-hander against a one-hander and an
-- off-hand). Every other slot alone.
local PAIR_LEAD = {
    [INVSLOT_FINGER2] = INVSLOT_FINGER1,
    [INVSLOT_TRINKET2] = INVSLOT_TRINKET1,
    [INVSLOT_OFFHAND] = INVSLOT_MAINHAND,
}

-- The set of the spec played, brought up to the gear worn: a set falls behind
-- when the player puts on better gear without saving it again, and an item was
-- then compared with the set's older one (a new belt with the belt of twenty
-- levels ago). Each slot, or pair of slots, takes what is worn there when that
-- scores the setup higher; a set item stronger than the one worn (a riding
-- trinket or a fishing pole on for a while) stays. Returns the setup's score.
local function TakeStrongerWorn(setup, base, specIndex, effectiveMode)
    if not GetInventoryItemLink then return base end
    local equipSlots = (GSI_OptimizationEngine and GSI_OptimizationEngine.EQUIP_SLOTS)
                    or (GSI_ClassicData and GSI_ClassicData.EQUIP_SLOTS)
                    or DEFAULT_EQUIP_SLOTS
    local groups, order = {}, {}
    for _, slotID in ipairs(equipSlots) do
        local lead = PAIR_LEAD[slotID] or slotID
        if not groups[lead] then
            groups[lead] = {}
            order[#order + 1] = lead
        end
        table.insert(groups[lead], slotID)
    end
    for _, lead in ipairs(order) do
        local group = groups[lead]
        local worn, differs = {}, false
        for i, slotID in ipairs(group) do
            worn[i] = GetInventoryItemLink("player", slotID)
            if worn[i] ~= (setup[slotID] and setup[slotID].link) then differs = true end
        end
        if differs then
            local saved = {}
            for i, slotID in ipairs(group) do
                saved[i] = setup[slotID]
                setup[slotID] = worn[i] and { link = worn[i], source = "equipped", slot = slotID } or nil
            end
            local score, complete = EvaluateSetupFull(setup, specIndex, effectiveMode)
            if complete and score > base + 1e-6 then
                base = score
            else
                for i, slotID in ipairs(group) do setup[slotID] = saved[i] end
            end
        end
    end
    return base
end

-- Returns the set's setup and its score for specIndex / mode (nil when the
-- set does not exist). A slot the set cannot fill (ignored, saved empty, an
-- item the player no longer has) keeps the item worn, as putting the set on
-- leaves it; the spec played takes the stronger of its set and the gear worn.
function GSI_CompareEngine:GetSetSetup(setName, specIndex, overrideMode)
    if not setName or not (C_EquipmentSet and C_EquipmentSet.GetEquipmentSetID and C_EquipmentSet.GetItemIDs) then
        return nil
    end
    local setID = C_EquipmentSet.GetEquipmentSetID(setName)
    if not setID then return nil end
    local setup = BuildSetSetup(setID)
    if not setup then return nil end
    local effectiveMode = ResolveEffectiveMode(GetPlayerClassKey(), specIndex, overrideMode)
    -- complete is false while a set item has no data yet (in the bank, not seen this session): ItemData.lua
    -- asks the client for it and draws open tooltips anew when it arrives
    local base, complete = EvaluateSetupFull(setup, specIndex, effectiveMode)
    local active = GSI_StatWeights and GSI_StatWeights.GetActiveSpecIndex and GSI_StatWeights:GetActiveSpecIndex()
    if complete and specIndex == active then
        base = TakeStrongerWorn(setup, base, specIndex, effectiveMode)
    end
    return setup, base, complete
end

-- ------------------------------------------------------------
-- The other hand. A one-hander or an off-hand that takes a two-hander's
-- place leaves the other hand empty, and alone against the two-hander it
-- looked worse than the pair it makes: the two hands are compared together,
-- so the other one gets the best main hand or off-hand the player has (worn
-- or in the bags), as the two-hander is compared with both hands it frees.
-- The hand items are looked at again at most once a frame and after the bags
-- change; when they changed, bag ratings made with the old ones are dropped.
-- ------------------------------------------------------------
local HAND_LOCS = {
    INVTYPE_WEAPON = true, INVTYPE_WEAPONMAINHAND = true,
    INVTYPE_WEAPONOFFHAND = true, INVTYPE_SHIELD = true, INVTYPE_HOLDABLE = true,
}
local MAIN_HAND_LOCS = { INVTYPE_WEAPON = true, INVTYPE_WEAPONMAINHAND = true }
local PARTNER_TRIES = 3 -- the best few by their own score are tried in the setup

local handSig = nil     -- the hand items' links, sorted: nil until a comparison asked for them
local handItems = nil   -- { { link =, equipLoc = }, ... } worn and in the bags
local handPool = nil    -- [INVSLOT_MAINHAND] / [INVSLOT_OFFHAND] = the usable ones; nil: to make
local handPoolLevel = nil -- the level they are usable at
local handSigAt = nil   -- GetTime() of the last look
local partnerObj = { link = nil, source = "partner", slot = nil }
GSI_CompareEngine._ClearHandPool = function() handPool = nil end

-- Whether the spec counts an off-hand (OptimizationEngine:EvaluateSetup's rule): Cat and Bear Form none,
-- a shield tank only a shield, a class without Dual Wield no off-hand weapon
local function SpecUsesOffHand(class, specIndex)
    return not (class == "DRUID" and (specIndex == 2 or specIndex == 3))
end

local function OffHandCounts(ohLoc, class, specIndex, canDualWield)
    if not SpecUsesOffHand(class, specIndex) then return false end
    local isShieldTank = (class == "WARRIOR" and specIndex == 3) or (class == "PALADIN" and specIndex == 2)
    if isShieldTank and ohLoc ~= "INVTYPE_SHIELD" then return false end
    if (ohLoc == "INVTYPE_WEAPON" or ohLoc == "INVTYPE_WEAPONOFFHAND") and not canDualWield then return false end
    return true
end

local function ScanHandItems()
    local items, links = {}, {}
    local function Add(link)
        local loc = link and GetItemEquipLoc(link)
        if loc and HAND_LOCS[loc] then
            items[#items + 1] = { link = link, equipLoc = loc }
            links[#links + 1] = link
        end
    end
    if GetInventoryItemLink then
        Add(GetInventoryItemLink("player", INVSLOT_MAINHAND))
        Add(GetInventoryItemLink("player", INVSLOT_OFFHAND))
    end
    local CC = C_Container
    if CC and CC.GetContainerNumSlots and CC.GetContainerItemLink then
        local lastBag = _G.NUM_TOTAL_EQUIPPED_BAG_SLOTS or _G.NUM_BAG_SLOTS or 4
        for bag = 0, lastBag do
            local okN, n = pcall(CC.GetContainerNumSlots, bag)
            for slot = 1, (okN and n) or 0 do
                Add(CC.GetContainerItemLink(bag, slot))
            end
        end
    end
    table.sort(links)
    return table.concat(links, "\031"), items
end

local function ResetHandDependents()
    if GSI_ItemOverlay and GSI_ItemOverlay.ClearCache then
        pcall(GSI_ItemOverlay.ClearCache, GSI_ItemOverlay)
    end
end

local function RefreshHandItems(force)
    local now = (GetTime and GetTime()) or 0
    if handSig ~= nil and handSigAt == now and not force then return end
    handSigAt = now
    local sig, items = ScanHandItems()
    if sig ~= handSig then
        local hadOne = (handSig ~= nil)
        handSig, handItems, handPool = sig, items, nil
        if hadOne then
            -- not while a tooltip or a bag rating is being made with them
            if C_Timer and C_Timer.After then C_Timer.After(0, ResetHandDependents) else ResetHandDependents() end
        end
    end
end

local function GetHandPool()
    RefreshHandItems()
    local level = GSI_ClassicData:GetLevel()
    if not handPool or handPoolLevel ~= level then
        handPoolLevel = level
        local OE = GSI_OptimizationEngine
        handPool = { [INVSLOT_MAINHAND] = {}, [INVSLOT_OFFHAND] = {} }
        for _, it in ipairs(handItems or {}) do
            -- by link: a bag slot kept since could hold another item by now
            if not (OE and OE.IsItemUsableForPlayer) or OE:IsItemUsableForPlayer(it.link) then
                if MAIN_HAND_LOCS[it.equipLoc] then
                    table.insert(handPool[INVSLOT_MAINHAND], it)
                end
                if it.equipLoc ~= "INVTYPE_WEAPONMAINHAND" then
                    table.insert(handPool[INVSLOT_OFFHAND], it)
                end
            end
        end
    end
    return handPool
end

if CreateFrame then
    local handEvents = CreateFrame("Frame")
    if pcall(handEvents.RegisterEvent, handEvents, "BAG_UPDATE_DELAYED") then
        handEvents:SetScript("OnEvent", function()
            if handSig ~= nil then RefreshHandItems(true) end
        end)
    end
end

-- The best setup score with the other hand (partnerSlot) holding one of the player's items, or nil when
-- none fits. setupObjs already holds the compared item; the partner slot is put back as it was.
local function BestPairScore(setupObjs, partnerSlot, itemLink, class, specIndex, effectiveMode, canDualWield)
    local OE = GSI_OptimizationEngine
    local pool = GetHandPool()
    local list = pool and pool[partnerSlot]
    if not (OE and OE.EvaluateSetup and list and #list > 0) then return nil end

    local tries = {}
    local skippedSelf = false
    for _, it in ipairs(list) do
        if it.link == itemLink and not skippedSelf then
            skippedSelf = true -- the compared item itself (one copy): it is not in both hands
        elseif partnerSlot == INVSLOT_MAINHAND or OffHandCounts(it.equipLoc, class, specIndex, canDualWield) then
            tries[#tries + 1] = {
                link = it.link, equipLoc = it.equipLoc,
                score = (GSI_ItemScore and GSI_ItemScore:Calculate(it.link, specIndex, nil, effectiveMode, partnerSlot)) or 0,
            }
        end
    end
    -- equal scores in one order (the link), so the same comparison gives the same partner every time
    table.sort(tries, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        return a.link < b.link
    end)

    local saved = setupObjs[partnerSlot]
    local best = nil
    for i = 1, math.min(#tries, PARTNER_TRIES) do
        local t = tries[i]
        if not (OE.HasUniqueConflict and OE:HasUniqueConflict(t.link, setupObjs, partnerSlot, t.equipLoc)) then
            partnerObj.link = t.link
            setupObjs[partnerSlot] = partnerObj
            local ok, score = pcall(OE.EvaluateSetup, OE, setupObjs, specIndex, effectiveMode)
            setupObjs[partnerSlot] = saved
            if ok and type(score) == "number" and (best == nil or score > best) then best = score end
        end
    end
    partnerObj.link = nil
    return best
end

-- An item's own score in the gear it is compared in: a saved set's (setup), or the gear worn (nil)
local function ScoreIn(setup, link, specIndex, effectiveMode, slotID)
    return GSI_ItemScore and GSI_ItemScore:CalculateIn(setup, link, specIndex, nil, effectiveMode, slotID)
end

-- Compares itemLink against the best replacement slot in currentSetupObjs (or player's equipped gear).
-- Returns: bestEquippedLink, bestEquippedScore, bestNewScore, finalDelta, isUpgrade, bestSlotID, isLevelTooHigh, minLevel,
-- baseComplete. baseComplete is false when the gear compared with (the worn gear's score worked out here, or
-- currentSetupObjs scored without a baseFullScore) holds an item the client has no data for yet: that slot
-- counts as empty, so finalDelta is too high. A caller that passes baseFullScore knows itself whether it was.
-- anyArmorType permits lighter armor when Clean-up's separate filter includes it.
function GSI_CompareEngine:Compare(itemLink, currentSetupObjs, baseFullScore, overrideSpecIndex, overrideMode, anyArmorType)
    if not itemLink or itemLink == "" then
        return nil, nil, nil, nil, nil
    end

    if IsEquippableItemFn then
        local eq = IsEquippableItemFn(itemLink)
        if eq == false then
            return nil, nil, nil, nil, nil
        end
    end

    if GSI_OptimizationEngine and GSI_OptimizationEngine.IsItemUsableForPlayer then
        if not GSI_OptimizationEngine:IsItemUsableForPlayer(itemLink, nil, nil, true, nil, anyArmorType) then
            return nil, nil, nil, nil, nil
        end
    end

    local _, _, _, _, minLevel = GetItemInfo(itemLink)
    minLevel = minLevel or 0
    local playerLevel = UnitLevel("player") or 60
    local isLevelTooHigh = (minLevel > playerLevel)

    local equipLoc = GetItemEquipLoc(itemLink)
    if not equipLoc or equipLoc == "INVTYPE_NON_EQUIP" then
        return nil, nil, nil, nil, nil
    end

    local defaultSlot = GSI_ClassicData and GSI_ClassicData.EquipLocToSlot and GSI_ClassicData.EquipLocToSlot[equipLoc]
    if not defaultSlot then
        return nil, nil, nil, nil, nil
    end

    local class = GetPlayerClassKey()
    local specIndex = overrideSpecIndex or (GSI_StatWeights and GSI_StatWeights.GetActiveSpecIndex and GSI_StatWeights:GetActiveSpecIndex()) or 1
    local effectiveMode = ResolveEffectiveMode(class, specIndex, overrideMode)

    local newScore = ScoreIn(currentSetupObjs, itemLink, specIndex, effectiveMode, defaultSlot)
    if not newScore then
        return nil, nil, nil, nil, nil
    end

    local setupObjs = currentSetupObjs
    local baseScore = baseFullScore
    local baseComplete = true
    if not setupObjs then
        setupObjs, baseScore, baseComplete = EnsureSetupSnapshot(specIndex, effectiveMode)
    elseif baseScore == nil then
        baseScore, baseComplete = EvaluateSetupFull(setupObjs, specIndex, effectiveMode)
    end

    if not GSI_OptimizationEngine or not GSI_OptimizationEngine.EvaluateSetup then
        return nil, nil, nil, nil, nil
    end

    -- Prepare reusable hover item descriptor without stale fields
    reusableHoverObj.link = itemLink
    reusableHoverObj.source = "hover"
    reusableHoverObj.slot = nil

    local bestDelta = -math.huge
    local bestEquippedLink = nil
    local bestEquippedScore = 0
    local bestSlotID = nil
    local bestNewScore = newScore
    local dualWield = GSI_ClassicData and GSI_ClassicData.CanDualWield and GSI_ClassicData:CanDualWield()

    local function TestReplacement(slotID)
        if not slotID then return end

        -- Enforce Unique / Unique-Equipped / Unique-Equipped family rules via OptimizationEngine
        if GSI_OptimizationEngine.HasUniqueConflict then
            if GSI_OptimizationEngine:HasUniqueConflict(itemLink, setupObjs, slotID, equipLoc) then
                return
            end
        end

        local oldObj = setupObjs[slotID]
        local eqLink = oldObj and oldObj.link
        local eqScore = 0
        if eqLink then
            eqScore = ScoreIn(currentSetupObjs, eqLink, specIndex, effectiveMode, slotID) or 0
        end

        local savedOH = nil
        local savedMH = nil

        -- A one-hander or an off-hand in a two-hander's place: the other hand gets the player's best for it
        -- (in a hand the spec does not count, an off-hand gains nothing from a main hand beside it)
        local partnerSlot = nil
        if equipLoc ~= "INVTYPE_2HWEAPON" and (slotID == INVSLOT_MAINHAND or slotID == INVSLOT_OFFHAND) then
            local mhObj = setupObjs[INVSLOT_MAINHAND]
            if mhObj and mhObj.link and GetItemEquipLoc(mhObj.link) == "INVTYPE_2HWEAPON" then
                if slotID == INVSLOT_MAINHAND then
                    if SpecUsesOffHand(class, specIndex) then
                        partnerSlot = INVSLOT_OFFHAND
                    end
                elseif OffHandCounts(equipLoc, class, specIndex, dualWield) then
                    partnerSlot = INVSLOT_MAINHAND
                end
            end
        end

        if slotID == INVSLOT_MAINHAND and equipLoc == "INVTYPE_2HWEAPON" then
            savedOH = setupObjs[INVSLOT_OFFHAND]
            if savedOH and savedOH.link then
                eqScore = eqScore + (ScoreIn(currentSetupObjs, savedOH.link, specIndex, effectiveMode, INVSLOT_OFFHAND) or 0)
                if not eqLink then
                    eqLink = savedOH.link
                end
            end
        elseif slotID == INVSLOT_OFFHAND and setupObjs[INVSLOT_MAINHAND] then
            local mhLoc = GetItemEquipLoc(setupObjs[INVSLOT_MAINHAND].link)
            if mhLoc == "INVTYPE_2HWEAPON" then
                savedMH = setupObjs[INVSLOT_MAINHAND]
                if savedMH and savedMH.link then
                    eqScore = eqScore + (ScoreIn(currentSetupObjs, savedMH.link, specIndex, effectiveMode, INVSLOT_MAINHAND) or 0)
                    if not eqLink then
                        eqLink = savedMH.link
                    end
                end
            end
        end

        -- Mutate temporarily and protect restoration even if EvaluateSetup errors
        setupObjs[slotID] = reusableHoverObj
        if savedOH ~= nil then
            setupObjs[INVSLOT_OFFHAND] = nil
        end
        if savedMH ~= nil then
            setupObjs[INVSLOT_MAINHAND] = nil
        end

        local okEval, newFullScore = pcall(GSI_OptimizationEngine.EvaluateSetup, GSI_OptimizationEngine, setupObjs, specIndex, effectiveMode)
        if okEval and type(newFullScore) == "number" and partnerSlot then
            local okPair, pairScore = pcall(BestPairScore, setupObjs, partnerSlot, itemLink, class, specIndex,
                effectiveMode, dualWield)
            if okPair and type(pairScore) == "number" and pairScore > newFullScore then
                newFullScore = pairScore
            end
        end

        setupObjs[slotID] = oldObj
        if savedOH ~= nil then
            setupObjs[INVSLOT_OFFHAND] = savedOH
        end
        if savedMH ~= nil then
            setupObjs[INVSLOT_MAINHAND] = savedMH
        end

        if not okEval or type(newFullScore) ~= "number" then
            return
        end

        local delta = newFullScore - baseScore
        if bestSlotID == nil or delta > bestDelta + 1e-6 then
            bestDelta = delta
            bestEquippedLink = eqLink
            bestEquippedScore = eqScore
            bestSlotID = slotID
            if slotID == defaultSlot then
                bestNewScore = newScore
            else
                bestNewScore = ScoreIn(currentSetupObjs, itemLink, specIndex, effectiveMode, slotID) or newScore
            end
        end
    end

    if equipLoc == "INVTYPE_FINGER" or equipLoc == "INVTYPE_TRINKET" then
        -- Compare against the weaker ring or trinket (or empty slot) first so ties replace the weaker slot
        local slot1, slot2 = INVSLOT_FINGER1, INVSLOT_FINGER2
        if equipLoc == "INVTYPE_TRINKET" then
            slot1, slot2 = INVSLOT_TRINKET1, INVSLOT_TRINKET2
        end
        local obj1 = setupObjs[slot1]
        local obj2 = setupObjs[slot2]
        local sc1 = (obj1 and obj1.link) and (ScoreIn(currentSetupObjs, obj1.link, specIndex, effectiveMode, slot1) or 0) or -1
        local sc2 = (obj2 and obj2.link) and (ScoreIn(currentSetupObjs, obj2.link, specIndex, effectiveMode, slot2) or 0) or -1

        if sc1 <= sc2 then
            TestReplacement(slot1)
            TestReplacement(slot2)
        else
            TestReplacement(slot2)
            TestReplacement(slot1)
        end
    elseif equipLoc == "INVTYPE_WEAPON" then
        TestReplacement(INVSLOT_MAINHAND)
        local playerClass = (GSI_ClassicData and GSI_ClassicData.GetPlayerClass and GSI_ClassicData:GetPlayerClass()) or (UnitClass and select(2, UnitClass("player")))
        local isShieldTank = (playerClass == "WARRIOR" and specIndex == 3) or (playerClass == "PALADIN" and specIndex == 2)
        local canDW = GSI_ClassicData and GSI_ClassicData.CanDualWield and GSI_ClassicData:CanDualWield()
        if canDW and not isShieldTank then
            -- In a two-hander's place too: in the off-hand, beside the best main hand the player has
            local role = (GSI_StatWeights and GSI_StatWeights.GetRole and GSI_StatWeights:GetRole(specIndex, effectiveMode)) or "dps"
            local ohObj = setupObjs[INVSLOT_OFFHAND]
            local ohLoc = ohObj and ohObj.link and GetItemEquipLoc(ohObj.link)
            local protectShield = (role == "tank" and effectiveMode == "Survival" and ohLoc == "INVTYPE_SHIELD")
            if not protectShield then
                TestReplacement(INVSLOT_OFFHAND)
            end
        end
    elseif equipLoc == "INVTYPE_WEAPONOFFHAND" then
        local playerClass = (GSI_ClassicData and GSI_ClassicData.GetPlayerClass and GSI_ClassicData:GetPlayerClass()) or (UnitClass and select(2, UnitClass("player")))
        local isShieldTank = (playerClass == "WARRIOR" and specIndex == 3) or (playerClass == "PALADIN" and specIndex == 2)
        local canDW = GSI_ClassicData and GSI_ClassicData.CanDualWield and GSI_ClassicData:CanDualWield()
        if canDW and not isShieldTank then
            TestReplacement(INVSLOT_OFFHAND)
        else
            return nil, nil, nil, nil, nil
        end
    elseif equipLoc == "INVTYPE_2HWEAPON" then
        local playerClass = (GSI_ClassicData and GSI_ClassicData.GetPlayerClass and GSI_ClassicData:GetPlayerClass()) or (UnitClass and select(2, UnitClass("player")))
        local isShieldTank = (playerClass == "WARRIOR" and specIndex == 3) or (playerClass == "PALADIN" and specIndex == 2)
        if isShieldTank then
            return nil, nil, nil, nil, nil
        end
        TestReplacement(INVSLOT_MAINHAND)
    else
        TestReplacement(defaultSlot)
    end

    if not bestSlotID then
        return nil, 0, newScore, 0, false, nil, isLevelTooHigh, minLevel, baseComplete
    end

    local finalDelta = math.floor(bestDelta * 100 + 0.5) / 100
    return bestEquippedLink, bestEquippedScore, bestNewScore, finalDelta, (finalDelta > 0), bestSlotID, isLevelTooHigh,
        minLevel, baseComplete
end
