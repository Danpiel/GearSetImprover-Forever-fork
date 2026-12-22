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
-- With a level range (a battleground's 10-19, or any two levels typed) the gear
-- is picked and scored for a character of the range's top level (LevelRange).
-- With a stat goal ("defense 440": StatGoal) what brings the character closer to
-- it comes first, then what scores more.
-- ============================================================

GSI_UI = GSI_UI or {}
local L = GSI_L

local GetItemInfo = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo or function() return nil end
local GetItemInfoInstant = (C_Item and C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant or function() return nil end
local BACKDROP_TEMPLATE = BackdropTemplateMixin and "BackdropTemplate" or nil

local CANDIDATES = 60   -- best by the quick sum, scored with GSI
local WEAPON_CANDIDATES = 200 -- weapons: the quick sum hardly sees procs
local GOAL_CANDIDATES = 20 -- with a stat goal: those with the most of its stat, beyond the best by the quick sum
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
    -- not slots: the best whole set (Scoring/SetPlanner.lua), the best enchantments for the gear worn
    -- (Scoring/EnchantAdvisor.lua), and the items of the wish list (Features/WishList.lua) from every slot
    { id = "plan", label = L["Best set"], plan = true },
    { id = "ench", label = L["Enchants"], ench = true },
    { id = "wish", label = L["Wish list"], wish = true },
}

local STAR = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1"
local PLAN_ICON = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Chest"
local ENCH_ICON = "Interface\\Icons\\Trade_Engraving"

-- Source kinds for the filter, ticked freely; "all" ticks or clears every one. Drops are three kinds by where they
-- drop (SourceKind): "raid", "dungeon" and "d", the creatures out in the world. "world": no creature or place is
-- known (world drops, BoE)
local KINDS = {
    { "all", L["All sources"] }, { "raid", L["Raids"] }, { "dungeon", L["Dungeons"] }, { "d", L["Open world"] }, { "q", L["Quest"] }, { "v", L["Vendor"] },
    { "c", L["Crafted"] }, { "r", L["Reputation"] }, { "p", L["PvP"] }, { "world", L["World drop"] },
}
local LEVELS = { { "mine", L["Up to my level"] }, { "plus5", L["Up to 5 levels above"] }, { "any", L["Any level"] } }
-- and the battlegrounds' level brackets, as level ranges
local MAX_LEVEL = 60
for _, b in ipairs({ { 10, 19 }, { 20, 29 }, { 30, 39 }, { 40, 49 }, { 50, 59 }, { 60, 60 } }) do
    LEVELS[#LEVELS + 1] = { b, b[1] == b[2] and string.format(L["Battlegrounds: %d"], b[1])
        or string.format(L["Battlegrounds: %d-%d"], b[1], b[2]) }
end

-- The stats a goal can be set for (GSI's stat keys), in the menu's order
local GOALS = { { "none", L["No stat goal"] } }
for _, stat in ipairs({ "Defense", "Hit", "Crit", "Stamina", "Strength", "Agility", "Intellect", "Spirit",
    "AttackPower", "SpellPower", "HealingPower", "MP5", "Armor", "Dodge", "Parry", "Block", "BlockValue",
    "FireResist", "NatureResist", "FrostResist", "ShadowResist", "ArcaneResist" }) do
    GOALS[#GOALS + 1] = { stat, GSI_UI.STAT_DISPLAY_NAMES[stat] }
end

local PROFESSIONS = { [1] = L["Alchemy"], [2] = L["Blacksmithing"], [3] = L["Enchanting"], [4] = L["Engineering"],
    [8] = L["Leatherworking"], [9] = L["Mining"], [10] = L["Skinning"], [11] = L["Tailoring"] }
-- The professions by their skill line (the client's, and LibForeverProfessions' IDs: an enchantment entry's pr) as
-- the catalog numbers them (PROFESSIONS)
local TRADE = { [171] = 1, [164] = 2, [333] = 3, [202] = 4, [165] = 8, [186] = 9, [393] = 10, [197] = 11 }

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
                if v[1] ~= "all" and v[1] ~= "raid" and v[1] ~= "dungeon" and v[1] ~= s.kind then s.hideKinds[v[1]] = true end
            end
        end
    end
    s.kind = nil
    -- Drops were one kind ("d") before: raids and dungeons start as it was chosen
    if not s.dropsSplit then
        s.dropsSplit = true
        if s.hideKinds.d then s.hideKinds.raid, s.hideKinds.dungeon = true, true end
    end
    s.level = s.level or "mine"
    return s
end

-- The level range in use, per character (GearSetImproverDB.levelRanges): its two levels, or nil when the filter is
-- one of the choices that follow the character's own level
local function CharKey()
    local guid = UnitGUID and UnitGUID("player")
    return (type(guid) == "string" and guid ~= "") and guid or "?"
end

local function LevelRange()
    local all = GearSetImproverDB and GearSetImproverDB.levelRanges
    local r = type(all) == "table" and all[CharKey()]
    if type(r) ~= "table" then return nil end
    return r[1], r[2]
end

-- from, to: the new range (nil: none). keep: the one of the two that was typed ("from" or "to"); where they cross, the
-- other one follows it.
local function SetLevelRange(from, to, keep)
    GearSetImproverDB = GearSetImproverDB or {}
    local db = GearSetImproverDB
    if type(db.levelRanges) ~= "table" then db.levelRanges = {} end
    if not (from and to) then
        db.levelRanges[CharKey()] = nil
        return
    end
    from = math.max(1, math.min(MAX_LEVEL, from))
    to = math.max(1, math.min(MAX_LEVEL, to))
    if from > to then
        if keep == "to" then from = to else to = from end
    end
    db.levelRanges[CharKey()] = { from, to }
end

-- A table of the saved settings for the character and spec played: GearSetImproverDB[name][character][spec]
local function PerSpec(name)
    local db = GearSetImproverDB
    if type(db) ~= "table" then return {} end
    if type(db[name]) ~= "table" then db[name] = {} end
    local key = CharKey()
    local spec = tostring((GSI_StatWeights and GSI_StatWeights.GetActiveSpecIndex and GSI_StatWeights:GetActiveSpecIndex()) or 1)
    db[name][key] = db[name][key] or {}
    db[name][key][spec] = db[name][key][spec] or {}
    return db[name][key][spec]
end

-- The stat goal as it is saved: { stat = the stat chosen, values = { [stat] = the number typed for it } }
local function SavedGoal()
    local g = PerSpec("statGoals")
    g.values = g.values or {}
    return g
end

-- The stat goal in use: { stat, value }, or nil. Defense and hit count with what the character has without gear
-- (the base skill, talents), the other stats from the gear alone (OptimizationEngine:EvaluateSetup's countStat).
local function StatGoal()
    local g = SavedGoal()
    local value = g.stat and g.values[g.stat]
    return value and { stat = g.stat, value = value } or nil
end

-- A stat's name without what the window adds in brackets ("Hit Chance (% Hit)")
local function GoalName(stat)
    return ((GSI_UI.STAT_DISPLAY_NAMES[stat] or stat):gsub("%s*%b()", ""))
end

-- A stat's amount: whole, or with one digit where it is not (hit and crit)
local function Amount(v)
    return (string.format("%.1f", v):gsub("%.0$", ""))
end

-- What an item has of the goal's stat, in front of its source on a row
local function GoalPrefix(goal, amount)
    if not goal or (amount or 0) <= 0 then return "" end
    return string.format("|cffffd100%s +%s|r  ", GoalName(goal.stat), Amount(amount))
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
        local where = Join(cat.npc[s[2]], ZoneName(cat, s[3]))
        if where == "" then return L["World drop or unknown source"] end
        return L["Drop"] .. ": " .. where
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

-- The professions the character has, as the catalog numbers them: { [profession] = true }; nil where the client
-- tells none, and then no craft is left out for its profession
local function KnownProfessions()
    local out, told = {}, false
    if GetProfessions and GetProfessionInfo then
        local ok, a, b, c, d, e = pcall(GetProfessions)
        if ok then
            for _, index in pairs({ a, b, c, d, e }) do
                local got, _, _, _, _, _, _, line = pcall(GetProfessionInfo, index)
                if got and TRADE[line] then
                    out[TRADE[line]] = true
                    told = true
                end
            end
        end
    end
    -- (the skill lines: the professions by their names in the client's language)
    if GetNumSkillLines and GetSkillLineInfo then
        local names = {}
        for line, prof in pairs(TRADE) do
            if C_TradeSkillUI and C_TradeSkillUI.GetTradeSkillDisplayName then
                local ok, name = pcall(C_TradeSkillUI.GetTradeSkillDisplayName, line)
                if ok and type(name) == "string" and name ~= "" then names[name] = prof end
            end
            names[PROFESSIONS[prof]] = prof
        end
        local count = GetNumSkillLines() or 0
        for i = 1, count do
            local name, isHeader = GetSkillLineInfo(i)
            if name and not isHeader and names[name] then out[names[name]] = true end
        end
        told = told or count > 0
    end
    return told and out or nil
end

-- Whether an item binds when picked up (a crafted one is then its crafter's own); false while the client loads it
local BIND_ON_PICKUP = (Enum and Enum.ItemBind and Enum.ItemBind.OnAcquire) or 1
local function BindsOnPickup(id)
    local bind = select(14, GetItemInfo(id))
    if bind == nil and C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
    return bind == BIND_ON_PICKUP
end

-- The side a PvP reward is for, as LibForeverLoot marks it (GetItemSide): 1 the Alliance, 2 the Horde, 0 both
local SIDE_NUMBER = { Alliance = 1, Horde = 2 }
local function PvPSide(id, lfl)
    if not (id and lfl and lfl.GetItemSide) then return 0 end
    local ok, side = pcall(lfl.GetItemSide, lfl, id)
    return ok and SIDE_NUMBER[side or ""] or 0
end

-- Why a source of an item is of no use to the character, or nil: the other faction's vendors, quests, reputations and
-- PvP rewards; a craft of a profession it has not, for an item that binds when picked up (whoever crafts it keeps it).
-- profs: KnownProfessions(), nil to let every craft be.
local function WhyNot(s, id, side, lfl, profs)
    local k = s[1]
    local sSide = 0
    if k == "q" or k == "v" or k == "r" then
        sSide = s[4] or 0
    elseif k == "p" then
        sSide = PvPSide(id, lfl)
    end
    if side ~= 0 and sSide ~= 0 and sSide ~= side then return L["the other faction's"] end
    if k == "c" and profs and id and not profs[s[2]] and BindsOnPickup(id) then
        return string.format(L["binds when picked up: for %s only"], PROFESSIONS[s[2]] or L["Crafting"])
    end
end

-- The item's sources the character can use; with keepAll the others too, after them. why: { [source] = why it is
-- of no use }, nil when every source is of use.
local function Usable(all, side, id, lfl, profs, keepAll)
    if not all then return nil, nil end
    local out, bad, why = {}, {}, nil
    for _, s in ipairs(all) do
        local reason = WhyNot(s, id, side, lfl, profs)
        if reason then
            why = why or {}
            why[s] = reason
            bad[#bad + 1] = s
        else
            out[#out + 1] = s
        end
    end
    if keepAll then
        for _, s in ipairs(bad) do out[#out + 1] = s end
    end
    return out, why
end

-- The item's sources the character can use: the other faction's vendors, quests, reputations and PvP rewards left out
local function OwnSources(all, side, id, lfl)
    return (Usable(all, side, id, lfl, nil, false))
end

-- The catalog's zones that are a dungeon or a raid: { [zone] = "dungeon" or "raid" }, the zones where a boss
-- LibForeverLoot lists drops something. Made once, when a list is first filtered by its sources.
local instanceZones
local function InstanceZones(cat, lfl)
    if instanceZones then return instanceZones end
    local zones = {}
    if lfl and lfl.GetBossByCreature then
        for _, e in pairs(cat.items) do
            for _, s in ipairs(e.src or {}) do
                if s[1] == "d" and s[3] and not zones[s[3]] then
                    local _, inst = lfl:GetBossByCreature(s[2])
                    zones[s[3]] = inst and inst.kind
                end
            end
        end
    end
    instanceZones = zones
    return zones
end

-- The kind (KINDS) a source counts as: a drop by where it drops, the others by their own letter
local function SourceKind(cat, s, lfl)
    if s[1] ~= "d" then return s[1] end
    if s.instance then return s.instance.kind end
    local place = (s[3] or 0) ~= 0
    if not place and not cat.npc[s[2]] then return "world" end
    return place and InstanceZones(cat, lfl)[s[3]] or "d"
end

-- An item's sources with those of a ticked kind first, so that its row names one it is listed for; and whether it
-- has one
local function TickedFirst(cat, src, hide, lfl)
    local out, rest = {}, {}
    for _, s in ipairs(src) do
        local into = hide[SourceKind(cat, s, lfl)] and rest or out
        into[#into + 1] = s
    end
    local any = #out > 0
    for _, s in ipairs(rest) do out[#out + 1] = s end
    return out, any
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

-- The level an item is for: its required level. About a hundred quest rewards of Forever ask for level 1 only, whatever
-- their quest's level: theirs is told by the item level, which is five above the required one for nearly all gear.
local function ItemLevelFor(e)
    local r = e.r or 0
    if r > 1 then return r end
    for _, s in ipairs(e.src or {}) do
        if s[1] ~= "q" then return r end
    end
    return math.max(r, math.min(MAX_LEVEL, (e.l or 0) - 5))
end

-- The first `keep` of a list of candidates and, with a stat goal, the `more` of the others with the most of its stat
local function Shortlist(list, keep, goal, more)
    local out, rest = {}, {}
    local function StatIn(c)
        local s = c.entry.s or {}
        return s[goal.stat] or (goal.stat == "HealingPower" and s.SpellPower) or 0
    end
    for i, c in ipairs(list) do
        if i <= keep then
            out[i] = c
        elseif goal and StatIn(c) > 0 then
            rest[#rest + 1] = c
        end
    end
    table.sort(rest, function(a, b)
        local sa, sb = StatIn(a), StatIn(b)
        if sa ~= sb then return sa > sb end
        if a.quick ~= b.quick then return a.quick > b.quick end
        return a.id < b.id
    end)
    for i = 1, math.min(more, #rest) do out[#out + 1] = rest[i] end
    return out
end

-- The slot's candidates: { id, quick, src, opens, below }, best quick score first, then those a stat goal adds. below:
-- for a level under the range's first one (such items are shown only where they beat the gear of the range). What
-- the character cannot get (Usable) is left out, unless the tab shows it (st.showUnavailable; never for the best set:
-- forPlan).
local function Collect(slot, st, forPlan)
    local lib = LFID()
    local cat = lib and lib.Catalog
    if not cat then return {}, 0 end
    local w = (GSI_StatWeights and GSI_StatWeights.GetWeightsReadOnly and GSI_StatWeights:GetWeightsReadOnly()) or {}
    local level = UnitLevel("player") or 60
    local from, to = LevelRange()
    local maxLevel = to or (st.level == "any" and 999) or (st.level == "plus5" and level + 5) or level
    local _, _, classID = UnitClass("player")
    local side = PlayerFaction()
    local profs = KnownProfessions()
    local keepAll = st.showUnavailable and not forPlan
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
        local needs = fits and ItemLevelFor(e)
        if fits and needs <= maxLevel and not (st.hideLater and e.o and e.o > now) then
            local classOK = true
            if e.c then
                classOK = false
                for _, c in ipairs(e.c) do if c == classID then classOK = true end end
            end
            if classOK then
                local all = ItemSources(e, id, lfl)
                local src = Usable(all, side, id, lfl, profs, keepAll)
                -- shown when any of its sources is of a ticked kind
                local kindOK = allKinds or (not hide.world and not (all and #all > 0))
                if not kindOK and src then src, kindOK = TickedFirst(cat, src, hide, lfl) end
                -- no source of it is of use to this character (the other faction's, a craft it cannot make): not for it
                if kindOK and not (all and #all > 0 and src and #src == 0) then
                    local usable = true
                    if GSI_OptimizationEngine and GSI_OptimizationEngine.IsItemUsableForPlayer then
                        -- armor, weapon and shield rules only: the tooltip check runs in the GSI comparison, a few
                        -- items per frame (a scan here for every item of the slot stalled the game)
                        local ok, u = pcall(GSI_OptimizationEngine.IsItemUsableForPlayer, GSI_OptimizationEngine, "item:" .. id, nil, nil, true, true)
                        usable = (not ok) or u ~= false
                    end
                    if usable then
                        local below = from and needs < from or nil
                        if not below then total = total + 1 end
                        list[#list + 1] = { id = id, quick = QuickScore(e, w, id, effects, sets), src = src, entry = e,
                            opens = (e.o and e.o > now) and e.o or nil, below = below }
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
        list = Shortlist(list, slot.types[13] and WEAPON_CANDIDATES or CANDIDATES, StatGoal(), GOAL_CANDIDATES)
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
            src = e and OwnSources(ItemSources(e, w.id, lfl), side, w.id, lfl) or nil,
            opens = (e and e.o and e.o > now) and e.o or nil,
        }
    end
    return list, #list
end

-- ------------------------------------------------------------
-- GSI scores of the candidates, as their data loads
-- ------------------------------------------------------------

local scoreCache = {}
local scoreGen = 0 -- counts the resets: a best set planned before the last one is planned again

local function ClearScores()
    wipe(scoreCache)
    scoreGen = scoreGen + 1
end
GSI_UI.ClearRecommendationScores = ClearScores

-- How much of a stat the character has with an item in a slot in place of what is worn there (without one: as it is)
local function StatWith(stat, link, slotID)
    local OE = GSI_OptimizationEngine
    local setup = OE:GetCurrentSetup()
    if link and slotID then
        local function Is2H(l) return l and select(4, GetItemInfoInstant(l)) == "INVTYPE_2HWEAPON" end
        if slotID == 17 and setup[16] and Is2H(setup[16].link) then setup[16] = nil end
        if slotID == 16 and Is2H(link) then setup[17] = nil end
        setup[slotID] = { link = link }
    end
    return select(3, OE:EvaluateSetup(setup, nil, nil, stat)) or 0
end

-- The worn gear's amount of the goal's stat, at the level range's top level
local function WornStat(goal)
    local _, to = LevelRange()
    return GSI_ClassicData:AtLevel(to, StatWith, goal.stat)
end

local function ScoreNow(link, goal)
    local _, base, score, delta, _, slotID = GSI_CompareEngine:Compare(link)
    if type(delta) ~= "number" then return false end
    local c = { delta = delta, score = score or 0, base = base or 0 }
    if goal then
        c.stat = GSI_OptimizationEngine:GetItemStat(link, goal.stat)
        -- rounded: sums of the same stats in another order are the same
        local missing = math.max(0, goal.value - StatWith(goal.stat, link, slotID))
        c.missing = math.floor(missing * 100 + 0.5) / 100
    end
    return c
end

-- { delta, score, base } once the client has the item, false when it cannot be compared, nil while it loads. With a
-- stat goal also stat, what the item has of its stat, and missing, what the goal still lacks with the item on.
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
        local _, to = LevelRange()
        local ok, s = pcall(GSI_ClassicData.AtLevel, GSI_ClassicData, to, ScoreNow, link, StatGoal())
        if ok and s then c = s end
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
-- to the button's tooltip, model.sub a text under its title; model.columns: the menu's columns (one without it).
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
    local columns, itemW = model.columns or 1, width - pad * 2
    local perColumn = math.ceil(#values / columns)
    menu:SetSize(pad * 2 + columns * itemW + (columns - 1) * itemGap, pad * 2 + perColumn * itemH + (perColumn - 1) * itemGap)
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
        item:SetSize(itemW, itemH)
        item:SetPoint("TOPLEFT", menu, "TOPLEFT", pad + math.floor((i - 1) / perColumn) * (itemW + itemGap),
            -pad - (i - 1) % perColumn * (itemH + itemGap))
        item:SetFrameLevel(510)
        item:EnableMouse(true)
        item:RegisterForClicks("LeftButtonUp")
        GSI_UI:SkinButton(item, v[2], "SECONDARY")
        if model.multi then
            -- The box shows the state, and a click on it is a click on the row. The box cannot be left out of
            -- the mouse (the switch's hover hooks give the mouse back after EnableMouse(false), and the box
            -- would swallow the click), so it passes its click on; the row's refresh sets it to the state again.
            local cb = CreateFrame("CheckButton", nil, item, "UICheckButtonTemplate")
            cb:SetSize(22, 22)
            cb:SetPoint("LEFT", item, "LEFT", 3, 0)
            if GSI_UI.SkinCheckbox then GSI_UI:SkinCheckbox(cb) end
            cb:SetScript("OnClick", function() item:Click() end)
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
        if model.sub then GameTooltip:AddLine(model.sub, 0.8, 0.8, 0.8, true) end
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

-- A box for a whole number of at most that many digits. get() gives the number it shows (nil: empty); set(n) takes
-- what was typed, on Enter, on Tab (which goes on to the box in eb.next) or when the box is left otherwise (nil: it was
-- emptied). Escape puts the old number back.
local function NumberBox(parent, width, digits, get, set, tip, sub)
    local eb = CreateFrame("EditBox", nil, parent, BACKDROP_TEMPLATE)
    eb:SetSize(width, 24)
    eb:SetAutoFocus(false)
    eb:SetNumeric(true)
    eb:SetMaxLetters(digits)
    eb:SetJustifyH("CENTER")
    GSI_UI:SkinEditBox(eb)
    local function Put()
        local n = get()
        eb:SetText(n and tostring(n) or "")
    end
    -- not while it is typed in: the list is refreshed whenever item data arrives
    function eb:Refresh()
        if not self:HasFocus() then Put() end
    end
    eb:HookScript("OnEnterPressed", function(self) self:ClearFocus() end)
    eb:HookScript("OnTabPressed", function(self)
        self:ClearFocus()
        if self.next and self.next:IsShown() then self.next:SetFocus() end
    end)
    eb:HookScript("OnEscapePressed", function(self)
        Put()
        self:ClearFocus()
    end)
    eb:HookScript("OnEditFocusGained", function(self) self:HighlightText() end)
    eb:HookScript("OnEditFocusLost", function(self)
        self:HighlightText(0, 0)
        local n = tonumber(self:GetText() or "")
        if n ~= get() then set(n) end
        Put()
    end)
    eb:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine(tip, 1, 1, 1)
        GameTooltip:AddLine(sub, 0.8, 0.8, 0.8, true)
        GameTooltip:AddLine(L["Enter takes what you typed."], 0.6, 0.6, 0.6, true)
        GameTooltip:Show()
    end)
    eb:HookScript("OnLeave", function() GameTooltip:Hide() end)
    eb:Refresh()
    return eb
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

    -- Filters on top of the list, in rows so German labels never overflow (RefreshViewControls sets the height)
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
    -- The level: one of the choices by the character's own, a battleground's bracket, or any two levels typed. The
    -- scores follow the range's top level and the stat goal below, so they are worked out again.
    local function Rescore()
        ClearScores()
        GSI_UI:UpdateRecommendations(parent, true)
    end
    local levelBtn = DropdownButton(filters, 170, LEVELS, {
        label = function()
            local from, to = LevelRange()
            if from then return string.format(L["Levels %d-%d"], from, to) end
            for _, v in ipairs(LEVELS) do if v[1] == State().level then return v[2] end end
            return LEVELS[1][2]
        end,
        isOn = function(v)
            local from, to = LevelRange()
            if type(v) == "table" then return v[1] == from and v[2] == to end
            return not from and State().level == v
        end,
        pick = function(v)
            if type(v) == "table" then
                SetLevelRange(v[1], v[2])
            else
                SetLevelRange(nil)
                State().level = v
            end
            Rescore()
        end,
    }, L["Required level"])
    levelBtn:SetPoint("LEFT", kindBtn, "RIGHT", 6, 0)
    local rangeTip = L["The gear is picked and scored for a character of the second level: what to have when you get there. Gear for levels under the first one is listed only where it beats the gear of the range. Empty a box to go back to your own level."]
    -- One of the two typed without a range: the other is that end of its ten levels, as the battlegrounds have them
    local fromBox = NumberBox(filters, 34, 2, function() return (LevelRange()) end, function(n)
        local _, to = LevelRange()
        SetLevelRange(n, n and (to or math.floor(n / 10) * 10 + 9), "from")
        Rescore()
    end, L["Level range: from"], rangeTip)
    fromBox:SetPoint("LEFT", levelBtn, "RIGHT", 6, 0)
    local dash = self:CreateText(filters, "BODY", "-", "CENTER")
    dash:SetPoint("LEFT", fromBox, "RIGHT", 0, 0)
    dash:SetWidth(12)
    local toBox = NumberBox(filters, 34, 2, function() return select(2, LevelRange()) end, function(n)
        local from = LevelRange()
        SetLevelRange(n and (from or math.floor(n / 10) * 10), n, "to")
        Rescore()
    end, L["Level range: to"], rangeTip)
    toBox:SetPoint("LEFT", dash, "RIGHT", 0, 0)
    fromBox.next, toBox.next = toBox, fromBox
    -- The stat goal: the stat, how much of it, and how much there is now
    local goalTip = L["What brings you closer to the goal comes first, then what scores more. The best set reaches the goal first and gives up as little score for it as it can. Defense and hit count with what you have without gear, the other stats from gear alone."]
    local goalBox
    local goalBtn = DropdownButton(filters, 170, GOALS, {
        columns = 2,
        sub = goalTip,
        isOn = function(v) return (SavedGoal().stat or "none") == v end,
        pick = function(v)
            local g = SavedGoal()
            g.stat = v ~= "none" and v or nil
            -- for defense the number is known: what keeps a boss three levels above from critical hits, 440 at level 60
            if v == "Defense" and not g.values[v] then
                g.values[v] = (select(2, LevelRange()) or UnitLevel("player") or MAX_LEVEL) * 5 + 140
            end
            Rescore()
            if g.stat and not g.values[g.stat] then goalBox:SetFocus() end
        end,
    }, L["Stat goal"])
    goalBtn:SetPoint("TOPLEFT", filters, "TOPLEFT", 0, -28)
    goalBox = NumberBox(filters, 48, 5, function()
        local g = SavedGoal()
        return g.stat and g.values[g.stat]
    end, function(n)
        local g = SavedGoal()
        if not g.stat then return end
        g.values[g.stat] = (n or 0) > 0 and n or nil
        Rescore()
    end, L["Stat goal: how much"], goalTip)
    goalBox:SetPoint("LEFT", goalBtn, "RIGHT", 6, 0)
    local goalText = self:CreateText(filters, "SMALL", "", "LEFT")
    goalText:SetPoint("LEFT", goalBox, "RIGHT", 8, 0)
    goalText:SetWidth(180)
    goalText:SetWordWrap(false)
    if parent.HookScript then
        parent:HookScript("OnHide", CloseRecsMenus)
    end
    local later = CreateFrame("CheckButton", nil, filters, "UICheckButtonTemplate")
    later:SetSize(28, 20)
    later:SetPoint("TOPLEFT", filters, "TOPLEFT", 0, -58)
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
    -- What the character cannot get: left out, or shown with its sources in red (a slot's list only: the best set
    -- is made of what it can get)
    local unavail = CreateFrame("CheckButton", nil, filters, "UICheckButtonTemplate")
    unavail:SetSize(28, 20)
    unavail:SetPoint("TOPLEFT", filters, "TOPLEFT", 290, -58)
    if self.SkinCheckbox then self:SkinCheckbox(unavail) end
    unavail.label = self:CreateText(unavail, "SMALL", L["Show unavailable"], "LEFT")
    unavail.label:SetPoint("LEFT", unavail, "RIGHT", 8, 0)
    unavail.label:SetPoint("RIGHT", filters, "RIGHT", 0, 0)
    unavail.label:SetWordWrap(false)
    later.label:SetPoint("RIGHT", unavail, "LEFT", -8, 0)
    unavail:SetChecked(st.showUnavailable and true or false)
    unavail:SetScript("OnClick", function(cb)
        State().showUnavailable = cb:GetChecked() and true or nil
        GSI_UI:UpdateRecommendations(parent, true)
    end)
    unavail:SetScript("OnEnter", function(cb)
        GameTooltip:SetOwner(cb, "ANCHOR_BOTTOM")
        GameTooltip:AddLine(L["Show unavailable"], 1, 1, 1)
        GameTooltip:AddLine(L["Also the gear your character cannot get: the other faction's PvP rewards, vendors, quests and reputations, and crafted gear that binds when picked up, of a profession you do not have. Their sources are in red."], 0.8, 0.8, 0.8, true)
        GameTooltip:Show()
    end)
    unavail:SetScript("OnLeave", function() GameTooltip:Hide() end)
    parent.unavailBox = unavail
    parent.filters = filters
    parent.filterButtons = { kindBtn, levelBtn, fromBox, toBox, goalBtn, goalBox }
    parent.slotFilters = { kindBtn, levelBtn, fromBox, dash, toBox, goalBtn, goalText, later }
    parent.rangeBoxes = { fromBox, toBox }
    parent.goalBtn, parent.goalBox, parent.goalText = goalBtn, goalBox, goalText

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

    -- In the best set: plan again, put the set on the wish list, export it for wowsims (beside the filters, which
    -- choose where its items come from)
    local function ToolButton(texture, text, width, tip, sub, onClick)
        local b = CreateFrame("Button", nil, filters, BACKDROP_TEMPLATE)
        b:SetSize(width, 24)
        self:SkinButton(b, text or "", "SECONDARY")
        if texture then
            b.tex = b:CreateTexture(nil, "OVERLAY")
            b.tex:SetSize(16, 16)
            b.tex:SetPoint("CENTER")
            b.tex:SetTexture(texture)
        end
        b:SetScript("OnClick", onClick)
        b:SetScript("OnEnter", function(btn)
            GameTooltip:SetOwner(btn, "ANCHOR_BOTTOM")
            GameTooltip:AddLine(tip, 1, 1, 1)
            GameTooltip:AddLine(sub, 0.8, 0.8, 0.8, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        b:Hide()
        return b
    end
    local sim = ToolButton(nil, L["wowsims"], 78, L["Export to wowsims"],
        L["The best set as wowsims' JSON, to copy and paste in wowsims under Import > JSON."],
        function() GSI_UI:ExportPlanToWowsims() end)
    sim:SetPoint("TOPRIGHT", filters, "TOPRIGHT", 0, -28)
    local wishAll = ToolButton(STAR, nil, 28, L["Put the set on the wish list"],
        L["Every item of the best set that you do not have yet goes on your wish list."],
        function() GSI_UI:WishPlan() end)
    wishAll:SetPoint("RIGHT", sim, "LEFT", -4, 0)
    local replan = ToolButton("Interface\\Buttons\\UI-RefreshButton", nil, 28, L["Plan again"],
        L["The set is planned anew from the gear you wear and the sources ticked."],
        function() GSI_UI:StartPlan(parent) end)
    replan:SetPoint("RIGHT", wishAll, "LEFT", -4, 0)
    parent.planFilters = { replan, wishAll, sim }

    -- In the enchantments: the best set of them or the cheaper one, with what each adds and costs under its button
    local function EnchSetButton(set, text, tip, x)
        local b = CreateFrame("Button", nil, filters, BACKDROP_TEMPLATE)
        b:SetSize(240, 24)
        b:SetPoint("TOPLEFT", filters, "TOPLEFT", x, 0)
        self:SkinButton(b, text, "SECONDARY")
        b.set, b.label = set, text
        b.sum = self:CreateText(b, "SMALL", "", "CENTER")
        b.sum:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, -6)
        b.sum:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", 0, -6)
        b.sum:SetWordWrap(false)
        b:SetScript("OnClick", function()
            State().enchSet = set
            GSI_UI:UpdateRecommendations(parent, false)
        end)
        b:SetScript("OnEnter", function(btn)
            GameTooltip:SetOwner(btn, "ANCHOR_BOTTOM")
            GameTooltip:AddLine(text, 1, 1, 1)
            GameTooltip:AddLine(tip, 0.8, 0.8, 0.8, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        b:Hide()
        return b
    end
    parent.enchFilters = {
        EnchSetButton("best", L["Best enchantments"],
            L["For each item the enchantment that adds the most, whatever it costs."], 0),
        EnchSetButton("cheaper", L["Cheaper enchantments"],
            L["For each item the enchantment that saves the most for what it gives up, with at least half of the best one's gain. Where nothing cheaper is worth it, the best one stays."], 246),
    }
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
    -- 540 in the smallest window; the rows, anchored to both of its sides, widen with the window
    self:FitScrollChild(scroll, child, 10)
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
    r:SetHeight(40)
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
    r.name:SetPoint("RIGHT", r, "RIGHT", -164, 0)
    r.name:SetWordWrap(false)
    r.src = GSI_UI:CreateText(r, "SMALL", "", "LEFT")
    r.src:SetPoint("BOTTOMLEFT", r.iconFrame, "BOTTOMRIGHT", 8, 1)
    r.src:SetPoint("RIGHT", r, "RIGHT", -164, 0)
    r.src:SetWordWrap(false)
    r.delta = GSI_UI:CreateText(r, "VALUE", "", "RIGHT")
    r.delta:SetPoint("TOPRIGHT", r, "TOPRIGHT", -54, -4)
    r.note = GSI_UI:CreateText(r, "SMALL", "", "RIGHT")
    r.note:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -54, 5)
    -- The lock (the best set only): the slot keeps this item, the rest of the set is planned around it
    local lock = CreateFrame("Button", nil, r)
    lock:SetSize(16, 16)
    lock:SetPoint("RIGHT", r, "RIGHT", -32, 0)
    lock.tex = lock:CreateTexture(nil, "ARTWORK")
    lock.tex:SetAllPoints()
    lock.tex:SetTexture("Interface\\AddOns\\GearSetImprover\\Textures\\Icons\\ic_lock.tga")
    lock:SetScript("OnClick", function()
        if r.planSlot and GSI_UI.TogglePlanLock then GSI_UI:TogglePlanLock(r.planSlot, r.id) end
    end)
    lock:SetScript("OnEnter", function(self)
        r.hl:Show()
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(r.locked and L["Unlock the slot"] or L["Lock the slot"], 1, 1, 1)
        GameTooltip:AddLine(L["A locked slot keeps this item, and the rest of the set is planned around it."], 0.8, 0.8, 0.8, true)
        GameTooltip:Show()
    end)
    lock:SetScript("OnLeave", function() r.hl:Hide(); GameTooltip:Hide() end)
    lock:Hide()
    r.lock = lock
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
    -- An enchantment's row opens to every enchantment for its item (foldKey, UpdateEnchants)
    r.fold = GSI_UI:CreateText(r, "VALUE", "", "CENTER")
    r.fold:SetPoint("CENTER", r, "RIGHT", -17, 0)
    r.fold:Hide()
    r:SetScript("OnEnter", function(self)
        self.hl:Show()
        -- a row of its own kind (an enchantment) draws its own tooltip
        if self.tip then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            self.tip(self, GameTooltip)
            GameTooltip:Show()
            return
        end
        if not self.id then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink(self.link or ("item:" .. self.id))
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
        if self.foldKey then
            parent.enchOpen = parent.enchOpen or {}
            parent.enchOpen[self.foldKey] = not parent.enchOpen[self.foldKey] or nil
            GameTooltip:Hide()
            GSI_UI:UpdateRecommendations(parent, false)
            return
        end
        if not self.id then return end
        local _, link = GetItemInfo(self.link or self.id)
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
    -- an item worn (the best set keeps it) needs no wish
    r.star:SetShown(GSI_WishList ~= nil and r.id ~= nil and not r.worn)
    if r.star.tex.SetDesaturated then r.star.tex:SetDesaturated(not on) end
    r.star.tex:SetAlpha(on and 1 or 0.3)
end

local function RefreshStars(parent)
    for _, r in ipairs(parent.rows or {}) do
        if r:IsShown() then GSI_UI:RefreshWishStar(r) end
    end
end

-- The controls of the view on screen: a slot's list and the best set have the source filters, the best set its
-- own buttons besides, the enchantments their two sets, the wish list the auction house search and the on-screen list
local function ViewOf(slot)
    return (slot.wish and "wish") or (slot.plan and "plan") or (slot.ench and "ench") or "slot"
end

local function RefreshViewControls(parent, view)
    local WL = GSI_WishList
    local wish = view == "wish"
    local filtered = view == "slot" or view == "plan"
    for _, w in ipairs(parent.slotFilters or {}) do w:SetShown(filtered) end
    if parent.unavailBox then parent.unavailBox:SetShown(view == "slot") end
    if parent.goalBox then parent.goalBox:SetShown(filtered and SavedGoal().stat ~= nil) end
    if parent.filters then parent.filters:SetHeight(filtered and 80 or 52) end
    for _, w in ipairs(parent.planFilters or {}) do w:SetShown(view == "plan") end
    for _, w in ipairs(parent.enchFilters or {}) do w:SetShown(view == "ench") end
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
        RefreshViewControls(parent, ViewOf(SlotByID(State().slot)))
    end
end

-- ------------------------------------------------------------
-- The best set (Scoring/SetPlanner.lua): the whole set out of the gear the filters let in and the gear worn
-- ------------------------------------------------------------

-- The candidates a slot gives the search, best by the quick sum first (trinkets and ranged items: all of them)
local PLAN_RAW = { default = 20, [11] = 30, [16] = 40, [17] = 30 }
-- wowsims' item slots, in their order (ItemSlot: head ... ranged)
local WOWSIMS_ORDER = { 1, 2, 3, 15, 5, 9, 10, 6, 7, 8, 11, 12, 13, 14, 16, 17, 18 }

local PLAN_GOAL = 12 -- and with a stat goal those with the most of its stat among the rest

-- The slots locked in the best set, per character and spec: { [slotID] = itemID }
local function PlanLocks()
    return PerSpec("planLocks")
end

-- What a best set was planned from: the score resets (gear, level, talents, weights) and the filters
local function PlanSig(st)
    local hidden = {}
    for _, v in ipairs(KINDS) do
        if st.hideKinds[v[1]] then hidden[#hidden + 1] = v[1] end
    end
    local from, to = LevelRange()
    local levels = to and (from .. "-" .. to) or st.level
    local goal = StatGoal()
    return table.concat({ scoreGen, levels, st.hideLater and 1 or 0, table.concat(hidden, ","),
        goal and (goal.stat .. goal.value) or "" }, ":")
end

-- The item IDs of every slot, from the catalog with the tab's filters; runs inside the search, a slot at a time
local function PlanGather(st)
    return function()
        local ids = {}
        for _, slot in ipairs(SLOTS) do
            if slot.types then
                local list = Collect(slot, st, true)
                local keep = (slot.types[12] or slot.types[14]) and #list or (PLAN_RAW[slot.id] or PLAN_RAW.default)
                local out = {}
                for i, c in ipairs(Shortlist(list, keep, StatGoal() or { stat = "Defense" }, PLAN_GOAL)) do out[i] = c.id end
                ids[slot.id] = out
                if slot.also then ids[slot.also] = out end
                GSI_SetPlanner.Step()
            end
        end
        return ids
    end
end

-- Where an item of the set comes from, as lines
local function PlanSourceLines(parent, o)
    if o.worn then return { L["You wear it"] } end
    local cat, lfl = parent.planCat, parent.planLfl
    local lines = {}
    local e = cat and cat.items[o.id]
    local src = e and OwnSources(ItemSources(e, o.id, lfl), PlayerFaction(), o.id, lfl)
    for _, s in ipairs(src and TickedFirst(cat, src, State().hideKinds, lfl) or {}) do
        lines[#lines + 1] = SourceText(cat, s, lfl)
    end
    if #lines == 0 then lines[1] = L["World drop or unknown source"] end
    return lines
end

function GSI_UI:DrawPlan(parent)
    if State().slot ~= "plan" or not parent.rows then return end
    local T = self.THEME
    local plan = parent.plan
    local goal = plan and not parent.planning and plan.goal
    if goal then
        local text = string.format(goal.met and L["In the set: %s of %s"] or L["In the set: %s of %s, the most found"],
            Amount(goal.have), Amount(goal.value))
        parent.goalText:SetText((goal.met and "|cff33ff33" or "|cffff9933") .. text .. "|r")
    else
        parent.goalText:SetText("")
    end
    if parent.planning then
        local p = parent.planProgress
        local text = L["Planning the best set..."]
        if p and p[1] == "load" then
            text = string.format(L["Planning the best set: loading items, %d of %d..."], p[2], p[3])
        elseif p and p[1] == "score" then
            text = string.format(L["Planning the best set: scoring items, %d of %d..."], p[2], p[3])
        elseif p and p[1] == "search" then
            text = L["Planning the best set: trying the combinations..."]
        end
        parent.status:SetText(text)
    elseif plan then
        local gain = plan.score - plan.base
        local pct = plan.base > 0 and gain / plan.base * 100 or 0
        local s = plan.stats or {}
        local text = string.format(L["Best set: %.1f, %+.1f over what you wear (%+.0f%%). From gear: hit %.1f%%, crit %.1f%%."],
            plan.score, gain, pct, s.Hit or 0, s.Crit or 0)
        if plan.level then text = string.format(L["Level %d"], plan.level) .. ": " .. text end
        local role = GSI_StatWeights and GSI_StatWeights.GetRole and GSI_StatWeights:GetRole()
        if role == "tank" and (s.Defense or 0) > 0 then
            text = text .. " " .. string.format(L["Defense +%d."], s.Defense)
        end
        parent.status:SetText(text)
    else
        parent.status:SetText(parent.planFailed and L["The best set could not be planned."]
            or L["Planning the best set..."])
    end
    if not plan then
        for _, r in ipairs(parent.rows) do r:Hide() end
        parent.child:SetHeight(10)
        return
    end

    local locks = PlanLocks()
    local y = 0
    for i, slotID in ipairs(GSI_SetPlanner.SLOTS) do
        local o = plan.setup[slotID]
        local r = Row(parent, i)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 0, -y)
        r:SetPoint("TOPRIGHT", -4, -y)
        r.planSlot, r.wishSlot, r.opens, r.tip, r.foldKey = slotID, slotID, nil, nil, nil
        r.fold:Hide()
        r.locked = locks[slotID] ~= nil
        r.note:SetText(SlotLabel(slotID) or "")
        if o then
            r.id, r.link, r.worn = o.id, o.link, o.worn
            local name, _, quality = GetItemInfo(o.link)
            r.icon:SetTexture(select(5, GetItemInfoInstant(o.link)))
            r.name:SetText(name or ("#" .. o.id))
            local qc = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality or 1]
            if qc then r.name:SetTextColor(qc.r, qc.g, qc.b) end
            local lines = PlanSourceLines(parent, o)
            r.sources = (not o.worn) and lines or nil
            r.src:SetText(GoalPrefix(plan.goal, o.stat) .. lines[1]
                .. ((#lines > 1) and string.format(" |cff888888(+%d)|r", #lines - 1) or ""))
            local w = plan.worn and plan.worn[slotID]
            local d = (o.score or 0) - (w and w.score or 0)
            if o.worn then
                r.delta:SetText("")
            elseif d > 0.05 then
                r.delta:SetText(string.format("|cff33ff33%+.1f|r", d))
            else
                r.delta:SetText(string.format("|cff888888%+.1f|r", d))
            end
            r.lock:Show()
            if r.locked then
                r.lock.tex:SetVertexColor(T.warning[1], T.warning[2], T.warning[3], 1)
            else
                r.lock.tex:SetVertexColor(0.7, 0.7, 0.7, 0.35)
            end
        else
            r.id, r.link, r.worn, r.sources = nil, nil, nil, nil
            r.icon:SetTexture("Interface\\PaperDoll\\UI-Backpack-EmptySlot")
            local mh = plan.setup[16]
            r.name:SetText((slotID == 17 and mh and mh.loc == "INVTYPE_2HWEAPON") and L["The two-hand weapon takes both hands"]
                or L["No item for this slot"])
            r.name:SetTextColor(unpack(T.textMuted))
            r.src:SetText("")
            r.delta:SetText("")
            r.lock:Hide()
        end
        r:Show()
        y = y + 42
    end
    for i = #GSI_SetPlanner.SLOTS + 1, #parent.rows do parent.rows[i]:Hide() end
    parent.child:SetHeight(math.max(y, 10))
    RefreshStars(parent)
end

-- Plans the set anew; the set on screen stays until the new one is ready
function GSI_UI:StartPlan(parent)
    parent = parent or self._recsFrame
    if not (parent and parent.rows and GSI_SetPlanner) then return end
    local sig = PlanSig(State())
    parent.planning, parent.planningSig, parent.planProgress, parent.planFailed = true, sig, nil, nil
    local _, level = LevelRange()
    GSI_SetPlanner:Start(PlanGather(State()), PlanLocks(), function(phase, done, total)
        parent.planProgress = { phase, done, total }
        -- the status line follows a few times a second
        if not parent.planTick then
            parent.planTick = true
            C_Timer.After(0.25, function()
                parent.planTick = nil
                if parent:IsVisible() and parent.planning then GSI_UI:DrawPlan(parent) end
            end)
        end
    end, function(result)
        -- a failed search is not tried again until something changes (the button plans again)
        parent.planning, parent.planSig = nil, sig
        if result then
            result.level = level
            parent.plan = result
        else
            parent.planFailed = true
        end
        if parent:IsVisible() then GSI_UI:DrawPlan(parent) end
    end, { level = level, goal = StatGoal() })
    self:DrawPlan(parent)
end

-- The best set on screen: planned when it is first opened and again when the filters, the gear, the level, the
-- talents or the weights changed since (one plan for a burst of changes)
function GSI_UI:UpdatePlanner(parent, cat, lfl)
    parent.planCat, parent.planLfl = cat, lfl
    if parent.drawnSlot ~= "plan" then
        for _, r in ipairs(parent.rows) do r:Hide() end
        parent.drawnSlot, parent.drawnSig = "plan", nil
        parent.candidates, parent.candidateSlot = nil, nil
    end
    local have = parent.planning and parent.planningSig or parent.planSig
    if have ~= PlanSig(State()) and not parent.planQueued then
        parent.planQueued = true
        C_Timer.After(0.3, function()
            parent.planQueued = nil
            if parent:IsVisible() and State().slot == "plan" then GSI_UI:StartPlan(parent) end
        end)
    end
    self:DrawPlan(parent)
end

function GSI_UI:TogglePlanLock(slotID, id)
    local locks = PlanLocks()
    if locks[slotID] then
        locks[slotID] = nil
    elseif id then
        locks[slotID] = id
    end
    local parent = self._recsFrame
    if parent then
        self:DrawPlan(parent)
        self:StartPlan(parent)
    end
end

-- Every item of the best set the character does not have yet goes on the wish list
function GSI_UI:WishPlan()
    local parent = self._recsFrame
    local plan = parent and parent.plan
    local WL = GSI_WishList
    if not (plan and WL) then return end
    local added = 0
    for _, slotID in ipairs(GSI_SetPlanner.SLOTS) do
        local o = plan.setup[slotID]
        if o and not o.worn and not WL:Has(o.id) then
            if WL:Add(o.id, { slot = slotID, src = PlanSourceLines(parent, o) }) then added = added + 1 end
        end
    end
    print("|cffffcc00GearSetImprover|r: " .. string.format(L["%d items of the best set are on your wish list now."], added))
end

-- A box with text to copy (Ctrl+C), built when it is first needed
local copyBox
local function ShowCopyBox(title, text)
    if not copyBox then
        local T = GSI_UI.THEME
        local f = CreateFrame("Frame", "GSI_PlanExportFrame", UIParent, BACKDROP_TEMPLATE)
        f:SetSize(470, 108)
        f:SetPoint("CENTER", UIParent, "CENTER", 0, 120)
        f:SetFrameStrata("FULLSCREEN_DIALOG")
        f:SetFrameLevel(600)
        f:SetClampedToScreen(true)
        f:EnableMouse(true)
        f:SetMovable(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", f.StopMovingOrSizing)
        GSI_UI:SkinFrame(f, "dialog")
        f.title = GSI_UI:CreateText(f, "TITLE", "", "LEFT")
        f.title:SetPoint("TOPLEFT", 16, -16)
        f.hint = GSI_UI:CreateText(f, "SMALL", L["Ctrl+C copies it. In wowsims: Import, then JSON."], "LEFT")
        f.hint:SetPoint("TOPLEFT", f.title, "BOTTOMLEFT", 0, -5)
        f.hint:SetPoint("RIGHT", f, "RIGHT", -16, 0)
        local eb = CreateFrame("EditBox", nil, f, BACKDROP_TEMPLATE)
        eb:SetSize(438, 26)
        eb:SetPoint("TOPLEFT", f.hint, "BOTTOMLEFT", 0, -10)
        GSI_UI:SetTextFont(eb, GSI_UI:GetFontPath(), 11, "")
        eb:SetTextInsets(6, 6, 0, 0)
        GSI_UI:SkinFrame(eb)
        if eb.SetBackdropColor then eb:SetBackdropColor(unpack(T.bgInput)) end
        if eb.SetTextColor then eb:SetTextColor(1, 1, 1, 1) end
        eb:SetAutoFocus(false)
        eb:SetMaxLetters(0)
        eb:SetScript("OnEscapePressed", function() f:Hide() end)
        -- the text stays what it is: typing puts it back, selected
        eb:SetScript("OnTextChanged", function(self, user)
            if user then
                self:SetText(f.text or "")
                self:HighlightText()
            end
        end)
        eb:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
        f.eb = eb
        local close = CreateFrame("Button", nil, f, BACKDROP_TEMPLATE)
        close:SetSize(22, 22)
        close:SetPoint("TOPRIGHT", -6, -6)
        close:SetText("X")
        GSI_UI:SkinButton(close, true)
        close:SetScript("OnClick", function() f:Hide() end)
        if GSI_UI.RegisterModalForEscape then GSI_UI:RegisterModalForEscape(f) end
        copyBox = f
    end
    copyBox.title:SetText(title)
    copyBox.text = text
    copyBox.eb:SetText(text)
    copyBox:Show()
    copyBox.eb:SetFocus()
    copyBox.eb:HighlightText()
end

-- The best set as wowsims' gear JSON ({"items":[...]} in wowsims' slot order; the enchant of an item worn)
function GSI_UI:ExportPlanToWowsims()
    local parent = self._recsFrame
    local plan = parent and parent.plan
    if not plan then
        print("|cffffcc00GearSetImprover|r: " .. L["The best set is not planned yet."])
        return
    end
    local items = {}
    for i, slotID in ipairs(WOWSIMS_ORDER) do
        local o = plan.setup[slotID]
        if o then
            local enchant = o.worn and tonumber(o.link:match("item:%d+:(%d+)") or "") or nil
            if enchant and enchant > 0 then
                items[i] = string.format('{"id":%d,"enchant":%d}', o.id, enchant)
            else
                items[i] = string.format('{"id":%d}', o.id)
            end
        else
            items[i] = "{}"
        end
    end
    ShowCopyBox(L["Export to wowsims"], '{"items":[' .. table.concat(items, ",") .. "]}")
end

-- ------------------------------------------------------------
-- Enchantments (Scoring/EnchantAdvisor.lua): for each item worn the best one or a cheaper one, and what it costs by
-- its reagents
-- ------------------------------------------------------------

-- The client's own coin letters, where it has no coin icons to show
local G_SYM = _G.GOLD_AMOUNT_SYMBOL or "g"
local S_SYM = _G.SILVER_AMOUNT_SYMBOL or "s"
local C_SYM = _G.COPPER_AMOUNT_SYMBOL or "c"

-- Copper as the client shows money, to the silver above a gold
local function Money(copper)
    copper = math.floor((copper or 0) + 0.5)
    if copper >= 10000 then copper = math.floor(copper / 100 + 0.5) * 100 end
    local coins = C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString
    local s = coins and coins(copper)
    if type(s) == "string" and s ~= "" then return s end
    s = GetMoneyString and GetMoneyString(copper)
    if type(s) == "string" and s ~= "" then return s end
    local g, si, c = math.floor(copper / 10000), math.floor(copper % 10000 / 100), copper % 100
    if g > 0 then return string.format("%d%s %d%s", g, G_SYM, si, S_SYM) end
    if si > 0 then return string.format("%d%s %d%s", si, S_SYM, c, C_SYM) end
    return string.format("%d%s", c, C_SYM)
end

-- What an enchantment costs, as text: the total of what is priced, "+?" where a reagent has no price; nil where
-- nothing is priced
local function CostText(cost)
    if not (cost and cost.total > 0) then return nil end
    return Money(cost.total) .. (cost.complete and "" or " |cff888888+?|r")
end

-- Where an enchantment comes from: the trainer, where its formula or its item comes from (LibForeverLoot's drops of
-- it first, as in the slots' lists), what makes the item
local function EnchantSourceLines(x, lfl)
    local lines = {}
    local trade = x.pr and x.pr ~= 333 and PROFESSIONS[TRADE[x.pr] or 0]
    if x.tr and trade then
        lines[1] = x.tr > 0 and string.format(L["%s trainer (%s)"], trade, Money(x.tr)) or string.format(L["%s trainer"], trade)
    elseif x.tr then
        lines[1] = x.tr > 0 and string.format(L["Enchanting trainer (%s)"], Money(x.tr)) or L["Enchanting trainer"]
    end
    local names = GSI_EnchantAdvisor:Names()
    local all = ItemSources({ src = x.src }, x.fi or x.item, lfl)
    for _, s in ipairs(OwnSources(all, PlayerFaction(), x.fi or x.item, lfl) or {}) do
        lines[#lines + 1] = SourceText(names, s, lfl)
    end
    if #lines == 0 then lines[1] = L["World drop or unknown source"] end
    return lines
end

-- What an enchantment gives, as text ("+10 Stamina, +4 Defense"), nil where it states no stats (a proc, faster
-- boots). The stats in percent; what holds for melee, ranged attacks or spells only goes by the stat's own name.
local PERCENT = { Hit = true, Crit = true, Haste = true, Dodge = true, Parry = true, Block = true,
    AvoidanceReduction = true }
local ALL_STATS = { "Strength", "Agility", "Stamina", "Intellect", "Spirit" }
local ALL_RESISTS = { "FireResist", "NatureResist", "FrostResist", "ShadowResist", "ArcaneResist" }
local function EnchantStatsText(x)
    local lib = LFID()
    local stats = lib and lib.EnchantStats and lib.EnchantStats[x.e]
    if not stats then return nil end
    local left, parts = {}, {}
    for k, v in pairs(stats) do
        local base = k:match("^Melee(%u%l+)$") or k:match("^Ranged(%u%l+)$") or k:match("^Spell(%u%l+)$")
        left[(base and PERCENT[base]) and base or k] = v
    end
    -- five alike read as one
    local function Alike(keys, label)
        local v = left[keys[1]]
        for _, k in ipairs(keys) do if not v or left[k] ~= v then return end end
        for _, k in ipairs(keys) do left[k] = nil end
        parts[1] = string.format("+%g %s", v, label)
    end
    Alike(ALL_STATS, L["All stats"])
    Alike(ALL_RESISTS, L["All resistances"])
    local names = {}
    for k in pairs(left) do names[#names + 1] = k end
    table.sort(names, function(a, b)
        if (a == "Armor") ~= (b == "Armor") then return b == "Armor" end -- an armor kit's armor after its stats
        return a < b
    end)
    for _, k in ipairs(names) do
        local label = k == "wd" and L["Weapon damage"] or GSI_UI.STAT_DISPLAY_NAMES[k] or k
        parts[#parts + 1] = string.format("%+g%s %s", left[k], PERCENT[k] and "%" or "", (label:gsub("%s*%b()", "")))
    end
    return table.concat(parts, ", ")
end

-- An enchantment row's tooltip: the enchantment, what is on the item now, the reagents and their prices, where it
-- comes from, the next best ones
local function EnchantTip(r, tt)
    local A, o = GSI_EnchantAdvisor, r.ench
    local x = o.x
    if x.item then
        tt:SetHyperlink("item:" .. x.item)
    elseif not (x.sp and tt.SetSpellByID and pcall(tt.SetSpellByID, tt, x.sp)) then
        tt:AddLine(A:Name(x), 1, 1, 1)
    end
    tt:AddLine(" ")
    tt:AddDoubleLine(L["On the item now"], r.nowName or L["Nothing"], 1, 0.82, 0, 1, 1, 1)
    if o.gain > 0.05 then tt:AddLine(string.format(L["%+.1f to the item's score"], o.gain), 0.2, 1, 0.2) end
    if A:IsLater(x) then tt:AddLine(L["Cannot be had yet: its raid is not open."], 1, 0.6, 0.2, true) end
    local cost = A:OptionCost(o)
    if cost and cost.item then
        tt:AddDoubleLine(cost.from == "vendor" and L["Vendor"] or L["Auction house"], Money(cost.total), 1, 0.82, 0, 1, 1, 1)
    elseif x.r then
        tt:AddLine(x.rq and L["The quest asks for"] or L["Reagents"], 1, 0.82, 0)
        for _, p in ipairs(cost and cost.parts or {}) do
            local name = GetItemInfo(p.id) or ("#" .. p.id)
            local price = p.unit and Money(p.unit * p.count) or "|cff888888?|r"
            tt:AddDoubleLine(string.format("%d x %s", p.count, name), price, 0.9, 0.9, 0.9, 1, 1, 1)
        end
        if cost and cost.total > 0 then
            tt:AddDoubleLine(L["Total"], CostText(cost), 1, 1, 1, 1, 1, 1)
        end
    end
    if not A:HasAuctionPrices() then
        tt:AddLine(L["Reagents sold only at the auction house get a price with Auctionator, once it has scanned."], 0.6, 0.6, 0.6, true)
    elseif cost and not cost.complete then
        tt:AddLine(L["A ? is a reagent Auctionator has no price for yet: scan the auction house with it."], 0.6, 0.6, 0.6, true)
    end
    tt:AddLine(" ")
    tt:AddLine(x.fi and L["Where the formula comes from"] or L["Where it comes from"], 1, 0.82, 0)
    for _, line in ipairs(r.sources or {}) do tt:AddLine(line, 0.9, 0.9, 0.9, true) end
    local function Others(title, list)
        if not list or #list == 0 then return end
        tt:AddLine(" ")
        tt:AddLine(title, 1, 0.82, 0)
        for _, a in ipairs(list) do
            tt:AddDoubleLine(string.format("%s  |cff33ff33%+.1f|r", A:Name(a.x), a.gain), CostText(A:OptionCost(a)) or "",
                0.9, 0.9, 0.9, 1, 1, 1)
        end
    end
    -- the pick of the other set, where it is another one, then the next best ones
    if r.otherPick then Others(r.cheaper and L["The best one"] or L["Cheaper"], { r.otherPick }) end
    Others(L["Also good"], r.others)
    if r.foldKey then
        tt:AddLine(" ")
        tt:AddLine(r.open and L["Click: close the list."]
            or L["Click: every enchantment, armor kit and other improvement for this item."], 0.6, 0.6, 0.6, true)
    end
end

-- What a set of enchantments adds to the score and costs, as text: "+42.5 for 12g 30s"
local function SetSumText(sum)
    local cost = CostText(sum)
    if sum.gain <= 0 then return "" end
    return cost and string.format(L["%+.1f for %s"], sum.gain, cost) or string.format("%+.1f", sum.gain)
end

-- The enchantments on screen: a row for each item worn that takes one, with the pick of the set chosen: the best for
-- the spec (the one on it, when nothing beats it), or the cheaper one (the best, where nothing cheaper is worth it).
-- A click on a row opens every enchantment there is for its item under it (parent.enchOpen).
function GSI_UI:UpdateEnchants(parent, lfl)
    local A = GSI_EnchantAdvisor
    if parent.drawnSlot ~= "ench" then
        for _, r in ipairs(parent.rows) do r:Hide() end
        parent.drawnSlot, parent.drawnSig = "ench", nil
        parent.candidates, parent.candidateSlot = nil, nil
    end
    if not (A and A:HasData()) then
        parent.status:SetText(L["The enchantment data is not loaded: restart the game client after updating GearSetImprover."])
        for _, r in ipairs(parent.rows) do r:Hide() end
        parent.child:SetHeight(10)
        return
    end
    local cheapSet = State().enchSet == "cheaper"
    -- what each set adds and costs ({ gain, total, complete }, the costs as A:Cost gives them)
    local sums = {
        best = { gain = 0, total = 0, complete = true },
        cheaper = { gain = 0, total = 0, complete = true },
    }
    local function Count(sum, o)
        local cost = A:OptionCost(o)
        sum.gain = sum.gain + o.gain
        sum.total = sum.total + (cost and cost.total or 0)
        if not (cost and cost.complete) then sum.complete = false end
    end
    local y, n, better, swapped = 0, 0, 0, 0
    -- The next row with an enchantment on it, indented by x: its icon, name and quality
    local function Next(o, nowName, x)
        n = n + 1
        local r = Row(parent, n)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", x, -y)
        r:SetPoint("TOPRIGHT", -4, -y)
        r.id, r.link, r.worn, r.planSlot, r.locked, r.opens, r.wishSlot = nil, nil, nil, nil, nil, nil, nil
        r.lock:Hide()
        r.ench, r.tip, r.nowName = o, EnchantTip, nowName
        r.cheaper, r.otherPick, r.others, r.foldKey, r.open = false, nil, {}, nil, nil
        r.fold:Hide()
        A:RequestItems(o.x)
        r.icon:SetTexture(A:Icon(o.x))
        r.name:SetText(A:Name(o.x))
        local qc = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[o.x.q or 1]
        if qc then r.name:SetTextColor(qc.r, qc.g, qc.b) end
        r.sources = EnchantSourceLines(o.x, lfl)
        r:Show()
        y = y + 42
        return r
    end
    -- A row of an item's whole list: what the enchantment gives and where it comes from; "-" for one the score has
    -- nothing for
    local function ListRow(o, current, nowName, temp)
        local r = Next(o, nowName, 24)
        local stats = EnchantStatsText(o.x)
        r.src:SetText((stats and (stats .. "  ") or "") .. "|cff888888" .. r.sources[1] .. "|r")
        if o.score <= 0 then
            r.delta:SetText("|cff888888-|r")
        else
            r.delta:SetText(string.format(o.gain > A.MIN_GAIN and "|cff33ff33%+.1f|r" or "|cff888888%+.1f|r", o.gain))
        end
        local cost = CostText(A:OptionCost(o))
        if o.x.e == current then
            r.note:SetText(L["On it already"])
        elseif A:IsLater(o.x) then
            r.note:SetText("|cffff9933" .. L["Not open yet"] .. "|r")
        else
            r.note:SetText(cost and (cost .. (temp and (" " .. L["per use"]) or "")) or "")
        end
    end
    -- A row for an item's picks: opts best first (A:Options, A:TempOptions), nowName the enchantment on it now, note
    -- the slot's label; temp: a temporary enchantment, whose price is for one use and which the sets' sums leave out;
    -- key: the row's place in parent.enchOpen, all(): the whole list for the item and the enchant ID on it now
    local function Pick(opts, nowName, note, temp, key, all)
        local top, cheaper = A:Picks(opts)
        local best = cheapSet and cheaper or top
        if top.gain > A.MIN_GAIN and not temp then
            Count(sums.best, top)
            Count(sums.cheaper, cheaper or top)
            if cheaper then swapped = swapped + 1 end
        end
        local r = Next(best, nowName, 0)
        r.cheaper = cheapSet and cheaper ~= nil
        r.otherPick = cheaper and (cheapSet and top or cheaper) or nil
        for _, o in ipairs(opts) do
            if o ~= best and o ~= r.otherPick and #r.others < 4 then r.others[#r.others + 1] = o end
        end
        local lines = r.sources
        r.foldKey, r.open = key, parent.enchOpen and parent.enchOpen[key]
        r.fold:SetText(r.open and "|cffaaaaaa-|r" or "|cffaaaaaa+|r")
        r.fold:Show()
        if r.cheaper then
            -- what it saves and gives up instead of where it comes from (the tooltip has that)
            local was = A:OptionCost(top)
            r.src:SetText(string.format(L["Saves %s, %.1f weaker than the best"],
                Money(was.total - A:OptionCost(best).total) .. (was.complete and "" or "+"), top.gain - best.gain))
        else
            r.src:SetText(lines[1] .. ((#lines > 1) and string.format(" |cff888888(+%d)|r", #lines - 1) or ""))
        end
        if best.gain > A.MIN_GAIN then
            if not temp then better = better + 1 end
            r.delta:SetText(string.format("|cff33ff33%+.1f|r", best.gain))
            local cost = CostText(A:OptionCost(best))
            if cost then note = note .. "  " .. cost .. (temp and (" " .. L["per use"]) or "") end
        else
            r.delta:SetText("|cff888888-|r")
            note = note .. "  " .. L["On it already"]
        end
        r.note:SetText(note)
        if r.open then
            local list, current = all()
            for _, o in ipairs(list or {}) do ListRow(o, current, nowName, temp) end
        end
    end
    local items = 0
    for _, slotID in ipairs(A.SLOTS) do
        local opts, _, current = A:Options(slotID)
        if opts and #opts > 0 then
            items = items + 1
            local now = current and current > 0 and A:Entry(current, slotID)
            Pick(opts, (now and A:Name(now)) or ((current or 0) > 0 and string.format(L["Enchantment #%d"], current)) or nil,
                SlotLabel(slotID) or "", false, "slot" .. slotID, function()
                    return A:Options(slotID, nil, nil, true), current
                end)
        end
    end
    -- the weapons' temporary enchantments, a row for each kind a weapon takes one of (a stone or oil; a firestone,
    -- spellstone or scroll of imbue)
    for _, slotID in ipairs(A.TEMP_SLOTS) do
        for _, kind in ipairs(A.TEMP_KINDS) do
            local opts, _, nowEntry = A:TempOptions(slotID, kind)
            if opts and #opts > 0 then
                Pick(opts, nowEntry and A:Name(nowEntry) or nil, (SlotLabel(slotID) or "") .. " · " .. L["Temporary"], true,
                    "temp" .. slotID .. "-" .. kind, function()
                        return A:TempOptions(slotID, kind, nil, nil, true), nowEntry and nowEntry.e
                    end)
            end
        end
    end
    for i = n + 1, #parent.rows do parent.rows[i]:Hide() end
    parent.child:SetHeight(math.max(y, 10))
    for _, b in ipairs(parent.enchFilters or {}) do
        self:SkinButton(b, b.label, (b.set == "cheaper") == cheapSet and "PRIMARY" or "SECONDARY")
        b.sum:SetText(SetSumText(sums[b.set]))
    end
    local text
    if not cheapSet then
        text = string.format(L["Enchantments: %d of your %d items that take one can get a better one."], better, items)
    elseif swapped > 0 then
        text = string.format(L["Cheaper enchantments for %d of %d items, the best ones for the rest."], swapped, better)
    elseif A:HasAuctionPrices() then
        text = L["Nothing cheaper is worth it: these are the best enchantments."]
    else
        text = L["Choosing cheaper enchantments needs prices: load Auctionator and scan the auction house with it."]
    end
    if not cheapSet or swapped > 0 then
        text = text .. " " .. (A:HasAuctionPrices() and L["Reagents at the price Auctionator last saw."]
            or L["Without Auctionator only the reagents vendors sell have a price."])
    end
    parent.status:SetText(text)
    RefreshStars(parent)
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
        elseif b.slot.plan then
            b.icon:SetTexture(PLAN_ICON)
        elseif b.slot.ench then
            b.icon:SetTexture(ENCH_ICON)
        else
            local link = GetInventoryItemLink("player", b.slot.id)
            local icon = link and select(5, GetItemInfoInstant(link))
            b.icon:SetTexture(icon or "Interface\\PaperDoll\\UI-Backpack-EmptySlot")
        end
    end
    for _, fb in ipairs(parent.filterButtons or {}) do fb:Refresh() end
    local wish = slot.wish and true or false
    RefreshViewControls(parent, ViewOf(slot))

    -- another view: a search under way for the best set is not wanted any more (the set planned before stays for
    -- when the view comes back)
    if not slot.plan and GSI_SetPlanner and GSI_SetPlanner:IsRunning() then
        GSI_SetPlanner:Stop()
        parent.planning = nil
    end
    -- the enchantments need no gear catalog
    if slot.ench then
        return self:UpdateEnchants(parent, LFL())
    end

    local cat = LFID() and LFID().Catalog
    if not cat then
        parent.status:SetText(L["The item catalog is not loaded: restart the game client after updating GearSetImprover."])
        for _, r in ipairs(parent.rows) do r:Hide() end
        return
    end
    local lfl = LFL()

    if slot.plan then
        return self:UpdatePlanner(parent, cat, lfl)
    end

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
            local _, to = LevelRange()
            parent.candidates, parent.total = GSI_ClassicData:AtLevel(to, Collect, slot, st)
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

    -- With a stat goal: how much of it the gear worn has
    local goal = not wish and StatGoal() or nil
    if goal then
        local have = WornStat(goal)
        parent.goalText:SetText((have >= goal.value and "|cff33ff33" or "|cffff9933")
            .. string.format(L["Worn: %s of %s"], Amount(have), Amount(goal.value)) .. "|r")
    else
        parent.goalText:SetText("")
    end

    -- Rows: by GSI gain in every slot (upgrades first), those still loading left out until they are scored. With a
    -- stat goal the items that leave less of it missing go first.
    -- A scored item's data is in, and with it whether it binds when picked up: its sources are looked at again
    -- (Usable), what is of no use to the character left out, or with "Show unavailable" kept and marked
    local scored, loading = {}, 0
    local profs, side = not wish and KnownProfessions(), PlayerFaction()
    for _, c in ipairs(parent.candidates) do
        if c.gsi then
            local keep = true
            if not wish and c.src and #c.src > 0 then
                -- (shown: the sources of use first, so that the row names one; the others after them, in red)
                local usable, why = Usable(c.src, side, c.id, lfl, profs, st.showUnavailable)
                c.why = why
                c.src = usable
                keep = #usable > 0
            end
            if keep then scored[#scored + 1] = c end
        elseif c.gsi == nil then
            loading = loading + 1
        end
    end
    -- Equal gains keep one order, the better quality first, then the item ID: table.sort is not stable, and the
    -- list is sorted again on every pass while the scores load, so tied rows swapped places each time
    table.sort(scored, function(a, b)
        if goal then
            local ma, mb = a.gsi.missing or 0, b.gsi.missing or 0
            if ma ~= mb then return ma < mb end
        end
        if a.gsi.delta ~= b.gsi.delta then return a.gsi.delta > b.gsi.delta end
        local qa, qb = (a.entry and a.entry.q) or 0, (b.entry and b.entry.q) or 0
        if qa ~= qb then return qa > qb end
        return a.id < b.id
    end)
    -- Gear for levels under the range stays only above the best item of the range
    local kept, inRange = {}, false
    for _, c in ipairs(scored) do
        if not (c.below and inRange) then kept[#kept + 1] = c end
        if not c.below then inRange = true end
    end
    scored = kept
    local ups = 0
    for _, c in ipairs(scored) do if c.gsi.delta > 0 then ups = ups + 1 end end

    local text
    if wish and #parent.candidates == 0 then
        text = L["Your wish list is empty: click the star of an item in a slot's list to add it."]
    elseif wish then
        text = string.format(L["Wish list: %d items, %d better than what you wear. They stay on screen until you have them."],
            #parent.candidates, ups)
    else
        local from, to = LevelRange()
        if from then
            text = string.format(L["%s: %d items for levels %d-%d, %d better than what you wear, scored for level %d."],
                slot.label, parent.total or 0, from, to, ups, to)
        else
            text = string.format(L["%s: %d items for you in WoW Forever, %d better than what you wear among the best %d."],
                slot.label, parent.total or 0, ups, #parent.candidates)
        end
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
            .. (c.why and ":x" or "")
    end
    sig = (goal and (goal.stat .. goal.value) or "") .. "|" .. table.concat(sig, ",")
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
        r:SetPoint("TOPRIGHT", -4, -y)
        r.id, r.opens, r.wishSlot = c.id, c.opens, c.wishSlot
        r.link, r.worn, r.planSlot, r.locked, r.tip, r.foldKey = nil, nil, nil, nil, nil, nil
        r.fold:Hide()
        r.lock:Hide()
        local name, _, quality = GetItemInfo(c.id)
        local _, _, _, _, icon = GetItemInfoInstant(c.id)
        r.icon:SetTexture(icon)
        local qc = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality or c.entry.q or 1]
        r.name:SetText(name or ("#" .. c.id))
        if qc then r.name:SetTextColor(qc.r, qc.g, qc.b) end
        -- sources: the first one on the row, all of them in the tooltip
        local lines = {}
        for _, s in ipairs(c.src or {}) do
            local line, why = SourceText(cat, s, lfl), c.why and c.why[s]
            lines[#lines + 1] = why and string.format("|cffff6f6f%s (%s)|r", line, why) or line
        end
        if #lines == 0 then
            for _, line in ipairs(c.srcLines or {}) do lines[#lines + 1] = line end
        end
        if #lines == 0 then lines[1] = L["World drop or unknown source"] end
        r.sources = lines
        r.src:SetText(GoalPrefix(goal, c.gsi.stat) .. lines[1]
            .. ((#lines > 1) and string.format(" |cff888888(+%d)|r", #lines - 1) or ""))
        local d = c.gsi.delta
        local pct = (c.gsi.base and c.gsi.base > 0) and string.format(" |cff888888(%+.0f%%)|r", d / c.gsi.base * 100) or ""
        if c.gsi.none then
            r.delta:SetText("|cff888888-|r")
        elseif d > 0 then
            r.delta:SetText(string.format("|cff33ff33%+.1f|r%s", d, pct))
        else
            r.delta:SetText(string.format("|cff888888%+.1f|r", d))
        end
        -- "~": the level its quest is for, by the item level (ItemLevelFor)
        local needs = ItemLevelFor(c.entry)
        local note = (needs ~= (c.entry.r or 0) and "~" or "") .. string.format(L["Level %d"], needs)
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
