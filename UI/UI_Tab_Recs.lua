-- ============================================================
-- GearSetImprover - UI_Tab_Recs.lua (WoW Forever)
-- Recommendations: for each slot, the gear you can get in WoW Forever that
-- beats what you wear, scored by GSI for the active spec, with where it comes
-- from (boss and dungeon, quest, vendor, craft, reputation, PvP).
--
-- The items come from LibForeverItemData's Catalog (wowsims data: only what
-- Forever has; loot of raids opening on a date is marked). A quick sum of the
-- catalog's stats times the spec's weights (plus the procs of the gear and the
-- set bonus a piece completes with what you wear) picks the best candidates of
-- the slot; those are then scored with GSI itself (GSI_CompareEngine, against what
-- you wear) as the client loads their data, a few per frame.
-- Where an item drops (the boss, the dungeon or raid, and how often players saw
-- it drop) comes from LibForeverLoot where that library knows the item; the
-- catalog's drops stay for the items it does not know (ItemSources).
-- ============================================================

GSI_UI = GSI_UI or {}
local L = GSI_L

local GetItemInfo = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo or function() return nil end
local GetItemInfoInstant = (C_Item and C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant or function() return nil end
local BACKDROP_TEMPLATE = BackdropTemplateMixin and "BackdropTemplate" or nil

local CANDIDATES = 60   -- best by the quick sum, scored with GSI
local WEAPON_CANDIDATES = 200 -- weapons: the quick sum hardly sees procs
local SHOWN = 40        -- rows at most
local FRAME_MS = 8      -- time a frame spends on GSI scores (each is a full comparison with the gear worn)
local PER_TICK = 6      -- GSI scores per frame where the client has no profiling clock
local FIRST_DRAW_WAIT = 1 -- seconds the first draw of a list waits for items whose data the client still loads

-- The slots, in the character window's order: catalog item type (and hands
-- for weapons) -> the inventory slots it is compared in
local SLOTS = {
    { id = 1,  label = L["Head"],      types = { [1] = true } },
    { id = 2,  label = L["Neck"],      types = { [2] = true } },
    { id = 3,  label = L["Shoulders"], types = { [3] = true } },
    { id = 15, label = L["Back"],      types = { [4] = true } },
    { id = 5,  label = L["Chest"],     types = { [5] = true } },
    { id = 9,  label = L["Wrists"],    types = { [6] = true } },
    { id = 10, label = L["Hands"],     types = { [7] = true } },
    { id = 6,  label = L["Waist"],     types = { [8] = true } },
    { id = 7,  label = L["Legs"],      types = { [9] = true } },
    { id = 8,  label = L["Feet"],      types = { [10] = true } },
    { id = 11, label = L["Rings"],     types = { [11] = true }, also = 12 },
    { id = 13, label = L["Trinkets"],  types = { [12] = true }, also = 14 },
    { id = 16, label = L["Main Hand"], types = { [13] = true }, hands = { [1] = true, [2] = true, [4] = true } },
    { id = 17, label = L["Off Hand"],  types = { [13] = true }, hands = { [3] = true }, dualWield = true },
    { id = 18, label = L["Ranged"],    types = { [14] = true } },
    -- not a slot: the items of the wish list (Features/WishList.lua), from every slot
    { id = "wish", label = L["Wish list"], wish = true },
}

local STAR = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1"

-- Source kinds for the filter, ticked freely; "all" ticks or clears every one, "world": the catalog knows no source
-- (world drops, BoE)
local KINDS = {
    { "all", L["All sources"] }, { "d", L["Drop"] }, { "q", L["Quest"] }, { "v", L["Vendor"] },
    { "c", L["Crafted"] }, { "r", L["Reputation"] }, { "p", L["PvP"] }, { "world", L["World drop"] },
}
local LEVELS = { { "mine", L["Up to my level"] }, { "plus5", L["Up to 5 levels above"] }, { "any", L["Any level"] } }

local PROFESSIONS = { [1] = L["Alchemy"], [2] = L["Blacksmithing"], [3] = L["Enchanting"], [4] = L["Engineering"],
    [8] = L["Leatherworking"], [9] = L["Mining"], [10] = L["Skinning"], [11] = L["Tailoring"] }

local function LFID() return LibStub and LibStub("LibForeverItemData-1.0", true) end
-- The newest copy of LibForeverLoot any addon loaded (GSI embeds one: Libs\LibForeverLoot)
local function LFL() return LibStub and LibStub("LibForeverLoot-1.0", true) end

local function State()
    if not GearSetImproverDB then GearSetImproverDB = {} end
    GearSetImproverDB.recs = GearSetImproverDB.recs or {}
    local s = GearSetImproverDB.recs
    s.slot = s.slot or 1
    -- hideKinds: the source kinds left out of the list (empty: all of them shown). Before, one kind was picked
    -- (s.kind): the others start hidden.
    if not s.hideKinds then
        s.hideKinds = {}
        if s.kind and s.kind ~= "all" then
            for _, v in ipairs(KINDS) do
                if v[1] ~= "all" and v[1] ~= s.kind then s.hideKinds[v[1]] = true end
            end
        end
    end
    s.kind = nil
    s.level = s.level or "mine"
    return s
end

-- The names of the source kinds shown, and whether that is every one of them
local function ShownKinds(st)
    local names, all = {}, true
    for _, v in ipairs(KINDS) do
        if v[1] ~= "all" then
            if st.hideKinds[v[1]] then all = false else names[#names + 1] = v[2] end
        end
    end
    return names, all
end

-- A kind ticked or cleared; "all": every kind ticked, or cleared when they all were
local function ToggleKind(k)
    local st = State()
    if k == "all" then
        local _, all = ShownKinds(st)
        wipe(st.hideKinds)
        if all then
            for _, v in ipairs(KINDS) do
                if v[1] ~= "all" then st.hideKinds[v[1]] = true end
            end
        end
    else
        st.hideKinds[k] = (not st.hideKinds[k]) or nil
    end
end

-- ------------------------------------------------------------
-- Names of sources in the client's language where it knows them
-- ------------------------------------------------------------

local function ZoneName(cat, id)
    if not id or id == 0 then return nil end
    if C_Map and C_Map.GetAreaInfo then
        local ok, n = pcall(C_Map.GetAreaInfo, id)
        if ok and type(n) == "string" and n ~= "" then return n end
    end
    return cat.zone[id]
end

local function QuestName(cat, id)
    if C_QuestLog and C_QuestLog.GetTitleForQuestID then
        local ok, n = pcall(C_QuestLog.GetTitleForQuestID, id)
        if ok and type(n) == "string" and n ~= "" then return n end
    end
    return cat.quest[id] or ("#" .. tostring(id))
end

local function FactionName(cat, id)
    if C_Reputation and C_Reputation.GetFactionDataByID then
        local ok, d = pcall(C_Reputation.GetFactionDataByID, id)
        if ok and type(d) == "table" and d.name and d.name ~= "" then return d.name end
    end
    if GetFactionInfoByID then
        local ok, n = pcall(GetFactionInfoByID, id)
        if ok and type(n) == "string" and n ~= "" then return n end
    end
    return cat.faction[id]
end

local function Join(a, b)
    if a and b and a ~= b then return a .. " — " .. b end
    return a or b or ""
end

-- How often players saw an item drop, as a line ends: " (40%)", " (12.5%)"; nothing where nobody has seen it drop
local function ChanceText(chance)
    if not chance then return "" end
    if chance < 0.05 then return " (<0.1%)" end
    return " (" .. (string.format("%.1f", chance):gsub("%.0$", "")) .. "%)"
end

-- A drop LibForeverLoot knows as a line: "Drop: Taragaman the Hungerer — Ragefire Chasm (40%)". Its shared record
-- (loot several of the instance's bosses drop) and its trash record (what only the other creatures drop) are named
-- here: the library calls them "Shared" and "Trash" in English.
local function LootText(lfl, s)
    local kind = s.boss.kind
    local who = (kind == "shared" and L["Several bosses"]) or (kind == "trash" and L["Trash mobs"]) or lfl:GetBossName(s.boss)
    local where = s.instance and lfl:GetInstanceName(s.instance)
    return L["Drop"] .. ": " .. Join(who, where) .. ChanceText(s.chance)
end

-- One source as a line: "Drop: Emperor Dagran Thaurissan — Blackrock Depths"
local function SourceText(cat, s, lfl)
    local k = s[1]
    if k == "d" then
        if s.boss and lfl then return LootText(lfl, s) end
        return L["Drop"] .. ": " .. Join(cat.npc[s[2]], ZoneName(cat, s[3]))
    elseif k == "q" then
        return L["Quest"] .. ": " .. Join(QuestName(cat, s[2]), ZoneName(cat, s[3]))
    elseif k == "v" then
        return L["Vendor"] .. ": " .. Join(cat.npc[s[2]], ZoneName(cat, s[3]))
    elseif k == "c" then
        return L["Crafted"] .. ": " .. (PROFESSIONS[s[2]] or L["Crafting"])
    elseif k == "r" then
        local standing = _G["FACTION_STANDING_LABEL" .. tostring(s[3] or 0)]
        return L["Reputation"] .. ": " .. Join(FactionName(cat, s[2]), standing)
    elseif k == "p" then
        return L["PvP"]
    end
    return ""
end

-- ------------------------------------------------------------
-- Candidates
-- ------------------------------------------------------------

local function PlayerFaction()
    local f = UnitFactionGroup and UnitFactionGroup("player")
    return (f == "Alliance" and 1) or (f == "Horde" and 2) or 0
end

-- Where an item drops by LibForeverLoot, the likeliest first, as sources of the kind "d" with the library's boss and
-- instance records and the chance (percent, nil where nobody has seen it drop); nil when it knows no drop of the item
local function LootDrops(lfl, id)
    if not (lfl and lfl.GetItemSources) then return nil end
    local ok, list = pcall(lfl.GetItemSources, lfl, id)
    if not ok or type(list) ~= "table" or #list == 0 then return nil end
    local out = {}
    for i, s in ipairs(list) do
        out[i] = { "d", boss = s.boss, instance = s.instance, chance = s.chance }
    end
    return out
end

-- A catalog drop from a creature LibForeverLoot lists as a boss with no loot yet: the library has nothing to put in
-- its place (a boss whose loot it keeps in the instance's shared record has its loot there)
local function NoLootYet(lfl, npc)
    local boss = lfl.GetBossByCreature and lfl:GetBossByCreature(npc)
    return boss and boss.loot and #boss.loot == 0 and not boss.inShared
end

-- An item's sources: the catalog's, with its drops replaced by LibForeverLoot's when the library knows the item.
-- The library's drops (bosses, rares, chests, the loot several bosses share, the trash's) take the place of the
-- catalog's first drop, or come after the catalog's other sources when it has none (a quest reward stays first). A
-- catalog drop stays only where the library has no loot of that boss yet.
local function ItemSources(e, id, lfl)
    local drops = LootDrops(lfl, id)
    if not drops then return e.src end
    local out, placed = {}, false
    for _, s in ipairs(e.src or {}) do
        if s[1] == "d" then
            if not placed then
                for _, d in ipairs(drops) do out[#out + 1] = d end
                placed = true
            end
            if NoLootYet(lfl, s[2]) then out[#out + 1] = s end
        else
            out[#out + 1] = s
        end
    end
    if not placed then
        for _, d in ipairs(drops) do out[#out + 1] = d end
    end
    return out
end

-- The item's sources the character can use (the other faction's vendors and quests left out)
local function OwnSources(all, side)
    if not all then return nil end
    local out = {}
    for _, s in ipairs(all) do
        local sSide = (s[1] == "q" or s[1] == "v") and s[4] or (s[1] == "r" and s[4]) or 0
        if not sSide or sSide == 0 or side == 0 or sSide == side then out[#out + 1] = s end
    end
    return out
end

-- The Use and proc effects of a piece of gear in the quick sum (GSI_ItemScore:GetGearEffectScore), for the spec
-- played: a function (id, entry) -> score, or nil. Weapons (catalog type 13) and ranged weapons (14) by their kind,
-- for the procs the spec fires with them.
local EFFECT_SLOT_OF_TYPE = { [13] = "INVTYPE_WEAPON", [14] = "INVTYPE_RANGED" }
local function EffectScorer(w)
    local IS = GSI_ItemScore
    if not (IS and IS.GetGearEffectScore and IS.EffectTriggers and GSI_StatWeights and GSI_StatWeights.GetRole) then
        return nil
    end
    local class = (GSI_ClassicData and GSI_ClassicData.GetPlayerClass and GSI_ClassicData:GetPlayerClass())
        or select(2, UnitClass("player"))
    local spec = GSI_StatWeights:GetActiveSpecIndex()
    local role = GSI_StatWeights:GetRole()
    return function(id, e)
        local triggers = IS:EffectTriggers(class, spec, role, EFFECT_SLOT_OF_TYPE[e.t])
        return IS:GetGearEffectScore("item:" .. id, w, role, triggers) or 0
    end
end

-- The set bonus a piece of a set (the catalog's set) would complete with the pieces worn in the other slots
-- (GSI_SetBonus:GetNextPieceScoreByID: its stats and what it does beyond them, as the full score counts it), in the
-- quick sum: a function (id, entry) -> score, or nil. Kept per set, as a slot's candidates share it, apart from an
-- item worn now (it does not count itself).
local function SetScorer(w, slot)
    local SB = GSI_SetBonus
    if not (SB and SB.GetNextPieceScoreByID and GSI_StatWeights and GSI_StatWeights.GetRole) then return nil end
    local role = GSI_StatWeights:GetRole()
    local slots = { slot.id, slot.also }
    local worn = {}
    for s = 1, 19 do
        local id = GetInventoryItemID and GetInventoryItemID("player", s)
        if id then worn[id] = true end
    end
    local bySet = {}
    return function(id, e)
        local key = worn[id] and (e.set .. ":" .. id) or e.set
        local v = bySet[key]
        if v == nil then
            local ok, score = pcall(SB.GetNextPieceScoreByID, SB, e.set, id, slots, w, role)
            v = (ok and type(score) == "number") and score or 0
            bySet[key] = v
        end
        return v
    end
end

local function QuickScore(e, w, id, effects, sets)
    local v = 0
    for k, x in pairs(e.s or {}) do v = v + x * (w[k] or 0) end
    if e.dps then
        -- bows, guns, crossbows, thrown, wands count by the ranged weapon weight
        local dpsW = (e.t == 14) and (w.RangedDPS or 0) or (w.WeaponDamage or 0)
        v = v + e.dps * dpsW
    end
    if effects and e.t ~= 12 then v = v + effects(id, e) end
    if sets and e.set then v = v + sets(id, e) end
    return v
end

-- The slot's candidates: { id, quick, src, opens }, best quick score first
local function Collect(slot, st)
    local lib = LFID()
    local cat = lib and lib.Catalog
    if not cat then return {}, 0 end
    local w = (GSI_StatWeights and GSI_StatWeights.GetWeightsReadOnly and GSI_StatWeights:GetWeightsReadOnly()) or {}
    local level = UnitLevel("player") or 60
    local maxLevel = (st.level == "any" and 999) or (st.level == "plus5" and level + 5) or level
    local _, _, classID = UnitClass("player")
    local side = PlayerFaction()
    local now = (GetServerTime and GetServerTime()) or time()
    local dual = slot.dualWield and GSI_ClassicData and GSI_ClassicData.CanDualWield and GSI_ClassicData:CanDualWield()
    local hide = st.hideKinds
    local _, allKinds = ShownKinds(st)
    local lfl = LFL()
    local effects = EffectScorer(w)
    local sets = SetScorer(w, slot)
    local list, total = {}, 0
    for id, e in pairs(cat.items) do
        local fits = slot.types[e.t] and (not slot.hands or slot.hands[e.h or 0] or (dual and e.h == 2))
        if fits and (e.r or 0) <= maxLevel and not (st.hideLater and e.o and e.o > now) then
            local classOK = true
            if e.c then
                classOK = false
                for _, c in ipairs(e.c) do if c == classID then classOK = true end end
            end
            if classOK then
                local all = ItemSources(e, id, lfl)
                local src = OwnSources(all, side)
                -- shown when any of its sources is of a ticked kind
                local kindOK = allKinds or (not hide.world and not (all and #all > 0))
                if not kindOK and src then
                    for _, s in ipairs(src) do
                        if not hide[s[1]] then kindOK = true; break end
                    end
                end
                -- every source of it belongs to the other faction: not for this character
                if kindOK and not (all and #all > 0 and src and #src == 0) then
                    local usable = true
                    if GSI_OptimizationEngine and GSI_OptimizationEngine.IsItemUsableForPlayer then
                        -- armor, weapon and shield rules only: the tooltip check runs in the GSI comparison, a few
                        -- items per frame (a scan here for every item of the slot stalled the game)
                        local ok, u = pcall(GSI_OptimizationEngine.IsItemUsableForPlayer, GSI_OptimizationEngine, "item:" .. id, nil, nil, true, true)
                        usable = (not ok) or u ~= false
                    end
                    if usable then
                        total = total + 1
                        list[#list + 1] = { id = id, quick = QuickScore(e, w, id, effects, sets), src = src, entry = e,
                            opens = (e.o and e.o > now) and e.o or nil }
                    end
                end
            end
        end
    end
    -- equal sums keep one order (the item ID): table.sort is not stable, and the cut below keeps the first ones
    table.sort(list, function(a, b)
        if a.quick ~= b.quick then return a.quick > b.quick end
        return a.id < b.id
    end)
    -- Trinkets are mostly their Use and proc effects, which the catalog's stats leave out, and relics have no stats at
    -- all: all of them are scored with GSI (there are few). Weapons keep more: their quick sum is mostly their DPS, so
    -- a weapon worth more than its stats and DPS falls behind plain high-DPS PvP weapons it beats in the full score
    -- (the procs LibForeverTrinketData values are in the quick sum, other effects are not).
    if not (slot.types[12] or slot.types[14]) then
        local keep = slot.types[13] and WEAPON_CANDIDATES or CANDIDATES
        for i = #list, keep + 1, -1 do list[i] = nil end
    end
    return list, total
end

-- The wish list's items as candidates, with their sources as the catalog and LibForeverLoot give them now (the
-- lines kept when each was starred where the catalog does not know it)
local function WishCandidates(cat, lfl)
    local list = {}
    local WL = GSI_WishList
    if not WL then return list, 0 end
    local side = PlayerFaction()
    local now = (GetServerTime and GetServerTime()) or time()
    for _, w in ipairs(WL:Items()) do
        local e = cat.items[w.id]
        list[#list + 1] = {
            id = w.id, entry = e or { q = w.quality, r = 0 }, wishSlot = w.slot, srcLines = w.src,
            src = e and OwnSources(ItemSources(e, w.id, lfl), side) or nil,
            opens = (e and e.o and e.o > now) and e.o or nil,
        }
    end
    return list, #list
end

-- ------------------------------------------------------------
-- GSI scores of the candidates, as their data loads
-- ------------------------------------------------------------

local scoreCache = {}

local function ClearScores()
    wipe(scoreCache)
end
GSI_UI.ClearRecommendationScores = ClearScores

-- { delta, score, base } once the client has the item, false when it cannot be compared, nil while it loads
local function Score(id)
    local c = scoreCache[id]
    if c ~= nil then return c end
    local name, link = GetItemInfo(id)
    if not name then
        if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
        return nil
    end
    c = false
    if GSI_CompareEngine and GSI_CompareEngine.Compare then
        local ok, _, base, score, delta = pcall(GSI_CompareEngine.Compare, GSI_CompareEngine, link)
        if ok and type(delta) == "number" then c = { delta = delta, score = score or 0, base = base or 0 } end
    end
    scoreCache[id] = c
    return c
end

-- ------------------------------------------------------------
-- The tab
-- ------------------------------------------------------------

local openRecsMenus = {}
local recsBackdrop

local function CloseRecsMenus()
    for _, m in ipairs(openRecsMenus) do
        if m and m:IsShown() then m:Hide() end
    end
    if recsBackdrop then recsBackdrop:Hide() end
end

local function EnsureRecsBackdrop()
    if recsBackdrop then return recsBackdrop end
    recsBackdrop = CreateFrame("Button", "GSI_RecsDropdownBackdrop", UIParent)
    recsBackdrop:SetFrameStrata("FULLSCREEN_DIALOG")
    recsBackdrop:SetFrameLevel(450)
    recsBackdrop:SetAllPoints(UIParent)
    recsBackdrop:EnableMouse(true)
    recsBackdrop:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    recsBackdrop:SetScript("OnClick", CloseRecsMenus)
    recsBackdrop:Hide()
    return recsBackdrop
end

local function LayoutDropdownLabel(btn)
    local fs = btn.GetFontString and btn:GetFontString()
    if not fs then return end
    fs:ClearAllPoints()
    if btn.check then
        -- beside the box, whatever width the window's style gives it
        fs:SetPoint("LEFT", btn.check, "RIGHT", 6, 0)
    else
        fs:SetPoint("LEFT", btn, "LEFT", 8, 0)
    end
    if btn.arrow then
        fs:SetPoint("RIGHT", btn.arrow, "LEFT", -3, 0)
    else
        fs:SetPoint("RIGHT", btn, "RIGHT", -6, 0)
    end
    if fs.SetJustifyH then fs:SetJustifyH("LEFT") end
    if fs.SetWordWrap then fs:SetWordWrap(false) end
end

-- Whether the button's text fits beside its arrow
local function LabelFits(btn)
    local fs = btn.GetFontString and btn:GetFontString()
    if not fs then return true end
    local w = (fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth()) or fs:GetStringWidth()
    return w <= btn:GetWidth() - 8 - (btn.arrow and 23 or 6)
end

-- A dropdown of values ({ value, text }): model.isOn(value) and model.pick(value); model.label() gives the
-- button's text and a shorter one for when it does not fit (without it: the text of the value that is on);
-- model.multi: the values are checkboxes, the menu stays open while they are ticked; model.tipLines() adds lines
-- to the button's tooltip.
local function DropdownButton(parent, width, values, model, tip)
    local T = GSI_UI.THEME
    local b = CreateFrame("Button", nil, parent, BACKDROP_TEMPLATE)
    b:SetSize(width, 24)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    local function Label()
        if model.label then return model.label() end
        for _, v in ipairs(values) do if model.isOn(v[1]) then return v[2] end end
        return values[1][2]
    end

    local itemH, itemGap, pad = 24, 2, 4
    local menu = CreateFrame("Frame", nil, UIParent, BACKDROP_TEMPLATE)
    menu:SetSize(width, pad * 2 + #values * itemH + math.max(0, #values - 1) * itemGap)
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:SetFrameLevel(500)
    menu:SetClampedToScreen(true)
    menu:EnableMouse(true)
    menu:Hide()
    GSI_UI:SkinFrame(menu, T.bgCardBottom, true)
    openRecsMenus[#openRecsMenus + 1] = menu

    local menuItems = {}
    for i, v in ipairs(values) do
        local item = CreateFrame("Button", nil, menu, BACKDROP_TEMPLATE)
        item:SetSize(width - pad * 2, itemH)
        item:SetPoint("TOP", menu, "TOP", 0, -pad - (i - 1) * (itemH + itemGap))
        item:SetFrameLevel(510)
        item:EnableMouse(true)
        item:RegisterForClicks("LeftButtonUp")
        GSI_UI:SkinButton(item, v[2], "SECONDARY")
        if model.multi then
            -- the box only shows the state: the whole row takes the click
            local cb = CreateFrame("CheckButton", nil, item, "UICheckButtonTemplate")
            cb:SetSize(22, 22)
            cb:SetPoint("LEFT", item, "LEFT", 3, 0)
            cb:EnableMouse(false)
            if GSI_UI.SkinCheckbox then GSI_UI:SkinCheckbox(cb) end
            item.check = cb
        end
        LayoutDropdownLabel(item)
        item._val = v[1]
        item:SetScript("OnClick", function()
            if not model.multi then CloseRecsMenus() end
            model.pick(v[1])
            b:Refresh()
        end)
        menuItems[i] = item
    end

    local function RefreshMenuSelection()
        for _, item in ipairs(menuItems) do
            if item.check then
                item.check:SetChecked(model.isOn(item._val) and true or false)
            else
                GSI_UI:SkinButton(item, item:GetText(), model.isOn(item._val) and "PRIMARY" or "SECONDARY")
                LayoutDropdownLabel(item)
            end
        end
    end

    function b:Refresh()
        local text, short = Label()
        self:SetText(text)
        LayoutDropdownLabel(self)
        if short and not LabelFits(self) then
            self:SetText(short)
            LayoutDropdownLabel(self)
        end
        if menu:IsShown() then
            RefreshMenuSelection()
        end
    end

    menu:HookScript("OnShow", function()
        if b.arrow then b.arrow:SetExpanded(true) end
        EnsureRecsBackdrop():Show()
    end)
    menu:HookScript("OnHide", function()
        if b.arrow then b.arrow:SetExpanded(false) end
        local anyOpen = false
        for _, m in ipairs(openRecsMenus) do
            if m and m:IsShown() then anyOpen = true; break end
        end
        if not anyOpen and recsBackdrop then recsBackdrop:Hide() end
    end)

    b:SetScript("OnClick", function(self)
        if menu:IsShown() then
            CloseRecsMenus()
            return
        end
        CloseRecsMenus()
        RefreshMenuSelection()
        menu:ClearAllPoints()
        menu:SetPoint("TOPLEFT", self, "BOTTOMLEFT", 0, -2)
        menu:Show()
    end)
    b:SetScript("OnEnter", function(self)
        if menu:IsShown() then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine(tip, 1, 1, 1)
        for _, line in ipairs(model.tipLines and model.tipLines() or {}) do
            GameTooltip:AddLine(line, 0.9, 0.9, 0.9)
        end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)

    GSI_UI:SkinButton(b, (Label()), "SECONDARY")
    b.arrow = GSI_UI:CreateChevron(b, 14)
    b.arrow:SetPoint("RIGHT", b, "RIGHT", -6, 0)
    b:Refresh()
    return b
end

function GSI_UI:DrawRecommendations(parent)
    local T = self.THEME
    local st = State()

    local title = self:CreateText(parent, "TITLE", L["Gear to get"], "LEFT")
    title:SetPoint("TOPLEFT", 16, -16)
    local sub = self:CreateText(parent, "SMALL", L["Gear you can get in WoW Forever that beats what you wear, scored for your spec, and where it comes from."], "LEFT")
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
    sub:SetPoint("RIGHT", parent, "RIGHT", -20, 0)
    sub:SetWordWrap(true)

    -- Slots on the left
    parent.slotButtons = {}
    local prev
    for i, slot in ipairs(SLOTS) do
        local b = CreateFrame("Button", nil, parent)
        b:SetSize(140, 28)
        if prev then b:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -2) else b:SetPoint("TOPLEFT", sub, "BOTTOMLEFT", -2, -12) end
        b.bg = b:CreateTexture(nil, "BACKGROUND")
        b.bg:SetAllPoints()
        b.bg:SetColorTexture(1, 1, 1, 1)
        b.bg:SetVertexColor(0, 0, 0, 0)
        b.pill = b:CreateTexture(nil, "OVERLAY")
        b.pill:SetSize(self:PP(3), 20)
        b.pill:SetPoint("LEFT", 0, 0)
        b.pill:SetColorTexture(unpack(T.accent))
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetSize(22, 22)
        b.icon:SetPoint("LEFT", 6, 0)
        b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        b.text = self:CreateText(b, "BODY", slot.label, "LEFT")
        b.text:SetPoint("LEFT", b.icon, "RIGHT", 8, 0)
        b.text:SetPoint("RIGHT", b, "RIGHT", -4, 0)
        b.text:SetWordWrap(false)
        b.slot = slot
        b:SetScript("OnClick", function()
            State().slot = slot.id
            GSI_UI:UpdateRecommendations(parent, true)
        end)
        b:SetScript("OnEnter", function(self) if State().slot ~= slot.id then self.bg:SetVertexColor(1, 1, 1, 0.04) end end)
        b:SetScript("OnLeave", function(self) if State().slot ~= slot.id then self.bg:SetVertexColor(0, 0, 0, 0) end end)
        parent.slotButtons[i] = b
        prev = b
    end

    -- Filters on top of the list (2 clean rows so German labels never overflow)
    local filters = CreateFrame("Frame", nil, parent)
    filters:SetPoint("TOPLEFT", sub, "BOTTOMLEFT", 156, -12)
    filters:SetPoint("RIGHT", parent, "RIGHT", -20, 0)
    filters:SetHeight(52)
    local kindBtn = DropdownButton(filters, 170, KINDS, {
        multi = true,
        label = function()
            local names, all = ShownKinds(State())
            if all then return L["All sources"] end
            if #names == 0 then return L["No sources"] end
            return table.concat(names, ", "), string.format(L["Sources: %d of %d"], #names, #KINDS - 1)
        end,
        isOn = function(v)
            if v == "all" then return select(2, ShownKinds(State())) end
            return not State().hideKinds[v]
        end,
        pick = function(v) ToggleKind(v); GSI_UI:UpdateRecommendations(parent, true) end,
        tipLines = function()
            local names, all = ShownKinds(State())
            return (not all) and names or nil
        end,
    }, L["Where it comes from"])
    kindBtn:SetPoint("TOPLEFT", filters, "TOPLEFT", 0, 0)
    local levelBtn = DropdownButton(filters, 170, LEVELS, {
        isOn = function(v) return State().level == v end,
        pick = function(v) State().level = v; GSI_UI:UpdateRecommendations(parent, true) end,
    }, L["Required level"])
    levelBtn:SetPoint("LEFT", kindBtn, "RIGHT", 6, 0)
    if parent.HookScript then
        parent:HookScript("OnHide", CloseRecsMenus)
    end
    local later = CreateFrame("CheckButton", nil, filters, "UICheckButtonTemplate")
    later:SetSize(28, 20)
    later:SetPoint("TOPLEFT", filters, "TOPLEFT", 0, -30)
    if self.SkinCheckbox then self:SkinCheckbox(later) end
    later.label = self:CreateText(later, "SMALL", L["Hide raids not open yet"], "LEFT")
    later.label:SetPoint("LEFT", later, "RIGHT", 8, 0)
    later.label:SetPoint("RIGHT", filters, "RIGHT", 0, 0)
    later.label:SetWordWrap(false)
    later:SetChecked(st.hideLater and true or false)
    later:SetScript("OnClick", function(cb)
        State().hideLater = cb:GetChecked() and true or nil
        GSI_UI:UpdateRecommendations(parent, true)
    end)
    parent.filterButtons = { kindBtn, levelBtn }
    parent.slotFilters = { kindBtn, levelBtn, later }

    -- In the wish list: the auction house search and the on-screen list instead of the filters
    local ah = CreateFrame("Button", nil, filters, BACKDROP_TEMPLATE)
    ah:SetSize(220, 24)
    ah:SetPoint("TOPLEFT", filters, "TOPLEFT", 0, 0)
    self:SkinButton(ah, L["Search in Auctionator"], "SECONDARY")
    ah:SetScript("OnClick", function() if GSI_WishList then GSI_WishList:SearchAuctionator() end end)
    ah:SetScript("OnEnter", function(b)
        GameTooltip:SetOwner(b, "ANCHOR_BOTTOM")
        GameTooltip:AddLine(L["Search in Auctionator"], 1, 1, 1)
        GameTooltip:AddLine(L["Searches the items of your wish list that can be bought, in Auctionator's Shopping tab."], 0.8, 0.8, 0.8, true)
        if not (GSI_WishList and GSI_WishList:CanSearchAuctions()) then
            GameTooltip:AddLine(L["Open the auction house, with Auctionator loaded."], 1, 0.6, 0.2, true)
        end
        GameTooltip:Show()
    end)
    ah:SetScript("OnLeave", function() GameTooltip:Hide() end)
    local track = CreateFrame("CheckButton", nil, filters, "UICheckButtonTemplate")
    track:SetSize(28, 20)
    track:SetPoint("TOPLEFT", filters, "TOPLEFT", 0, -30)
    if self.SkinCheckbox then self:SkinCheckbox(track) end
    track.label = self:CreateText(track, "SMALL", L["Show the wish list on screen"], "LEFT")
    track.label:SetPoint("LEFT", track, "RIGHT", 8, 0)
    track.label:SetPoint("RIGHT", filters, "RIGHT", 0, 0)
    track.label:SetWordWrap(false)
    track:SetScript("OnClick", function(cb)
        if GSI_WishList then GSI_WishList:SetTrackerShown(cb:GetChecked() and true or false) end
    end)
    parent.wishAH, parent.wishTrack = ah, track
    parent.wishFilters = { ah, track }
    GSI_UI._recsFrame = parent

    local status = self:CreateText(parent, "SMALL", "", "LEFT")
    status:SetPoint("TOPLEFT", filters, "BOTTOMLEFT", 0, -6)
    status:SetPoint("RIGHT", parent, "RIGHT", -20, 0)
    status:SetWordWrap(false)
    parent.status = status

    local scroll = CreateFrame("ScrollFrame", "GSI_RecsScroll", parent, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", status, "BOTTOMLEFT", 0, -6)
    scroll:SetPoint("BOTTOMRIGHT", -26, 12)
    if self.SkinScrollBar then self:SkinScrollBar(scroll) end
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(540, 400)
    scroll:SetScrollChild(child)
    parent.scroll, parent.child, parent.rows = scroll, child, {}

    -- One redraw for a burst of events (item data comes in dozens at a time): recollect when the scores changed
    local updateQueued, recollectQueued = false, false
    local function QueueUpdate(recollect)
        if recollect then recollectQueued = true end
        if updateQueued then return end
        updateQueued = true
        C_Timer.After(0.15, function()
            updateQueued = false
            local re = recollectQueued
            recollectQueued = false
            if parent:IsVisible() then GSI_UI:UpdateRecommendations(parent, re) elseif re then parent.dirty = true end
        end)
    end

    -- Item data arriving, the level: the open tab follows. Gear, talent and weight changes come through the score
    -- resets below (GearSetImprover.lua and ItemData.lua reset once per burst, after the weights are updated), and
    -- any change of the weights in use (another profile, mode or spec, an edited or imported profile) through the
    -- weights cache: the candidates are picked again by the new weights and every item is scored again.
    local ev = CreateFrame("Frame", nil, parent)
    for _, e in ipairs({ "GET_ITEM_INFO_RECEIVED", "PLAYER_LEVEL_UP" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    ev:SetScript("OnEvent", function(_, e)
        if e == "GET_ITEM_INFO_RECEIVED" then
            if parent:IsVisible() then QueueUpdate(false) end
        else
            ClearScores()
            QueueUpdate(true)
        end
    end)
    if not GSI_UI._recsHooked then
        GSI_UI._recsHooked = true
        local function ScoresChanged() ClearScores(); QueueUpdate(true) end
        if GSI_ItemScore and GSI_ItemScore.ResetCache then hooksecurefunc(GSI_ItemScore, "ResetCache", ScoresChanged) end
        if GSI_ItemScore and GSI_ItemScore.ResetScores then hooksecurefunc(GSI_ItemScore, "ResetScores", ScoresChanged) end
        if GSI_StatWeights and GSI_StatWeights.InvalidateCache then hooksecurefunc(GSI_StatWeights, "InvalidateCache", ScoresChanged) end
    end
end

-- A row of the list
local function Row(parent, i)
    local r = parent.rows[i]
    if r then return r end
    local T = GSI_UI.THEME
    r = CreateFrame("Button", nil, parent.child)
    r:SetSize(536, 40)
    r:RegisterForClicks("LeftButtonUp")
    local div = r:CreateTexture(nil, "ARTWORK")
    div:SetPoint("BOTTOMLEFT", 4, 0)
    div:SetPoint("BOTTOMRIGHT", -4, 0)
    div:SetHeight(GSI_UI:PP(1))
    div:SetColorTexture(1, 1, 1, 0.06)
    r.hl = r:CreateTexture(nil, "BACKGROUND")
    r.hl:SetAllPoints()
    r.hl:SetColorTexture(1, 1, 1, 0.04)
    r.hl:Hide()
    r.iconFrame = CreateFrame("Frame", nil, r)
    r.iconFrame:SetSize(30, 30)
    r.iconFrame:SetPoint("LEFT", 6, 0)
    GSI_UI:ApplyMicroBorder(r.iconFrame, T.borderSpecular)
    r.icon = r.iconFrame:CreateTexture(nil, "ARTWORK")
    r.icon:SetAllPoints()
    r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    r.name = GSI_UI:CreateText(r, "BODY", "", "LEFT")
    r.name:SetPoint("TOPLEFT", r.iconFrame, "TOPRIGHT", 8, -1)
    r.name:SetPoint("RIGHT", r, "RIGHT", -142, 0)
    r.name:SetWordWrap(false)
    r.src = GSI_UI:CreateText(r, "SMALL", "", "LEFT")
    r.src:SetPoint("BOTTOMLEFT", r.iconFrame, "BOTTOMRIGHT", 8, 1)
    r.src:SetPoint("RIGHT", r, "RIGHT", -142, 0)
    r.src:SetWordWrap(false)
    r.delta = GSI_UI:CreateText(r, "VALUE", "", "RIGHT")
    r.delta:SetPoint("TOPRIGHT", r, "TOPRIGHT", -32, -4)
    r.note = GSI_UI:CreateText(r, "SMALL", "", "RIGHT")
    r.note:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -32, 5)
    -- The star: on the wish list or not
    local star = CreateFrame("Button", nil, r)
    star:SetSize(18, 18)
    star:SetPoint("RIGHT", r, "RIGHT", -8, 0)
    star.tex = star:CreateTexture(nil, "ARTWORK")
    star.tex:SetAllPoints()
    star.tex:SetTexture(STAR)
    star:SetScript("OnClick", function()
        local WL = GSI_WishList
        if not (WL and r.id) then return end
        local slotID = State().slot
        if type(slotID) ~= "number" then slotID = r.wishSlot end
        local _, why = WL:Toggle(r.id, { slot = slotID, src = r.sources })
        if why == "owned" then
            local _, link = GetItemInfo(r.id)
            print("|cffffcc00GearSetImprover|r: " .. string.format(L["%s is yours already: in your bags, your bank or worn."], link or ("#" .. r.id)))
        end
    end)
    star:SetScript("OnEnter", function(self)
        r.hl:Show()
        local on = GSI_WishList and r.id and GSI_WishList:Has(r.id)
        self.tex:SetAlpha(1)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(on and L["Take it off the wish list"] or L["Add to the wish list"], 1, 1, 1)
        GameTooltip:AddLine(L["The wish list stays on screen until you have the item, and the item glows in the loot window when it drops."], 0.8, 0.8, 0.8, true)
        GameTooltip:Show()
    end)
    star:SetScript("OnLeave", function()
        r.hl:Hide()
        GameTooltip:Hide()
        GSI_UI:RefreshWishStar(r)
    end)
    r.star = star
    r:SetScript("OnEnter", function(self)
        self.hl:Show()
        if not self.id then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink("item:" .. self.id)
        if self.sources and #self.sources > 0 then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(L["Where it comes from"], 1, 0.82, 0)
            for _, s in ipairs(self.sources) do GameTooltip:AddLine(s, 0.9, 0.9, 0.9, true) end
        end
        if self.opens then
            GameTooltip:AddLine(string.format(L["Its raid opens on %s."], date("%d.%m.%Y", self.opens)), 1, 0.6, 0.2, true)
        end
        GameTooltip:AddLine(L["Shift-click: link in chat, Ctrl-click: try on."], 0.6, 0.6, 0.6, true)
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function(self) self.hl:Hide(); GameTooltip:Hide() end)
    r:SetScript("OnClick", function(self)
        if not self.id then return end
        local _, link = GetItemInfo(self.id)
        link = link or ("item:" .. self.id)
        if IsModifiedClick and IsModifiedClick("CHATLINK") and ChatEdit_InsertLink then
            ChatEdit_InsertLink(link)
        elseif IsModifiedClick and IsModifiedClick("DRESSUP") and DressUpItemLink then
            DressUpItemLink(link)
        end
    end)
    parent.rows[i] = r
    return r
end

local function SlotByID(id)
    for _, s in ipairs(SLOTS) do if s.id == id then return s end end
    return SLOTS[1]
end

local function SlotLabel(id)
    for _, s in ipairs(SLOTS) do if s.id == id then return s.label end end
    if id == 12 then return L["Rings"] elseif id == 14 then return L["Trinkets"] end
    return nil
end

-- A row's star: bright on the wish list, grey off it
function GSI_UI:RefreshWishStar(r)
    if not (r and r.star) then return end
    local on = GSI_WishList and r.id and GSI_WishList:Has(r.id)
    r.star:SetShown(GSI_WishList ~= nil and r.id ~= nil)
    if r.star.tex.SetDesaturated then r.star.tex:SetDesaturated(not on) end
    r.star.tex:SetAlpha(on and 1 or 0.3)
end

local function RefreshStars(parent)
    for _, r in ipairs(parent.rows or {}) do
        if r:IsShown() then GSI_UI:RefreshWishStar(r) end
    end
end

-- The wish list's controls and the slot list's entry for it
local function RefreshWishControls(parent, wish)
    local WL = GSI_WishList
    for _, w in ipairs(parent.slotFilters or {}) do w:SetShown(not wish) end
    for _, w in ipairs(parent.wishFilters or {}) do w:SetShown(wish and WL ~= nil) end
    if parent.wishTrack and WL then parent.wishTrack:SetChecked(WL:IsTrackerShown()) end
    if parent.wishAH and WL then
        local can = WL:CanSearchAuctions()
        if parent.wishAH.SetEnabled then parent.wishAH:SetEnabled(can) end
        parent.wishAH:SetAlpha(can and 1 or 0.5)
    end
end

-- The wish list changed (Features/WishList.lua: a star, the on-screen list, an item that is yours now, the
-- auction house opened or closed)
function GSI_UI:OnWishListChanged()
    local parent = self._recsFrame
    if not (parent and parent.rows) then return end
    local wish = State().slot == "wish"
    for _, b in ipairs(parent.slotButtons or {}) do
        if b.slot.wish then
            local n = GSI_WishList and GSI_WishList:Count() or 0
            b.text:SetText(n > 0 and string.format("%s (%d)", b.slot.label, n) or b.slot.label)
        end
    end
    if not parent:IsVisible() then
        if wish then parent.dirty = true end
        return
    end
    if wish then
        self:UpdateRecommendations(parent, true)
    else
        RefreshStars(parent)
        RefreshWishControls(parent, false)
    end
end

-- recollect: the slot or a filter changed (else only scores that arrived are drawn)
function GSI_UI:UpdateRecommendations(parent, recollect)
    if not parent or not parent.rows then return end
    local T = self.THEME
    local st = State()
    local slot = SlotByID(st.slot)
    if parent.dirty then recollect = true; parent.dirty = nil end

    for _, b in ipairs(parent.slotButtons) do
        local on = b.slot.id == slot.id
        b.pill:SetShown(on)
        b.bg:SetVertexColor(1, 1, 1, on and 0.06 or 0)
        b.text:SetTextColor(unpack(on and T.textPrimary or T.textSecondary))
        if b.slot.wish then
            b.icon:SetTexture(STAR)
            local count = GSI_WishList and GSI_WishList:Count() or 0
            b.text:SetText(count > 0 and string.format("%s (%d)", b.slot.label, count) or b.slot.label)
        else
            local link = GetInventoryItemLink("player", b.slot.id)
            local icon = link and select(5, GetItemInfoInstant(link))
            b.icon:SetTexture(icon or "Interface\\PaperDoll\\UI-Backpack-EmptySlot")
        end
    end
    for _, fb in ipairs(parent.filterButtons or {}) do fb:Refresh() end
    local wish = slot.wish and true or false
    RefreshWishControls(parent, wish)

    local cat = LFID() and LFID().Catalog
    if not cat then
        parent.status:SetText(L["The item catalog is not loaded: restart the game client after updating GearSetImprover."])
        for _, r in ipairs(parent.rows) do r:Hide() end
        return
    end
    local lfl = LFL()

    if recollect or not parent.candidates or parent.candidateSlot ~= slot.id then
        -- Another slot: its rows go at once. The same slot scored again (gear, talents, weights): the rows stay
        -- as they are until the new list is ready, and then change once.
        if parent.drawnSlot ~= slot.id then
            for _, r in ipairs(parent.rows) do r:Hide() end
            parent.child:SetHeight(10)
            parent.drawnSlot, parent.drawnSig = nil, nil
        end
        if wish then
            parent.candidates, parent.total = WishCandidates(cat, lfl)
        else
            parent.candidates, parent.total = Collect(slot, st)
        end
        parent.candidateSlot = slot.id
        parent.waitUntil = GetTime() + FIRST_DRAW_WAIT
        parent.drawnFresh = nil
        -- the first draw happens by then even when no more item data arrives
        C_Timer.After(FIRST_DRAW_WAIT + 0.05, function()
            if parent:IsVisible() and not parent.drawnFresh then GSI_UI:UpdateRecommendations(parent, false) end
        end)
    end

    -- Score for a few milliseconds a frame, the rest in the next ones. The rows are drawn once all that can be
    -- scored now is: drawn after each batch, they took new places on every frame while the scores came in.
    local more = false
    local clock = debugprofilestop
    local t0 = clock and clock()
    local done = 0
    for _, c in ipairs(parent.candidates) do
        if c.gsi == nil and not more then
            local s = Score(c.id)
            if s ~= nil then
                -- an item that cannot be compared stays on the wish list, without a gain
                if s == false and wish then s = { delta = 0, none = true } end
                c.gsi = s
                done = done + 1
                if (t0 and clock() - t0 >= FRAME_MS) or (not t0 and done >= PER_TICK) then more = true end
            end
        end
    end
    if more and not parent.ticking then
        parent.ticking = true
        C_Timer.After(0, function()
            parent.ticking = nil
            if parent:IsVisible() then GSI_UI:UpdateRecommendations(parent, false) end
        end)
    end

    -- Rows: by GSI gain in every slot (upgrades first), those still loading left out until they are scored
    local scored, loading = {}, 0
    for _, c in ipairs(parent.candidates) do
        if c.gsi then
            scored[#scored + 1] = c
        elseif c.gsi == nil then
            loading = loading + 1
        end
    end
    -- Equal gains keep one order, the better quality first, then the item ID: table.sort is not stable, and the
    -- list is sorted again on every pass while the scores load, so tied rows swapped places each time
    table.sort(scored, function(a, b)
        if a.gsi.delta ~= b.gsi.delta then return a.gsi.delta > b.gsi.delta end
        local qa, qb = (a.entry and a.entry.q) or 0, (b.entry and b.entry.q) or 0
        if qa ~= qb then return qa > qb end
        return a.id < b.id
    end)
    local ups = 0
    for _, c in ipairs(scored) do if c.gsi.delta > 0 then ups = ups + 1 end end

    local text
    if wish and #parent.candidates == 0 then
        text = L["Your wish list is empty: click the star of an item in a slot's list to add it."]
    elseif wish then
        text = string.format(L["Wish list: %d items, %d better than what you wear. They stay on screen until you have them."],
            #parent.candidates, ups)
    else
        text = string.format(L["%s: %d items for you in WoW Forever, %d better than what you wear among the best %d."],
            slot.label, parent.total or 0, ups, #parent.candidates)
    end
    if loading > 0 then text = text .. " " .. string.format(L["Loading %d items..."], loading) end
    parent.status:SetText(text)

    -- Not yet: scores still to come this pass, or the first draw waiting a moment for item data on its way
    if more or (loading > 0 and not parent.drawnFresh and GetTime() < (parent.waitUntil or 0)) then return end

    -- The rows as they would be drawn: an unchanged list (an item's data arrived that changes nothing shown) is
    -- left as it is
    local n = math.min(#scored, SHOWN)
    local sig = {}
    for i = 1, n do
        local c = scored[i]
        sig[i] = c.id .. ":" .. string.format("%.1f", c.gsi.delta) .. ":" .. (GetItemInfo(c.id) and 1 or 0)
    end
    sig = table.concat(sig, ",")
    parent.drawnFresh = true
    if parent.drawnSlot == slot.id and parent.drawnSig == sig then
        RefreshStars(parent)
        return
    end
    parent.drawnSlot, parent.drawnSig = slot.id, sig

    local y = 0
    for i = 1, n do
        local c = scored[i]
        local r = Row(parent, i)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 0, -y)
        r.id, r.opens, r.wishSlot = c.id, c.opens, c.wishSlot
        local name, _, quality = GetItemInfo(c.id)
        local _, _, _, _, icon = GetItemInfoInstant(c.id)
        r.icon:SetTexture(icon)
        local qc = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality or c.entry.q or 1]
        r.name:SetText(name or ("#" .. c.id))
        if qc then r.name:SetTextColor(qc.r, qc.g, qc.b) end
        -- sources: the first one on the row, all of them in the tooltip
        local lines = {}
        for _, s in ipairs(c.src or {}) do lines[#lines + 1] = SourceText(cat, s, lfl) end
        if #lines == 0 then
            for _, line in ipairs(c.srcLines or {}) do lines[#lines + 1] = line end
        end
        if #lines == 0 then lines[1] = L["World drop or unknown source"] end
        r.sources = lines
        r.src:SetText(lines[1] .. ((#lines > 1) and string.format(" |cff888888(+%d)|r", #lines - 1) or ""))
        local d = c.gsi.delta
        local pct = (c.gsi.base and c.gsi.base > 0) and string.format(" |cff888888(%+.0f%%)|r", d / c.gsi.base * 100) or ""
        if c.gsi.none then
            r.delta:SetText("|cff888888-|r")
        elseif d > 0 then
            r.delta:SetText(string.format("|cff33ff33%+.1f|r%s", d, pct))
        else
            r.delta:SetText(string.format("|cff888888%+.1f|r", d))
        end
        local note = string.format(L["Level %d"], c.entry.r or 0)
        if c.opens then note = string.format(L["from %s"], date("%d.%m", c.opens)) .. "  " .. note end
        local slotName = wish and SlotLabel(c.wishSlot)
        if slotName then note = slotName .. "  " .. note end
        r.note:SetText(note)
        r:Show()
        y = y + 42
    end
    for i = n + 1, #parent.rows do parent.rows[i]:Hide() end
    parent.child:SetHeight(math.max(y, 10))
    RefreshStars(parent)
end
