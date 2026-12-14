-- ============================================================
-- GearSetImprover - Profiles_v2_2.lua (WoW Forever v2.2)
-- Source: Theorycrafting Review v2.2 (2026-11-03 / Client 1.60.1.70707 Official Launch)
-- The profiles below and in Profiles_<armor>.lua are the hand-made base. Profiles_Sim.lua,
-- generated from the wowsims/forever sim results by tools/weights/update.js, puts the simmed
-- weights over them at load (ApplySimWeights): every damage profile, the AoE profiles that have
-- a rotation, the tanks' threat profiles and the healers. Tank survival profiles stay hand-made.
-- ============================================================

GSI_Config = GSI_Config or {}

GSI_Config.Version_v2_2 = "2.2"
GSI_Config.Version = "2.2"
GSI_Config.Stand_v2_2 = "2026-11-19"
GSI_Config.Stand = "2026-11-26"

GSI_Config.Rules_v2_2 = {
    ["merged_hit_crit"] = true,
    ["heal_to_damage"] = {
        ["factor"] = 0.3333333333333333,
        ["applies_to"] = "all non-healer profiles: HEAL_weight = SPELL_DMG_weight / 3",
    },
    ["healer_spell_damage_weight"] = 0,
    ["wand_spell_damage"] = false,
    ["slot_rules"] = {
        "Compare within matching equipment slots only",
        "Feral Cat/Bear: Shields and Held In Off-Hand items = Score 0",
        "Feral: Auto-attack DPS in Cat/Bear uses equipped weapon DPS (normalized to 1.0s Cat / 2.5s Bear)"
    },
    ["hit_cap_note"] = "Hit/Crit on Forever items are flat percentage values. Raid boss caps (Level 63): Yellow Hit 9%, Dual-Wield White Cap 24.6-27%, Spell Hit 16%.",
    ["spell_power_item_line"] = "Caster items use 'Increases spell power': maps 1:1 to SPELL_DMG for DPS and HealingPower for healers.",
    ["avoid_red"] = {
        ["unit"] = "flat percent",
        ["note"] = "Boss dodge = 5.6% (Level 63 vs. 300 Weapon Skill). Parry only applies from the front.",
        ["dps_cap_pct"] = 5.6,
    },
    ["release_status"] = "WoW Forever Post-Launch Hotfix Audit (Client 1.60.1.70755, Stand 2026-11-19)",
}
GSI_Config.Rules_v2_1 = GSI_Config.Rules_v2_2

GSI_Config.Profiles_v2_2 = GSI_Config.Profiles_v2_2 or {}

GSI_Config.SpecModeToProfileID_v2_2 = {
    ["WARRIOR:1:ST"] = "krieger_waffen",
    ["WARRIOR:1:AOE"] = "krieger_waffen_aoe",
    ["WARRIOR:2:ST"] = "krieger_furor",
    ["WARRIOR:2:AOE"] = "krieger_furor_aoe",
    ["WARRIOR:3:Survival"] = "krieger_schutz",
    ["WARRIOR:3:Threat"] = "krieger_schutz_threat",
    ["WARRIOR:3:DMG"] = "krieger_schutz_threat",
    ["PALADIN:1:ST"] = "paladin_heilig",
    ["PALADIN:1:AOE"] = "paladin_heilig_aoe",
    ["PALADIN:2:Survival"] = "paladin_schutz",
    ["PALADIN:2:Threat"] = "paladin_schutz_threat",
    ["PALADIN:2:DMG"] = "paladin_schutz_threat",
    ["PALADIN:3:ST"] = "paladin_vergeltung",
    ["PALADIN:3:AOE"] = "paladin_vergeltung_aoe",
    ["HUNTER:1:ST"] = "j_ger_tierherrschaft",
    ["HUNTER:1:AOE"] = "j_ger_tierherrschaft_aoe",
    ["HUNTER:2:ST"] = "j_ger_treffsicherheit",
    ["HUNTER:2:AOE"] = "j_ger_treffsicherheit_aoe",
    ["HUNTER:3:ST"] = "j_ger_ueberleben",
    ["HUNTER:3:AOE"] = "j_ger_ueberleben_aoe",
    ["ROGUE:1:ST"] = "schurke_meucheln",
    ["ROGUE:1:AOE"] = "schurke_meucheln_aoe",
    ["ROGUE:2:ST"] = "schurke_kampf",
    ["ROGUE:2:AOE"] = "schurke_kampf_aoe",
    ["ROGUE:3:ST"] = "schurke_taeuschung",
    ["ROGUE:3:AOE"] = "schurke_taeuschung_aoe",
    ["PRIEST:1:ST"] = "priester_disziplin",
    ["PRIEST:1:AOE"] = "priester_disziplin_aoe",
    ["PRIEST:1:DPS"] = "priester_disziplin_dps",
    ["PRIEST:2:ST"] = "priester_heilig",
    ["PRIEST:2:AOE"] = "priester_heilig_aoe",
    ["PRIEST:3:ST"] = "priester_schatten",
    ["PRIEST:3:AOE"] = "priester_schatten_aoe",
    ["SHAMAN:1:ST"] = "schamane_elementar",
    ["SHAMAN:1:AOE"] = "schamane_elementar_aoe",
    ["SHAMAN:2:ST"] = "schamane_verstaerker",
    ["SHAMAN:2:AOE"] = "schamane_verstaerker_aoe",
    ["SHAMAN:3:ST"] = "schamane_wiederherstellung",
    ["SHAMAN:3:AOE"] = "schamane_wiederherstellung_aoe",
    ["MAGE:1:ST"] = "magier_arkan",
    ["MAGE:1:AOE"] = "magier_arkan_aoe",
    ["MAGE:2:ST"] = "magier_feuer",
    ["MAGE:2:AOE"] = "magier_feuer_aoe",
    ["MAGE:3:ST"] = "magier_frost",
    ["MAGE:3:AOE"] = "magier_frost_aoe",
    ["WARLOCK:1:ST"] = "hexenmeister_gebrechen",
    ["WARLOCK:1:AOE"] = "hexenmeister_gebrechen_aoe",
    ["WARLOCK:2:ST"] = "hexenmeister_daemonologie",
    ["WARLOCK:2:AOE"] = "hexenmeister_daemonologie_aoe",
    ["WARLOCK:3:ST"] = "hexenmeister_zerstoerung",
    ["WARLOCK:3:AOE"] = "hexenmeister_zerstoerung_aoe",
    ["DRUID:1:ST"] = "druide_gleichgewicht",
    ["DRUID:1:AOE"] = "druide_gleichgewicht_aoe",
    ["DRUID:2:Survival"] = "druide_baer",
    ["DRUID:2:Threat"] = "druide_baer_threat",
    ["DRUID:2:DMG"] = "druide_baer_threat",
    ["DRUID:3:ST"] = "druide_katze",
    ["DRUID:3:AOE"] = "druide_katze_aoe",
    ["DRUID:4:ST"] = "druide_wiederherstellung",
    ["DRUID:4:AOE"] = "druide_wiederherstellung_aoe",
}
GSI_Config.SpecModeToProfileID = GSI_Config.SpecModeToProfileID_v2_2

-- Whether a spec has its own profile for a mode ("PRIEST", 1, "DPS").
function GSI_Config:SpecHasMode(class, specIndex, mode)
    local map = self.SpecModeToProfileID_v2_2
    return (map and class and specIndex and mode
        and map[class .. ":" .. tostring(specIndex) .. ":" .. tostring(mode)]) ~= nil
end

-- The weights mode (weightMode: ST, AOE or DPS) is shared by every spec, but
-- only Discipline has DPS (played for damage, Smite): the other specs are
-- scored in ST while it is on.
function GSI_Config:NormalizeWeightMode(class, specIndex, mode)
    if mode == "DPS" and not self:SpecHasMode(class, specIndex, "DPS") then return "ST" end
    return mode
end

function GSI_Config:GetProfileV22(class, specIndex, mode)
    if not class then
        class = (GSI_ClassicData and GSI_ClassicData.GetPlayerClass and GSI_ClassicData:GetPlayerClass())
            or select(2, UnitClass("player")) or "WARRIOR"
    end
    if not specIndex then
        specIndex = (GSI_StatWeights and GSI_StatWeights.GetActiveSpecIndex and GSI_StatWeights:GetActiveSpecIndex()) or 1
    end
    local modeKey = mode or "ST"
    if modeKey == "default" then modeKey = "ST" end

    local mapping = GSI_Config.SpecModeToProfileID_v2_2 or GSI_Config.SpecModeToProfileID or {}
    local lookupKey = class .. ":" .. specIndex .. ":" .. modeKey
    local profID = mapping[lookupKey]
    if not profID then
        lookupKey = class .. ":" .. specIndex .. ":ST"
        profID = mapping[lookupKey]
    end
    if not profID then
        lookupKey = class .. ":" .. specIndex .. ":Survival"
        profID = mapping[lookupKey]
    end
    if profID and GSI_Config.Profiles_v2_2 and GSI_Config.Profiles_v2_2[profID] then
        return GSI_Config.Profiles_v2_2[profID]
    end
    return nil
end

-- Universal alias: Prefer v2.2 profiles
GSI_Config.GetProfile = GSI_Config.GetProfileV22

-- Backward-compatibility redirect for legacy v2.1 callers
function GSI_Config:GetProfileV21(class, specIndex, mode)
    return self:GetProfileV22(class, specIndex, mode)
end

-- ============================================================
-- Stat Normalization & GetProfileWeights (ItemScore / StatWeights API)
-- ============================================================
local PROFILE_STAT_MAP = {
    STR = "Strength",
    AGI = "Agility",
    STA = "Stamina",
    INT = "Intellect",
    SPI = "Spirit",
    SPIRIT = "Spirit",
    MANA = "Mana",
    SPEED = "Speed",
    ARMOR = "Armor",
    ARP = "ArmorPenetration",
    ARMOR_PEN = "ArmorPenetration",
    ARMOR_PENETRATION = "ArmorPenetration",
    DEFENSE = "Defense",
    DODGE = "Dodge",
    PARRY = "Parry",
    BLOCK = "Block",
    BLOCK_CHANCE = "Block",
    BLOCK_VALUE = "BlockValue",
    AP = "AttackPower",
    FERAL_AP = "FeralAttackPower",
    RAP = "RangedAttackPower",
    SPELL_DMG = "SpellPower",
    SPELL_POWER = "SpellPower",
    HEAL = "HealingPower",
    HIT = "Hit",
    SPELL_HIT = "Hit",
    CRIT = "Crit",
    SPELL_CRIT = "Crit",
    HASTE = "Haste",
    SPELL_HASTE = "Haste",
    MP5 = "MP5",
    HP5 = "HP5",
    WEAPON_DPS = "WeaponDamage",
    WEAPON_DPS_MH = "WeaponDamage",
    WEAPON_DPS_OH = "WeaponDamageOH",
    WEAPON_DPS_RANGED = "RangedDPS",
    RANGED_DPS = "RangedDPS",
    WEAPON_SPEED = "WeaponSpeed",
    WEAPON_SKILL = "WeaponSkill",
    AVOID_RED = "AvoidanceReduction",
    SPELL_PEN = "SpellPenetration",
    HOLY = "HolySpellPower",
    HOLY_SP = "HolySpellPower",
    FIRE = "FireSpellPower",
    FIRE_DMG = "FireSpellPower",
    FROST = "FrostSpellPower",
    FROST_DMG = "FrostSpellPower",
    FROST_SPELL_DMG = "FrostSpellPower",
    SHADOW = "ShadowSpellPower",
    SHADOW_DMG = "ShadowSpellPower",
    ARCANE = "ArcaneSpellPower",
    ARCANE_DMG = "ArcaneSpellPower",
    NATURE = "NatureSpellPower",
    NATURE_DMG = "NatureSpellPower",
}

function GSI_Config:NormalizeProfileWeights(rawWeights)
    if not rawWeights then return nil end
    local normalized = {}
    for k, v in pairs(rawWeights) do
        local mappedKey = PROFILE_STAT_MAP[k] or k
        normalized[mappedKey] = v
    end
    return normalized
end

GSI_Config._normalizedProfileWeightsCache = GSI_Config._normalizedProfileWeightsCache or {}

function GSI_Config:GetProfileWeights(class, specIndex, mode)
    local prof = self:GetProfile(class, specIndex, mode)
    if prof and prof.weights then
        local cacheKey = prof.id
        if cacheKey and self._normalizedProfileWeightsCache[cacheKey] then
            return self._normalizedProfileWeightsCache[cacheKey]
        end
        local norm = self:NormalizeProfileWeights(prof.weights)
        if cacheKey and norm then
            self._normalizedProfileWeightsCache[cacheKey] = norm
        end
        return norm
    end
    return nil
end

-- ============================================================
-- Simmed weights (Profiles_Sim.lua, generated by tools/simweights from wowsims/forever)
-- ============================================================
-- sim = { meta = { wowsims, date, ... }, profiles = { [id] = { weights = { Crit = 14.2, ... }, spellHit = false,
-- points = { Hit = { { 3.0, 24.4 }, { 9.0, 8.4 }, { 19.0, 4.0 } }, AvoidanceReduction = { ... } } } } }.
-- Each simmed stat replaces the profile's weight for it (every alias of it, so "SPELL_HIT" and "HIT" cannot
-- disagree). Hit and expertise come as points, ascending: the weight of the next points at a total % on the
-- character sheet. They go onto the profile's cap: a tier takes the mean of the points inside it, what is past the
-- last tier (or past the cap) goes to above_w, and the profile's weight is the first tier's, or without tiers the
-- lowest point's below the cap. A tier or side without a point keeps its hand-made value. A profile without the cap
-- gets one (ItemScore then takes its threshold from GSI_Config.Caps). Stats the sim did not measure keep the
-- profile's values.
local SIM_CAP_KEYS = { Hit = { "HIT", "SPELL_HIT" }, AvoidanceReduction = { "AVOID_RED" } }
local SIM_DEFAULT_CAP = { HIT = 9, SPELL_HIT = 16, AVOID_RED = 5.6 }

local function SetProfileWeight(p, stat, v)
    for raw in pairs(p.weights) do
        if (PROFILE_STAT_MAP[raw] or raw) == stat then p.weights[raw] = nil end
    end
    p.weights[stat] = v
end

local function MeanOfPoints(points, from, to)
    local sum, n = 0, 0
    for _, pt in ipairs(points) do
        local at, w = pt[1], pt[2]
        if type(at) == "number" and type(w) == "number" and at >= from and at < to then
            sum, n = sum + w, n + 1
        end
    end
    if n > 0 then return sum / n end
end

local function ApplyCapPoints(p, stat, points, spellHit)
    local keys = SIM_CAP_KEYS[stat]
    if not keys or type(points) ~= "table" or #points == 0 then return end
    if type(p.caps) ~= "table" then p.caps = {} end
    local key, cap
    for _, k in ipairs(keys) do
        if type(p.caps[k]) == "table" then
            key, cap = k, p.caps[k]
            break
        end
    end
    if not cap then
        key = (stat == "Hit" and spellHit) and "SPELL_HIT" or keys[1]
        cap = {}
        p.caps[key] = cap
    end
    local below
    if type(cap.tiers) == "table" and #cap.tiers > 0 then
        local last = 0
        for i, tier in ipairs(cap.tiers) do
            local from, to = tier.from_pct or 0, tier.to_pct or 999
            if to < 900 and to > last then last = to end
            local w = MeanOfPoints(points, from, to)
            if w then tier.w = w end
            if i == 1 then below = tier.w end
        end
        local above = last > 0 and MeanOfPoints(points, last, math.huge)
        if above then cap.above_w = above end
    else
        local limit = cap.cap_total_pct or cap.cap_total or SIM_DEFAULT_CAP[key] or 0
        for _, pt in ipairs(points) do
            -- the lowest point below the cap: the one furthest from running into it
            if type(pt[1]) == "number" and pt[1] < limit then
                below = pt[2]
                break
            end
        end
        -- The sim's cap can sit lower than GSI's: a later point below GSI's that is worth next to nothing (under a
        -- tenth of the lowest) is already past it (Shadow AoE: 7.4 at 5%, 0.2 at 9%, GSI's cap 10%), so the cap
        -- moves down to it.
        if type(below) == "number" and below > 0 then
            for _, pt in ipairs(points) do
                if type(pt[1]) == "number" and type(pt[2]) == "number" and pt[1] < limit and pt[2] < below * 0.1 then
                    limit = pt[1]
                    cap.cap_total_pct = limit
                    break
                end
            end
        end
        local above = MeanOfPoints(points, limit, math.huge)
        if above then cap.above_w = above end
    end
    if type(below) == "number" then SetProfileWeight(p, stat, below) end
end

function GSI_Config:ApplySimWeights(sim)
    if type(sim) ~= "table" or type(sim.profiles) ~= "table" then return end
    local profiles = self.Profiles_v2_2 or {}
    for id, s in pairs(sim.profiles) do
        local p = profiles[id]
        if type(p) == "table" and type(p.weights) == "table" and type(s.weights) == "table" then
            for stat, v in pairs(s.weights) do SetProfileWeight(p, stat, v) end
            if type(s.points) == "table" then
                for stat, points in pairs(s.points) do ApplyCapPoints(p, stat, points, s.spellHit) end
            end
            -- the sim run the weights are from: the file's, or the profile's own when it comes from another
            p.simmed = (type(s.meta) == "table" and s.meta) or sim.meta or true
        end
    end
    if type(sim.meta) == "table" and type(sim.meta.date) == "string" and sim.meta.date ~= "" then
        self.Stand_v2_2 = sim.meta.date
    end
    self._normalizedProfileWeightsCache = {}
end

-- ============================================================
-- Registration (Profiles_<armor>.lua) and the defense weights
-- ============================================================
-- Each point of defense against a level-63 boss is 0.04 % more chance for it to miss and, where the class
-- can, to be dodged, parried and blocked (wowsims MissDodgeParryBlockCritChancePerDefense), and 0.04 % less
-- chance to be crit until the cap (caps.DEFENSE, 440), where crits are gone. Past the cap only the avoidance is
-- left: priced at the profile's own weights for it, a miss as much as a dodge, parry and block only where the
-- profile weighs them. Below the cap the crit reduction is taken as worth as much again, so the weight there is
-- twice that. A profile with caps.DEFENSE therefore gives the cap and its avoidance weights, not defense weights;
-- the sims measure none of these stats, so ApplySimWeights leaves them as derived here.
local DEFENSE_AVOIDANCE_PER_POINT = 0.04
local DEFENSE_BELOW_CAP_FACTOR = 2

local function DeriveDefenseWeights(p)
    local cap = type(p.caps) == "table" and p.caps.DEFENSE
    if type(cap) ~= "table" or type(p.weights) ~= "table" then return end
    local w = GSI_Config:NormalizeProfileWeights(p.weights)
    local avoidance = 2 * (w.Dodge or 0) + (w.Parry or 0) + (w.Block or 0)
    if avoidance <= 0 then return end
    local above = DEFENSE_AVOIDANCE_PER_POINT * avoidance
    cap.above_w = above
    -- one weight below the cap and one past it, the same for ItemScore and the optimizer
    cap.tiers = nil
    SetProfileWeight(p, "Defense", DEFENSE_BELOW_CAP_FACTOR * above)
end

function GSI_Config:RegisterProfiles(tbl)
    local profiles = self.Profiles_v2_2
    for id, p in pairs(tbl) do
        profiles[id] = p
        DeriveDefenseWeights(p)
    end
end
