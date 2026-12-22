-- ============================================================
-- GearSetImprover - EnchantBonus.lua (WoW Forever)
-- Evaluates permanent enchantments by SpellItemEnchantment ID (ItemLink
-- enchantID field): by the stats LibForeverItemData's Data/Enchants.lua has
-- for them (wowsims/forever, checked against the game's tables), procs, threat
-- and what wowsims has as effect code by hand (KnownEnchants),
-- procs whose worth depends on the class and talent tree by spec
-- (SpecEnchants). A proc simbot has simmed for the spec scored
-- (LibForeverTrinketData's EnchantSimValues) is worth what the sim found, in
-- place of its hand-made value. Each stat counts for the spec scored: healing
-- power only for healers where spell damage comes with it, an attack speed or
-- crit of some attacks only for the specs whose attacks they are.
-- ============================================================

GSI_EnchantBonus = {}

local GetItemInfoInstant = (C_Item and C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant or function() return nil end

-- Known SpellItemEnchantment IDs -> stat contributions, hand-made: they win over the generated stats. Only what the
-- generated stats cannot say: procs as stats, what wowsims gives as effect code (the Elemental Sharpening Stone's crit),
-- threat, and Healing Power on a weapon, which the generated data leaves out (nothing says where its formula comes
-- from). An enchantment of stats alone takes its generated stats (wowsims/forever, checked against the game's tables):
-- a hand-made copy of them only gets out of date. A proc's stats here are what it is worth where no sim covers the spec (a tank scored for
-- survival, a spec the enchant sweep did not sim); its survival part (Lifestealing's Stamina) counts beside a
-- simmed value too.
GSI_EnchantBonus.KnownEnchants = {
    -- Weapon procs, as stats over a fight
    [1900] = { Strength = 25 },                    -- Crusader (+100 Str proc, ~25% uptime)
    [803]  = { AttackPower = 20 },                 -- Weapon - Fiery Weapon (Proc fire dmg, ~20 AP eq)
    [1898] = { AttackPower = 20, Stamina = 5 },    -- Weapon - Lifestealing (Proc life drain eq)
    [1899] = { AttackPower = 15 },                 -- Weapon - Unholy Weapon (Proc curse eq)
    [1894] = { AttackPower = 10 },                 -- Weapon - Icy Chill (Proc chill eq)

    -- Temporary weapon enchantments that wowsims gives as effect code, so the generated data has no stats for them
    [2506] = { MeleeCrit = 2, RangedCrit = 2 },    -- Elemental Sharpening Stone (+2% crit; simbot: about a 2% scope's worth to a hunter)

    -- Not in WoW Forever yet (raids it has not opened)
    [2505] = { HealingPower = 55 },                -- Weapon - Healing Power (+55 Healing, +19 Spell Damage)
    [2613] = { Threat = 2 },                       -- Gloves - Threat (+2% Threat)
    [2621] = { Threat = -2 },                      -- Cloak - Subtlety (-2% Threat)
}

-- Enchantments whose worth no one set of stats can say, because it depends on the class and talent tree: what each
-- is worth to the specs it helps, in points of their stats (hand-made, with the why). [enchantID] = { name, why,
-- role, [CLASS] = { [specIndex] = stats } }, the spec index as GSI_ClassicData.Classes numbers the trees. The value
-- counts only while the spec is scored in that role (a Discipline priest played for damage gets nothing from a
-- healer's value); a spec not listed gets nothing. They win over KnownEnchants and the generated stats, and give way
-- to the enchant sweep's value where it simmed the spec (EnchantSimValues).
GSI_EnchantBonus.SpecEnchants = {
    [8216] = {
        name = "Enchant Weapon - Insight",
        why = "A 35% chance on each spell cast for +100% Spirit for 10 sec (wowsims/forever). Simmed on hive with"
            .. " simbot (wowsims c49ced4, 2026-12-15): each healer's pre-raid gear of the site's build, 180 sec of"
            .. " raid healing paced to run out of mana at the end, 100,000 iterations. The HPS it adds over no"
            .. " weapon enchantment, as the healing power that adds as much (measured with 2H Mighty Healing Power's"
            .. " 100, Healing Power's 55 on the paladin's one-hand weapon). Spirit counts where it regenerates mana"
            .. " while casting and where it turns into healing, so Holy priests and Restoration druids gain most."
            .. " In fights longer than 3 minutes mana regeneration is worth more, Insight with it.",
        role = "healer",
        PRIEST = { [1] = { HealingPower = 42 }, [2] = { HealingPower = 78 } },
        DRUID = { [4] = { HealingPower = 78 } },
        SHAMAN = { [3] = { HealingPower = 54 } },
        PALADIN = { [1] = { HealingPower = 26 } },
    },
}

-- Extracts the enchantID from an ItemLink (|Hitem:itemID:enchantID:...)
function GSI_EnchantBonus:GetEnchantIDFromLink(itemLink)
    if not itemLink then return nil end
    local enchantID = itemLink:match("|Hitem:%d+:(%d+):")
    return enchantID and tonumber(enchantID) or nil
end

-- What the generated enchantments give (LibForeverItemData's Data/Enchants.lua: wowsims/forever's enchantments),
-- nil where the library is not loaded. Tables from load: reading them builds nothing.
local function GeneratedStats()
    local lib = LibStub and LibStub("LibForeverItemData-1.0", true)
    return lib and lib.EnchantStats
end

-- The stats an enchantment states (the generated ones), a flat damage bonus on a weapon's hits as weapon DPS by the
-- speed of the weapon it is on (itemLink; a usual speed where that is not known); nil when it states none
local function OwnStats(enchantID, itemLink)
    local stats = GeneratedStats()
    local s = stats and stats[enchantID]
    if not s or not s.wd then return s end
    local out = {}
    for k, v in pairs(s) do
        if k ~= "wd" then out[k] = v end
    end
    local loc = itemLink and select(4, GetItemInfoInstant(itemLink))
    local info = itemLink and GSI_ItemScore and GSI_ItemScore.GetWeaponInfo and GSI_ItemScore:GetWeaponInfo(itemLink)
    local speed = info and info.speed
    if not speed or speed <= 0 then speed = (loc == "INVTYPE_2HWEAPON") and 3.5 or 2.6 end
    local key = (loc == "INVTYPE_RANGED" or loc == "INVTYPE_RANGEDRIGHT") and "RangedDPS" or "WeaponDamage"
    out[key] = (out[key] or 0) + s.wd / speed
    return out
end

-- What an enchantment gives: the hand-made values above where there are some (procs as stats, health as stamina),
-- else the generated ones; and whether they are hand-made.
function GSI_EnchantBonus:GetEnchantStats(enchantID, itemLink)
    if not enchantID or enchantID == 0 then return nil end
    local known = self.KnownEnchants[enchantID]
    if known then return known, true end
    return OwnStats(enchantID, itemLink), false
end

-- Healers whose enchantments the sweep simmed, in healing power (their trees' wowsims specs): the priest healer's
-- template leads in Holy, so Discipline keeps its hand-made values. Damage and threat specs: GSI_ItemScore:SimSpecKey.
local SIM_HEALERS = {
    PALADIN = { "paladin_holy" },
    PRIEST  = { nil, "priest_healer" },
    SHAMAN  = { nil, nil, "shaman_restoration" },
    DRUID   = { nil, nil, nil, "druid_restoration" },
}

-- Stats a simmed value holds: what adds damage, threat or healing in the sim, and the mana that paces a healer's.
-- A hand-made proc's other stats (survival) still count beside it.
local SIM_COVERS = {
    Strength = true, Agility = true, Intellect = true, Spirit = true,
    AttackPower = true, RangedAttackPower = true, FeralAttackPower = true,
    SpellPower = true, HealingPower = true, ArcaneSpellPower = true, FireSpellPower = true, FrostSpellPower = true,
    HolySpellPower = true, NatureSpellPower = true, ShadowSpellPower = true,
    Hit = true, Crit = true, Haste = true, ArmorPenetration = true, AvoidanceReduction = true, SpellPenetration = true,
    MP5 = true, Mana = true, WeaponDamage = true, RangedDPS = true,
}

-- What simbot's enchant sweep found the enchantment's procs worth to the spec scored (LibForeverTrinketData's
-- EnchantSimValues): value and the stat it counts in, or nil where the sweep did not sim it for that spec (no
-- sim code for it, a tank scored for survival, a healer tree no template leads in, a healer played for damage).
-- slotID: the weapon slot it goes on, for the off hand's own value where the sweep simmed one.
local function SimmedValue(enchantID, overrideSpecIndex, overrideMode, slotID)
    local LFTD = LibStub and LibStub("LibForeverTrinketData-1.0", true)
    local SW = GSI_StatWeights
    if not (LFTD and LFTD.GetEnchantSimValue and SW and GSI_ItemScore and GSI_ItemScore.SimSpecKey) then return nil end
    local class = GSI_ClassicData and GSI_ClassicData.GetPlayerClass and GSI_ClassicData:GetPlayerClass()
    local specIndex = overrideSpecIndex or (SW.GetActiveSpecIndex and SW:GetActiveSpecIndex())
    local mode = SW.ResolveActiveMode and SW:ResolveActiveMode(class, specIndex, overrideMode)
    local simSpec = GSI_ItemScore:SimSpecKey(class, specIndex, mode)
    if not simSpec and SW.GetRole and SW:GetRole(overrideSpecIndex, overrideMode) == "healer" then
        simSpec = SIM_HEALERS[class or ""] and SIM_HEALERS[class][specIndex or 0]
    end
    if not simSpec then return nil end
    return LFTD:GetEnchantSimValue(enchantID, simSpec, slotID)
end

-- What a SpecEnchants entry is worth to the spec scored (the active one unless overrideSpecIndex): its stats, nil
-- when the spec is not listed or is not scored in the entry's role
local function SpecStats(entry, overrideSpecIndex, overrideMode)
    local SW = GSI_StatWeights
    if not (SW and SW.GetRole) or SW:GetRole(overrideSpecIndex, overrideMode) ~= entry.role then return nil end
    local class = GSI_ClassicData and GSI_ClassicData.GetPlayerClass and GSI_ClassicData:GetPlayerClass()
    local specIndex = overrideSpecIndex or (SW.GetActiveSpecIndex and SW:GetActiveSpecIndex())
    local byClass = class and entry[class]
    return byClass and specIndex and byClass[specIndex] or nil
end

-- Whose hit, crit and haste an enchantment of some attacks only (the generated MeleeHaste, RangedHaste, SpellHaste
-- ...) gives the spec scored: "Spell" for casters and healers, "Ranged" for Beast Mastery and Marksmanship hunters,
-- else "Melee". A Survival hunter's is "Melee": GSI's Survival profile is the melee build, its Crit and Haste weights
-- are its melee attacks' (a scope's ranged crit at that weight would count about three times its worth).
local function AttackSide(overrideSpecIndex, overrideMode, healer)
    local SW = GSI_StatWeights
    if healer or (SW and SW.IsCasterSpec and SW:IsCasterSpec(overrideSpecIndex)) then return "Spell" end
    local class = GSI_ClassicData and GSI_ClassicData.GetPlayerClass and GSI_ClassicData:GetPlayerClass()
    if class ~= "HUNTER" then return "Melee" end
    local specIndex = overrideSpecIndex or (SW and SW.GetActiveSpecIndex and SW:GetActiveSpecIndex())
    return specIndex == 3 and "Melee" or "Ranged"
end

-- An enchantment's score for the spec and mode (the item it is on: itemLink, for a weapon's speed; slotID, the slot
-- that item is in, for a value simmed per hand: a dual wielder's temporary enchantments). Where the enchant sweep
-- simmed it for the spec, what the sim found its procs worth (never below 0), its own stats and the survival part of
-- its hand-made value; elsewhere its SpecEnchants value, else its KnownEnchants or generated stats.
function GSI_EnchantBonus:ScoreEnchant(enchantID, itemLink, overrideSpecIndex, overrideMode, slotID)
    if not enchantID or enchantID == 0 then return 0 end
    local weights = GSI_StatWeights and GSI_StatWeights:GetWeights(overrideSpecIndex, overrideMode) or {}
    local enchantStats, handMade
    local score = 0
    local simmed, ref = SimmedValue(enchantID, overrideSpecIndex, overrideMode, slotID)
    local simScore = simmed and GSI_ItemScore.SimPointsScore and GSI_ItemScore:SimPointsScore(math.max(0, simmed), ref, weights)
    local specEntry = self.SpecEnchants[enchantID]
    if simScore then
        score = simScore
        handMade = false
        enchantStats = {}
        for stat, value in pairs(OwnStats(enchantID, itemLink) or {}) do enchantStats[stat] = value end
        for stat, value in pairs(self.KnownEnchants[enchantID] or {}) do
            if not SIM_COVERS[stat] and enchantStats[stat] == nil then enchantStats[stat] = value end
        end
    elseif specEntry then
        enchantStats, handMade = SpecStats(specEntry, overrideSpecIndex, overrideMode), true
    else
        enchantStats, handMade = self:GetEnchantStats(enchantID, itemLink)
    end
    if not enchantStats then return score end

    local healer = GSI_StatWeights and GSI_StatWeights.GetRole
        and GSI_StatWeights:GetRole(overrideSpecIndex, overrideMode) == "healer"
    local side

    for stat, value in pairs(enchantStats) do
        local skip = false
        -- hit, crit or haste of some attacks only: the spec's own attacks' are its Hit, Crit or Haste, the others'
        -- nothing (Iron Counterweight's attack speed on a caster's staff)
        local sided, key = stat:match("^(%u%l+)(%u%l+)$")
        if (sided == "Melee" or sided == "Ranged" or sided == "Spell")
            and (key == "Hit" or key == "Crit" or key == "Haste") then
            side = side or AttackSide(overrideSpecIndex, overrideMode, healer)
            if sided == side then stat = key else skip = true end
        end
        local w = weights[stat]
        if skip then
            -- hit, crit or haste of other attacks than the spec's
        elseif stat == "HealingPower" and not healer and (not handMade or (enchantStats.SpellPower or 0) > 0) then
            -- healing is nothing to a damage dealer: the generated stats carry an enchantment's spell damage apart
            -- (Mighty Healing Power's 100 healing and 34 damage, a mana oil's healing and no damage). Only the
            -- hand-made ones name the healing alone, and count the third of it that is damage, as items do.
            skip = true
        elseif stat == "SpellPower" and healer then
            if enchantStats.HealingPower then
                -- a healing enchantment carries its healing apart: its smaller spell damage does not heal
                skip = true
            else
                -- spell damage and healing alike: healing for a healer
                w = weights.HealingPower or 1.0
            end
        end
        if not skip then
            if w == nil then
                w = (GSI_Config and GSI_Config.TertiaryWeights and GSI_Config.TertiaryWeights[stat]) or 0
            end
            score = score + (value * w)
        end
    end

    return score
end

-- Whether the enchantments on gear count in its score: one rule for every score GSI shows (item tooltips and icons,
-- the window's total, another player's gear on their tooltip), so they can be held against each other. Not while
-- "Ignore item enchants" is on (the default: an item is judged by itself, and a new one comes without one).
function GSI_EnchantBonus:Counted()
    local ignore = GearSetImproverDB and GearSetImproverDB.ignoreEnchants
    if ignore == nil then ignore = (GSI_Config and GSI_Config.IgnoreEnchants ~= false) end
    return not ignore
end

-- Calculates the score contribution of the item's enchant for the given spec and mode
function GSI_EnchantBonus:GetEnchantScore(itemLink, overrideSpecIndex, overrideMode)
    return self:ScoreEnchant(self:GetEnchantIDFromLink(itemLink), itemLink, overrideSpecIndex, overrideMode)
end
