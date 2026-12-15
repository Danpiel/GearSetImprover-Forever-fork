-- ============================================================
-- GearSetImprover - Overrides.lua (WoW Forever)
-- Manually maintained numerical values for procs, on-use, and special effects.
-- This table is their only source: edit it here (docs/ARCHITECTURE.md, Weights).
-- Formula: Value = Effect x Uptime (proc chance, duration, cooldown).
-- Items marked flatStat = true represent pure flat tooltip stats already
-- parsed by ItemScore and are excluded by default to prevent double-counting.
-- damageOnly = true: the effect adds damage only, so healer specs score 0.
-- healerOnly = true: the effect adds healing only, so every spec but the
-- healers' scores 0. Healing is valued as ItemScore's TRINKET_VALUE does:
-- 1 healing per second = 3.5 healing power.
-- An effect against one kind of foe (context Undead, Dragonkin, ...) scores
-- 0: it pays off only while that foe is the target, and counted it ranked
-- such an item above ones that help in every fight. Its entry stays for the
-- tooltip line that names the effect. The tooltip scan and the item and
-- trinket data leave these effects out as well (TooltipScanner, Libs).
-- ============================================================

GSI_Overrides = {}

local GetItemInfoInstantFn = (C_Item and C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant

-- [itemID] = { name, reason, profiles = { CLASS = value, DEFAULT = value }, flags }
GSI_Overrides.Database = {
    -- Taldramir's wisp: neither the client nor Wowhead gives the chance, only the 10 s cooldown. Taken as 10 %
    -- of 20 heals a minute (LibForeverTrinketData's casts per minute): a wisp every 30 s, so the cooldown does
    -- not bind; 720 / 30 = 24 healing per second, a quarter of it overhealing (it lands on the target just
    -- healed) = 18, x 3.5 = 63 healing power. Its stats are those of Branch of the Tree of Life (266152): the
    -- wisp is all that sets the legendary apart, and without it the two tied.
    [266153] = {
        name = "Taldramir, the Whispering Wood",
        version = "2.1.3",
        healerOnly = true,
        reason = "Proc: healing spells may give the target a wisp, 720 healing over 18s (10s cooldown; ~18 HPS = 63 healing)",
        profiles = { DEFAULT = 63.0 }
    },
    [11815] = {
        name = "Hand of Justice",
        version = "0.9.0",
        meleeHitProc = true,
        reason = "Proc: 2% chance on hit for 1 extra attack (Effect x Uptime = ~22 AP eq)",
        profiles = { WARRIOR = 22.0, ROGUE = 26.0, PALADIN = 18.0, HUNTER = 8.0, DEFAULT = 20.0 }
    },
    [13965] = {
        name = "Blackhand's Breadth",
        version = "0.9.0",
        flatStat = true,
        reason = "+2% Critical Strike Chance (Flat Stat Conversion - parsed from tooltip)",
        profiles = { WARRIOR = 28.0, ROGUE = 28.0, HUNTER = 28.0, DEFAULT = 26.0 }
    },
    [11684] = {
        name = "Ironfoe",
        version = "0.9.0",
        meleeHitProc = true,
        reason = "Proc: Chance on hit to gain 2 extra attacks on next swing (~35 AP eq)",
        profiles = { WARRIOR = 38.0, ROGUE = 35.0, DEFAULT = 30.0 }
    },
    [17112] = {
        name = "Empyrean Demolisher",
        version = "0.9.0",
        meleeHitProc = true,
        reason = "Proc: +20% Melee Attack Speed for 10 sec (PPM 2.8 = ~32 AP eq)",
        profiles = { WARRIOR = 32.0, ROGUE = 34.0, DEFAULT = 28.0 }
    },
    [19019] = {
        name = "Thunderfury, Blessed Blade of the Windseeker",
        version = "0.9.0",
        meleeHitProc = true,
        reason = "Proc: 300 Nature Damage + 20% Attack Speed Slow + AoE Threat (High Tank/Threat Proc)",
        profiles = { WARRIOR = 85.0, ROGUE = 60.0, PALADIN = 75.0, DEFAULT = 70.0 }
    },
    [19289] = {
        name = "Darkmoon Card: Maelstrom",
        version = "0.9.0",
        meleeHitProc = true,
        reason = "Proc: 200-300 Nature Damage on melee hit (~24 AP eq)",
        profiles = { WARRIOR = 24.0, ROGUE = 26.0, PALADIN = 22.0, SHAMAN = 24.0, DEFAULT = 22.0 }
    },
    [19288] = {
        name = "Darkmoon Card: Blue Dragon",
        version = "0.9.0",
        casterOnly = true,
        reason = "Proc: 2% on spell cast for 100% mana regen while casting for 15s (~28 MP5 eq)",
        profiles = { PRIEST = 45.0, DRUID = 40.0, SHAMAN = 38.0, PALADIN = 35.0, MAGE = 30.0, DEFAULT = 30.0 }
    },
    [20130] = {
        name = "Diamond Flask",
        version = "0.9.0",
        physicalOnly = true,
        reason = "On-Use: +75 AP for 60s (360s CD = 12.5 AP avg) + 9 HP/5 sec",
        profiles = { WARRIOR = 22.0, DEFAULT = 15.0 }
    },
    [14551] = {
        name = "Edgemaster's Handguards",
        version = "0.9.0",
        flatStat = true,
        reason = "Equip: +7 Sword/Axe/Dagger Skill (Flat Stat Conversion - parsed from tooltip)",
        profiles = { WARRIOR = 65.0, ROGUE = 50.0, DEFAULT = 45.0 }
    },
    [13143] = {
        name = "Mark of the Chosen",
        version = "0.9.0",
        reason = "Proc: 2% chance when struck to gain +25 to all stats for 60s (Uptime ~60% in combat)",
        profiles = { WARRIOR = 35.0, DRUID = 38.0, PALADIN = 35.0, DEFAULT = 25.0 }
    },
    [19379] = {
        name = "Neltharion's Tear",
        version = "0.9.0",
        flatStat = true,
        reason = "Equip: +44 Spell Damage/Healing and +2% Spell Hit (Flat Stat Conversion - parsed from tooltip)",
        profiles = { MAGE = 74.0, WARLOCK = 76.0, PRIEST = 65.0, DEFAULT = 60.0 }
    },
    [19395] = {
        name = "Rejuvenating Gem",
        version = "0.9.0",
        flatStat = true,
        reason = "Equip: +9 MP5 and +66 Healing Spells (Flat Stat Conversion - parsed from tooltip)",
        profiles = { PRIEST = 72.0, DRUID = 68.0, SHAMAN = 68.0, PALADIN = 65.0, DEFAULT = 60.0 }
    },
    [13209] = {
        name = "Seal of the Dawn",
        version = "0.9.0",
        reason = "Equip: +78 Attack Power against Undead",
        situational = true,
        context = "Undead",
        profiles = { DEFAULT = 0.0 }
    },
    [19812] = {
        name = "Rune of the Dawn",
        version = "0.9.0",
        reason = "Equip: +46 Spell Damage against Undead",
        situational = true,
        context = "Undead",
        profiles = { DEFAULT = 0.0 }
    },
    [12846] = {
        name = "Argent Dawn Commission",
        version = "0.9.0",
        reason = "Equip: Allows collecting Scourgestones from Undead",
        situational = true,
        context = "Undead",
        profiles = { DEFAULT = 0.0 }
    },
    [18205] = {
        name = "Dragon's Blood Necklace",
        version = "0.9.0",
        reason = "Equip: Increases defense and attack power against Dragonkin",
        situational = true,
        context = "Dragonkin",
        profiles = { DEFAULT = 0.0 }
    },
    [12590] = {
        name = "Felstriker",
        version = "1.4.0",
        meleeHitProc = true,
        reason = "Proc: ~3-4% chance on hit for 100% Crit & Dodge/Parry bypass on next 3 attacks",
        profiles = { ROGUE = 42.0, WARRIOR = 36.0, HUNTER = 24.0, DEFAULT = 32.0 }
    },
    [17076] = {
        name = "Bonereaver's Edge",
        version = "1.4.0",
        meleeHitProc = true,
        reason = "Proc: ~11.8% chance on hit for +100 Armor Penetration (stacks 3x, 10s)",
        profiles = { WARRIOR = 55.0, PALADIN = 42.0, SHAMAN = 38.0, DEFAULT = 40.0 }
    },
    [12798] = {
        name = "Annihilator",
        version = "1.4.0",
        meleeHitProc = true,
        reason = "Proc: ~1 PPM reduces target Armor by 200 (stacks 3x = -600 Armor raid debuff)",
        situational = true,
        context = "Raid",
        profiles = { WARRIOR = 36.0, PALADIN = 28.0, SHAMAN = 26.0, DEFAULT = 24.0 }
    },
    [19169] = {
        name = "Nightfall",
        version = "1.4.0",
        meleeHitProc = true,
        reason = "Proc: ~2 PPM Spell Vulnerability (+15% Spell Damage taken by boss for 5s)",
        situational = true,
        context = "Raid",
        profiles = { PALADIN = 35.0, SHAMAN = 38.0, WARRIOR = 32.0, HUNTER = 28.0, DEFAULT = 30.0 }
    },
    [17068] = {
        name = "Deathbringer",
        version = "1.4.0",
        meleeHitProc = true,
        reason = "Proc: ~1 PPM Shadow Bolt for 110-140 Shadow Damage",
        profiles = { WARRIOR = 24.0, ROGUE = 22.0, SHAMAN = 24.0, DEFAULT = 20.0 }
    },
    [17075] = {
        name = "Vis'kag the Bloodletter",
        version = "1.4.0",
        meleeHitProc = true,
        reason = "Proc: ~1 PPM Fatal Wound for 240 Physical Damage",
        profiles = { WARRIOR = 28.0, ROGUE = 28.0, PALADIN = 22.0, DEFAULT = 24.0 }
    },
    [18816] = {
        name = "Perdition's Blade",
        version = "1.4.0",
        meleeHitProc = true,
        reason = "Proc: ~1.5 PPM Firebolt for 40-56 Fire Damage",
        profiles = { ROGUE = 20.0, WARRIOR = 16.0, DEFAULT = 16.0 }
    },
    [871] = {
        name = "Flurry Axe",
        version = "1.4.0",
        meleeHitProc = true,
        reason = "Proc: ~4% chance on hit to gain 1 extra attack",
        profiles = { WARRIOR = 26.0, ROGUE = 24.0, PALADIN = 28.0, SHAMAN = 24.0, DEFAULT = 22.0 }
    },
    [17705] = {
        name = "Thrash Blade",
        version = "1.4.0",
        meleeHitProc = true,
        reason = "Proc: ~2% chance on hit to gain 1 extra attack",
        profiles = { WARRIOR = 18.0, ROGUE = 18.0, PALADIN = 16.0, DEFAULT = 15.0 }
    },
    [13505] = {
        name = "Runeblade of Baron Rivendare",
        version = "1.4.0",
        reason = "Aura: Increases movement speed (+8%) and health regeneration",
        profiles = { WARRIOR = 18.0, PALADIN = 18.0, HUNTER = 12.0, DEFAULT = 15.0 }
    },
    [9449] = {
        name = "Manual Crowd Pummeler",
        version = "1.4.0",
        meleeHitProc = true,
        reason = "On-Use: +50% Attack Speed for 30s (3 charges; peak Feral Bear/Cat burst)",
        profiles = { DRUID = 65.0, WARRIOR = 35.0, PALADIN = 35.0, SHAMAN = 35.0, DEFAULT = 30.0 }
    },
    [12632] = {
        name = "Storm Gauntlets",
        version = "1.4.0",
        meleeHitProc = true,
        reason = "Proc: Adds 3 Lightning damage to melee attacks (scales with Nature SP & Crit)",
        profiles = { SHAMAN = 16.0, PALADIN = 18.0, HUNTER = 10.0, DEFAULT = 12.0 }
    },
    [14554] = {
        name = "Cloudkeeper Legplates",
        version = "1.4.0",
        physicalOnly = true,
        reason = "On-Use: +100 Attack Power for 30s (15m CD; boss burst value ~14 AP eq)",
        profiles = { WARRIOR = 14.0, PALADIN = 14.0, DEFAULT = 10.0 }
    }
}

-- Extracts itemID from either a number or an itemLink string
local function ExtractItemID(itemIdentifier)
    if not itemIdentifier then return nil end
    if type(itemIdentifier) == "number" then return itemIdentifier end
    if type(itemIdentifier) == "string" then
        local id = itemIdentifier:match("item:(%d+)") or itemIdentifier:match("^(%d+)$")
        return id and tonumber(id) or nil
    end
    return nil
end

-- Checks if a situational effect should be active in the current content mode
function GSI_Overrides:IsSituationalActive(context, currentMode)
    currentMode = currentMode or (GearSetImproverDB and GearSetImproverDB.contentMode) or "DUNGEON"
    local includeSituational = (GearSetImproverDB and GearSetImproverDB.includeSituational)

    -- If explicitly toggled off in settings
    if includeSituational == false then return false end
    -- If explicitly toggled on
    if includeSituational == true then return true end

    -- Mode logic: active in RAID or DUNGEON by default
    if currentMode == "RAID" or currentMode == "DUNGEON" then
        return true
    end
    return false
end

-- Retrieves the override score and metadata for an item.
-- Flat-stat overrides return 0 unless includeFlatStat == true so ItemScore
-- never double-counts stats already parsed directly from the item tooltip.
-- Returns: overrideScore, reason, version, isSituational, context, isFlatStat
function GSI_Overrides:GetOverride(itemIdentifier, classOrSpec, currentMode, includeFlatStat, specIndex)
    local itemID = ExtractItemID(itemIdentifier)
    if not itemID then return 0, nil, nil, false, nil, false end

    local entry = self.Database[itemID]
    if not entry then return 0, nil, nil, false, nil, false end

    local isSituational = entry.situational == true
    local isFlatStat = entry.flatStat == true
    local context = entry.context

    if isFlatStat and not includeFlatStat then
        return 0, entry.reason, entry.version, isSituational, context, true
    end

    local playerClass = classOrSpec or (GSI_ClassicData and GSI_ClassicData.GetPlayerClass and GSI_ClassicData:GetPlayerClass()) or select(2, UnitClass("player")) or "WARRIOR"
    local activeSpec = specIndex or (GSI_StatWeights and GSI_StatWeights.GetActiveSpecIndex and GSI_StatWeights:GetActiveSpecIndex()) or 1

    local isCasterOrHealer = (playerClass == "MAGE" or playerClass == "WARLOCK" or playerClass == "PRIEST")
        or (playerClass == "PALADIN" and activeSpec == 1)
        or (playerClass == "SHAMAN" and (activeSpec == 1 or activeSpec == 3))
        or (playerClass == "DRUID" and (activeSpec == 1 or activeSpec == 4))
    local isRangedHunter = (playerClass == "HUNTER" and (activeSpec == 1 or activeSpec == 2))
    local isPurePhysical = (playerClass == "WARRIOR" or playerClass == "ROGUE" or playerClass == "HUNTER"
        or (playerClass == "DRUID" and (activeSpec == 2 or activeSpec == 3)))

    if entry.meleeHitProc and (isCasterOrHealer or isRangedHunter) then
        return 0, entry.reason, entry.version, isSituational, context, isFlatStat
    end
    if entry.physicalOnly and isCasterOrHealer then
        return 0, entry.reason, entry.version, isSituational, context, isFlatStat
    end
    if entry.casterOnly and isPurePhysical then
        return 0, entry.reason, entry.version, isSituational, context, isFlatStat
    end
    if entry.damageOnly or entry.healerOnly then
        local classData = GSI_ClassicData and GSI_ClassicData.Classes and GSI_ClassicData.Classes[playerClass]
        local spec = classData and classData.specs and classData.specs[activeSpec]
        local isHealer = spec and spec.role == "healer"
        if (entry.damageOnly and isHealer) or (entry.healerOnly and not isHealer) then
            return 0, entry.reason, entry.version, isSituational, context, isFlatStat
        end
    end

    local isShieldTank = (playerClass == "WARRIOR" and activeSpec == 3) or (playerClass == "PALADIN" and activeSpec == 2)
    if isShieldTank and GetItemInfoInstantFn then
        local _, _, _, instEquipLoc = GetItemInfoInstantFn(itemID)
        if instEquipLoc == "INVTYPE_2HWEAPON" or instEquipLoc == "INVTYPE_WEAPONOFFHAND" or instEquipLoc == "INVTYPE_HOLDABLE" then
            return 0, entry.reason, entry.version, isSituational, context, isFlatStat
        end
    end

    local score = 0

    if entry.profiles then
        score = entry.profiles[playerClass] or entry.profiles.DEFAULT or 0
    end

    -- If it's a situational effect, check whether the current content mode includes it
    if isSituational then
        local active = self:IsSituationalActive(context, currentMode)
        if not active then
            -- Situational item displays badge only; numerical bonus is not counted
            return 0, entry.reason, entry.version, true, context, isFlatStat
        end
    end

    return score, entry.reason, entry.version, isSituational, context, isFlatStat
end

-- Fast query if an item has a situational tag
function GSI_Overrides:IsSituational(itemIdentifier)
    local itemID = ExtractItemID(itemIdentifier)
    if not itemID then return false, nil end
    local entry = self.Database[itemID]
    if entry and entry.situational then
        return true, entry.context
    end
    return false, nil
end

-- Fast query if an item's override consists solely of flat tooltip stats
function GSI_Overrides:IsFlatStat(itemIdentifier)
    local itemID = ExtractItemID(itemIdentifier)
    if not itemID then return false end
    local entry = self.Database[itemID]
    return (entry and entry.flatStat == true) or false
end

-- ============================================================
-- SET BONUSES THAT CHANGE A CLASS ABILITY
-- GSI_Overrides.Sets[setID] = { name, class, [pieces] = { why, specs =
-- { [specIndex] = value } } }: what a bonus the item set data cannot read
-- (LibForeverItemData reads stats and procs) is worth to each spec it helps.
-- A spec a bonus lists no value for gets 0 from it, as does every bonus not
-- here: utility and PvP cooldowns (Intimidating Shout, Blink, Hammer of
-- Justice ...), range, radius and movement, threat, buffs on other players,
-- AoE-only spells, and effects against one kind of foe (as for items above).
-- Read by GSI_SetBonus, scored by GSI_ItemScore:GetHandMadeValueScore:
--   damagePct   % more damage (threat for a tank); not for a healer
--   healingPct  % more healing; a healer's only
--               (both worth GSI_ItemScore.HAND_MADE_VALUE.critPerPercent
--               times that many % crit)
--   mana, rage, energy, heal
--               per second gained or saved, worth what a proc's are
--               (GSI_ItemScore.TRINKET_VALUE)
--   stats       stat equivalents
-- Cooldowns, durations and costs are wowsims/forever's spell data; the share
-- of damage or healing an ability has is an estimate from the rotations
-- wowsims sims. Each why says where its number comes from.
-- ============================================================
local PVP_IMMOLATE = {
    why = "Immolate 0.2 sec faster, cast about every 15 sec: 1.3% more time for Shadow Bolt; Immolate counts most for Destruction",
    specs = { [1] = { damagePct = 0.2 }, [2] = { damagePct = 0.3 }, [3] = { damagePct = 0.5 } },
}

GSI_Overrides.Sets = {
    -- ---------------------------------------------------- Warrior (1 Arms, 2 Fury, 3 Protection)
    [2102] = { name = "Battlegear of Glory", class = "WARRIOR",
        [5] = { why = "Bloodrage (20 rage, 60 sec cooldown) every 30 sec: 20 more rage a minute",
            specs = { [1] = { rage = 0.33 }, [2] = { rage = 0.33 }, [3] = { rage = 0.33 } } },
    },
    [2103] = { name = "Battleplate of Glory", class = "WARRIOR",
        [5] = { why = "Last Stand (+30% health for 20 sec, 3 min cooldown) every 2 min: up 6% more of the time, about 100 health on average (10 Stamina); kept for emergencies, so 8",
            specs = { [3] = { stats = { Stamina = 8 } } } },
    },
    [474] = { name = "Vindicator's Battlegear", class = "WARRIOR",
        [5] = { why = "Whirlwind (10 sec cooldown) on cooldown, 3 rage less: 18 rage a minute saved",
            specs = { [1] = { rage = 0.3 }, [2] = { rage = 0.3 } } },
    },
    [496] = { name = "Conqueror's Battlegear", class = "WARRIOR",
        [3] = { why = "Battle Shout (10 rage) every 2 min, 35% cheaper: 3.5 rage per 2 min",
            specs = { [1] = { rage = 0.03 }, [2] = { rage = 0.03 }, [3] = { rage = 0.03 } } },
    },
    [523] = { name = "Dreadnaught's Battlegear", class = "WARRIOR",
        [2] = { why = "Revenge (5 sec cooldown, after a dodge, parry or block) about 8 times a minute, 75 damage more: 600 a minute, about 2% of a Protection warrior's damage and threat",
            specs = { [3] = { damagePct = 2 } } },
        [6] = { why = "Sunder Armor, Heroic Strike, Revenge and Shield Slam are most of a Protection warrior's threat; a tank below the hit cap lands about 3% more of it",
            specs = { [3] = { damagePct = 3 } } },
    },

    -- ---------------------------------------------------- Paladin (1 Holy, 2 Protection, 3 Retribution)
    [2106] = { name = "Justice Battlegear", class = "PALADIN",
        [5] = { why = "Judgement (10 sec cooldown, 8 with Improved Judgement) about 6% more often; the judged seal is about 12% of a Retribution paladin's damage, less of a Protection paladin's threat",
            specs = { [2] = { damagePct = 0.5 }, [3] = { damagePct = 0.8 } } },
    },
    [2107] = { name = "Justice Armor", class = "PALADIN",
        [5] = { why = "Holy Shock (10 sec cooldown) 11% more often; about 12% of a Holy paladin's healing",
            specs = { [1] = { healingPct = 1.3 } } },
    },
    [475] = { name = "Freethinker's Armor", class = "PALADIN",
        [3] = { why = "Holy Light 0.1 sec faster (2.5 sec cast): 4% more casts while casting it, about half a Holy paladin's time, mana permitting",
            specs = { [1] = { healingPct = 1 } } },
    },
    [528] = { name = "Redemption Armor", class = "PALADIN",
        [8] = { why = "Cleanse also heals for 200; about once a minute in a raid",
            specs = { [1] = { heal = 3 } } },
    },

    -- ---------------------------------------------------- Hunter (1 Beast Mastery, 2 Marksmanship, 3 Survival)
    [2101] = { name = "Wildstalker Armor", class = "HUNTER",
        [5] = { why = "Aimed Shot and Multi-Shot (6 sec cooldowns) 20% more often, Strider Kick (8 sec) 14%: about 30% of a hunter's damage, half the extra casts lost to Auto Shot timing and the shots they replace",
            specs = { [1] = { damagePct = 3 }, [2] = { damagePct = 3 }, [3] = { damagePct = 2.5 } } },
    },
    [509] = { name = "Striker's Garb", class = "HUNTER",
        [3] = { why = "Arcane Shot (6 sec cooldown, about 175 mana) 10 times a minute, 10% cheaper: 175 mana a minute",
            specs = { [1] = { mana = 3 }, [2] = { mana = 3 }, [3] = { mana = 3 } } },
        [5] = { why = "Rapid Fire (+40% ranged attack speed for 15 sec, 5 min cooldown) every 3 min: up 3.3% more of the time, 1.3% ranged haste on average",
            specs = { [1] = { stats = { Haste = 1.3 } }, [2] = { stats = { Haste = 1.3 } } } },
    },
    [510] = { name = "Trappings of the Unseen Path", class = "HUNTER",
        [3] = { why = "The pet's damage +3%: about a third of a Beast Mastery hunter's damage, a fifth of the others'",
            specs = { [1] = { damagePct = 1 }, [2] = { damagePct = 0.6 }, [3] = { damagePct = 0.6 } } },
    },
    [530] = { name = "Cryptstalker Armor", class = "HUNTER",
        [2] = { why = "Rapid Fire 4 sec longer (15 sec, 5 min cooldown): 1.3% more of the time at +40% ranged attack speed",
            specs = { [1] = { stats = { Haste = 0.5 } }, [2] = { stats = { Haste = 0.5 } } } },
        [6] = { why = "About 10 ranged crits a minute (Auto Shot and shots at 25% crit), 50 mana each; fewer for a Survival hunter in melee",
            specs = { [1] = { mana = 8 }, [2] = { mana = 8 }, [3] = { mana = 3 } } },
        [8] = { why = "Multi-Shot and Aimed Shot (6 sec cooldowns) about 15 times a minute, 20 mana less each",
            specs = { [1] = { mana = 5 }, [2] = { mana = 5 }, [3] = { mana = 2 } } },
    },

    -- ---------------------------------------------------- Rogue (1 Assassination, 2 Combat, 3 Subtlety)
    [2099] = { name = "Grimstitch Armor", class = "ROGUE",
        [5] = { why = "Eviscerate about 4 times and Death Mark (10 sec cooldown) about 5 times a minute, 5 energy less each: 45 energy a minute",
            specs = { [1] = { energy = 0.75 }, [2] = { energy = 0.75 }, [3] = { energy = 0.75 } } },
    },
    [478] = { name = "Madcap's Outfit", class = "ROGUE",
        [5] = { why = "Eviscerate about 4 and Rupture about 2 times a minute, 5 energy less each: 30 energy a minute",
            specs = { [1] = { energy = 0.5 }, [2] = { energy = 0.5 }, [3] = { energy = 0.5 } } },
    },
    [498] = { name = "Emblems of Veiled Shadows", class = "ROGUE",
        [3] = { why = "Slice and Dice refreshed about every 25 sec, 10 energy less: 24 energy a minute",
            specs = { [1] = { energy = 0.4 }, [2] = { energy = 0.4 }, [3] = { energy = 0.4 } } },
    },
    [497] = { name = "Deathdealer's Embrace", class = "ROGUE",
        [5] = { why = "Eviscerate +15%: Eviscerate is about 15% of a rogue's damage",
            specs = { [1] = { damagePct = 2.2 }, [2] = { damagePct = 2.2 }, [3] = { damagePct = 2.2 } } },
    },
    [524] = { name = "Bonescythe Armor", class = "ROGUE",
        [4] = { why = "Sinister Strike, Backstab or Hemorrhage about 20 times a minute at 30% crit: 6 crits, 30 energy a minute (Assassination's strikes are others)",
            specs = { [2] = { energy = 0.5 }, [3] = { energy = 0.5 } } },
        [8] = { why = "Eviscerate about 4 times a minute makes the next Sinister Strike, Backstab or Hemorrhage a sure crit: about 14% more crit on strikes that are about 40% of the damage",
            specs = { [2] = { damagePct = 2.5 }, [3] = { damagePct = 2.5 } } },
    },

    -- ---------------------------------------------------- Priest (1 Discipline, 2 Holy, 3 Shadow)
    [2104] = { name = "Vestments of Conviction", class = "PRIEST",
        [5] = { why = "Penance (12 sec cooldown) 9% and Prayer of Mending (10 sec) 11% more often: together about a quarter of a Discipline priest's healing, less of a Holy priest's",
            specs = { [1] = { healingPct = 2.5 }, [2] = { healingPct = 2 } } },
    },
    [2105] = { name = "Raiments of Conviction", class = "PRIEST",
        [5] = { why = "Shadow Word: Death (12 sec cooldown) every 9 sec: a third more casts of a spell that is about 10% of a Shadow priest's damage, each in place of a weaker Mind Flay",
            specs = { [3] = { damagePct = 1.5 } } },
    },
    [508] = { name = "Finery of Infinite Wisdom", class = "PRIEST",
        [3] = { why = "Shadow Word: Pain +5%: about 18% of a Shadow priest's damage",
            specs = { [3] = { damagePct = 0.9 } } },
    },
    [507] = { name = "Garments of the Oracle", class = "PRIEST",
        [5] = { why = "Renew 3 sec longer (15 sec): one more tick, 20% more healing a cast for the same mana; Renew is about 15% of a priest's healing, some of it overhealing",
            specs = { [1] = { healingPct = 2 }, [2] = { healingPct = 2 } } },
    },
    [525] = { name = "Vestments of Faith", class = "PRIEST",
        [2] = { why = "Renew (about 400 mana) 4 times a minute, 12% cheaper: 190 mana a minute",
            specs = { [1] = { mana = 3 }, [2] = { mana = 3 } } },
        [4] = { why = "Greater Heal about 8 times a minute at 15% crit: 1.2 Armor of Faith shields of up to 500 a minute, about half of it absorbed",
            specs = { [1] = { heal = 5 }, [2] = { heal = 5 } } },
    },

    -- ---------------------------------------------------- Shaman (1 Elemental, 2 Enhancement, 3 Restoration)
    [2109] = { name = "The Spiritcaller", class = "SHAMAN",
        [5] = { why = "Riptide (12 sec cooldown) 9% more often; about 15% of a Restoration shaman's healing",
            specs = { [3] = { healingPct = 1.3 } } },
    },
    [2110] = { name = "The Spiritcaller's Rage", class = "SHAMAN",
        [5] = { why = "Stormstrike (8 sec cooldown) 7% more often; about 20% of an Enhancement shaman's damage",
            specs = { [2] = { damagePct = 1.3 } } },
    },
    [2111] = { name = "The Spiritcaller's Storm", class = "SHAMAN",
        [5] = { why = "Lightning Mastery (15 sec, 2 min cooldown) every 90 sec: up 4% more of the time",
            specs = { [1] = { damagePct = 0.8 } } },
    },
    [501] = { name = "Stormcaller's Garb", class = "SHAMAN",
        [5] = { why = "Chain Heal 0.4 sec faster (2.5 sec cast, spell 26122): 19% more Chain Heals in the same time; Chain Heal is most of a Restoration shaman's healing, and mana caps how many more there are",
            specs = { [3] = { healingPct = 3 } } },
    },
    [527] = { name = "The Earthshatterer", class = "SHAMAN",
        [2] = { why = "Four totems of about 300 mana every 2 min, 12% cheaper: 144 mana per 2 min",
            specs = { [1] = { mana = 1.2 }, [2] = { mana = 1.2 }, [3] = { mana = 1.2 } } },
        [4] = { why = "Mana Spring Totem gives 25 mana per 5 sec; 25% more is 6 for the shaman (and as much for the party)",
            specs = { [1] = { stats = { MP5 = 6 } }, [2] = { stats = { MP5 = 6 } }, [3] = { stats = { MP5 = 6 } } } },
        [8] = { why = "15 mana per 5 sec while Lightning Shield is up: most of the time for Elemental and Restoration, about half for Enhancement, whose shield is struck away",
            specs = { [1] = { stats = { MP5 = 12 } }, [2] = { stats = { MP5 = 7 } }, [3] = { stats = { MP5 = 12 } } } },
    },

    -- ---------------------------------------------------- Mage (1 Arcane, 2 Fire, 3 Frost)
    [2098] = { name = "Manaflare Regalia", class = "MAGE",
        [5] = { why = "Arcane Power (+30% damage for 15 sec, 3 min cooldown) every 2 min: 1.25% more damage on average; Combustion lasts one crit longer (4, not 3): about 0.4% for Fire; Fingers of Frost 5% more often: about 1.5% for Frost",
            specs = { [1] = { damagePct = 1.25 }, [2] = { damagePct = 0.4 }, [3] = { damagePct = 1.5 } } },
    },
    [526] = { name = "Frostfire Regalia", class = "MAGE",
        [2] = { why = "Evocation (about 60% of the mana, 8 min cooldown) every 7 min: about 1.4 mana a second",
            specs = { [1] = { mana = 1.4 }, [2] = { mana = 1.4 }, [3] = { mana = 1.4 } } },
    },
    [503] = { name = "Enigma Vestments", class = "MAGE",
        [5] = { why = "A resisted spell gives +5% spell hit for 20 sec: below the hit cap a resist comes about every minute, so about 1.5% hit on average",
            specs = { [1] = { damagePct = 1 }, [2] = { damagePct = 1 }, [3] = { damagePct = 1 } } },
    },

    -- ---------------------------------------------------- Warlock (1 Affliction, 2 Demonology, 3 Destruction)
    [2100] = { name = "Demonheart Raiment", class = "WARLOCK",
        [5] = { why = "Life Tap pays for about 60% of a warlock's 100 mana a second; 20% more mana from it is 12 a second",
            specs = { [1] = { mana = 12 }, [2] = { mana = 12 }, [3] = { mana = 12 } } },
    },
    [529] = { name = "Plagueheart Raiment", class = "WARLOCK",
        [4] = { why = "Corruption +12%: about 15% of an Affliction warlock's damage, 10% of Demonology's, 5% of Destruction's",
            specs = { [1] = { damagePct = 1.8 }, [2] = { damagePct = 1.2 }, [3] = { damagePct = 0.6 } } },
    },
    [499] = { name = "Doomcaller's Attire", class = "WARLOCK",
        [3] = { why = "Immolate +5%: about 12% of a Destruction warlock's damage, 6% of the others'",
            specs = { [1] = { damagePct = 0.3 }, [2] = { damagePct = 0.3 }, [3] = { damagePct = 0.6 } } },
        [5] = { why = "Shadow Bolt (380 mana) 15% cheaper, 57 mana a cast: about 19 casts a minute for Destruction, fewer for the others",
            specs = { [1] = { mana = 11 }, [2] = { mana = 14 }, [3] = { mana = 18 } } },
    },
    [481] = { name = "Demoniac's Threads", class = "WARLOCK",
        [3] = { why = "Corruption +2%: Plagueheart's 4 pieces at a sixth",
            specs = { [1] = { damagePct = 0.3 }, [2] = { damagePct = 0.2 }, [3] = { damagePct = 0.1 } } },
    },
    [500] = { name = "Implements of Unspoken Names", class = "WARLOCK",
        [3] = { why = "The demon's damage +5%: about 30% of a Demonology warlock's damage, 10% of Affliction's, 5% of Destruction's",
            specs = { [1] = { damagePct = 0.5 }, [2] = { damagePct = 1.5 }, [3] = { damagePct = 0.25 } } },
    },
    [345] = { name = "Champion's Threads", class = "WARLOCK", [4] = PVP_IMMOLATE },
    [346] = { name = "Lieutenant Commander's Threads", class = "WARLOCK", [4] = PVP_IMMOLATE },
    [391] = { name = "Warlord's Threads", class = "WARLOCK", [3] = PVP_IMMOLATE },
    [392] = { name = "Field Marshal's Threads", class = "WARLOCK", [3] = PVP_IMMOLATE },
    [541] = { name = "Champion's Dreadgear", class = "WARLOCK", [4] = PVP_IMMOLATE },
    [547] = { name = "Lieutenant Commander's Dreadgear", class = "WARLOCK", [4] = PVP_IMMOLATE },

    -- ---------------------------------------------------- Druid (1 Balance, 2 Feral bear, 3 Feral cat, 4 Restoration)
    [2112] = { name = "Grovekeeper Raiment", class = "DRUID",
        [5] = { why = "Swiftmend (15 sec cooldown) every 12 sec: a quarter more casts of a spell that is about 8% of a Restoration druid's healing",
            specs = { [4] = { healingPct = 2 } } },
    },
    [2113] = { name = "Grovekeeper Rage", class = "DRUID",
        [5] = { why = "Barkskin (20% less damage for 15 sec, 1 min cooldown) every 40 sec: up 12.5% more of the time, 2.5% less damage taken, as much as 2.5% more health (20 Stamina); not always pressed on cooldown, so 15",
            specs = { [2] = { stats = { Stamina = 15 } } } },
    },
    [2114] = { name = "Grovekeeper Eclipse", class = "DRUID",
        [5] = { why = "Insect Swarm 16 sec instead of 12: a quarter fewer casts to keep it up, about 3% of the time freed for Wrath and Starfire",
            specs = { [1] = { damagePct = 1.5 } } },
    },
    [2115] = { name = "Grovekeeper Ferocity", class = "DRUID",
        [5] = { why = "Shifting Power (8 sec cooldown) every 7 sec: 14% more casts of an ability that is about 15% of a Feral cat's damage",
            specs = { [3] = { damagePct = 2 } } },
    },
    [479] = { name = "Haruspex's Garb", class = "DRUID",
        [5] = { why = "Starfire +3% crit: Starfire is about half a Balance druid's damage, and its crits add about 80%",
            specs = { [1] = { damagePct = 1.2 } } },
    },
    [494] = { name = "Symbols of Unending Life", class = "DRUID",
        [3] = { why = "About 6 finishing moves a minute, 8% of them missed, dodged or parried: 30 energy back each, 14 energy a minute",
            specs = { [3] = { energy = 0.25 } } },
    },
    [521] = { name = "Dreamwalker Raiment", class = "DRUID",
        [4] = { why = "A Restoration druid spends about 25 mana a second on Healing Touch, Regrowth, Rejuvenation and Tranquility; 3% of it saved",
            specs = { [4] = { mana = 0.75 } } },
        [8] = { why = "Healing Touch (about 800 mana) 3 times a minute at 15% crit: 30% of its cost back, about 110 mana a minute",
            specs = { [4] = { mana = 1.8 } } },
    },
}

-- The hand-made value of a set bonus (GSI_Overrides.Sets) for a class and
-- spec: the value table; false when the bonus is listed but worth nothing to
-- that spec; nil when it is not listed
function GSI_Overrides:GetSetValue(setID, pieces, class, specIndex)
    local set = self.Sets[setID]
    local bonus = set and set[pieces]
    if not bonus then return nil end
    if class and set.class and set.class ~= class then return false end
    return (bonus.specs and bonus.specs[specIndex]) or false
end
