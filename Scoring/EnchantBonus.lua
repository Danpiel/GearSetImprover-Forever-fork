-- ============================================================
-- GearSetImprover - EnchantBonus.lua (WoW Forever)
-- Evaluates permanent enchantments by SpellItemEnchantment ID (ItemLink
-- enchantID field): by the stats LibForeverItemData's Data/Enchants.lua has
-- for them (wowsims/forever, checked against the game's tables), procs, a
-- temporary enchantment wowsims has as effect code and the enchantments of
-- raids WoW Forever has not opened by hand (KnownEnchants),
-- procs whose worth depends on the class and talent tree by spec
-- (SpecEnchants). Each stat counts for the spec scored: healing power only for
-- healers where spell damage comes with it, an attack speed or crit of some
-- attacks only for the specs whose attacks they are.
-- ============================================================

GSI_EnchantBonus = {}

local GetItemInfoInstant = (C_Item and C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant or function() return nil end

-- Known SpellItemEnchantment IDs -> stat contributions, hand-made: they win over the generated stats. Only what the
-- generated stats cannot say: procs as stats, what wowsims gives as effect code (the Elemental Sharpening Stone's crit),
-- and the enchantments of raids WoW Forever has not opened (Zul'Gurub,
-- Naxxramas, Ahn'Qiraj, Molten Core), which the generated data leaves out. An enchantment of stats alone that can be
-- had takes its generated stats (wowsims/forever, checked against the game's tables): a hand-made copy of them only
-- gets out of date.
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
    [2523] = { Hit = 3 },                          -- Biznicks 247x128 Accurascope (+3% Hit)
    [2503] = { Defense = 3 },                      -- Core Armor Kit (+3 Defense)
    [2617] = { HealingPower = 35 },                -- Gloves - Healing Power (+35 Healing, +12 Spell Damage)
    [2614] = { ShadowSpellPower = 20 },            -- Gloves - Shadow Power (+20 Shadow Spell Damage)
    [2615] = { FrostSpellPower = 20 },             -- Gloves - Frost Power (+20 Frost Spell Damage)
    [2616] = { FireSpellPower = 20 },              -- Gloves - Fire Power (+20 Fire Spell Damage)
    [2613] = { Threat = 2 },                       -- Gloves - Threat (+2% Threat)
    [2622] = { Dodge = 1 },                        -- Cloak - Dodge (+1% Dodge)
    [2621] = { Threat = -2 },                      -- Cloak - Subtlety (-2% Threat)
    [2583] = { Stamina = 10, Defense = 7, BlockValue = 15 },               -- Presence of Might (Warrior)
    [2584] = { Stamina = 10, Defense = 7, HealingPower = 24 },             -- Syncretist's Sigil (Paladin)
    [2585] = { AttackPower = 28, Dodge = 1 },                              -- Death's Embrace (Rogue)
    [2586] = { RangedAttackPower = 24, Stamina = 10, Hit = 1 },            -- Falcon's Call (Hunter)
    [2587] = { Intellect = 15, SpellPower = 13 },                          -- Vodouisant's Vigilant Embrace (Shaman)
    [2588] = { SpellPower = 18, Hit = 1 },                                 -- Presence of Sight (Mage)
    [2589] = { SpellPower = 18, Stamina = 10 },                            -- Hoodoo Hex (Warlock)
    [2590] = { Stamina = 10, MP5 = 4, HealingPower = 24 },                 -- Prophetic Aura (Priest)
    [2591] = { Stamina = 10, Intellect = 10, HealingPower = 24 },          -- Animist's Caress (Druid)
    [2604] = { HealingPower = 33 },                -- Zandalar Signet of Serenity (+33 Healing)
    [2605] = { SpellPower = 18 },                  -- Zandalar Signet of Mojo (+18 Spell Power)
    [2606] = { AttackPower = 30 },                 -- Zandalar Signet of Might (+30 Attack Power)
    [2715] = { HealingPower = 31, MP5 = 5 },       -- Resilience of the Scourge (+31 Healing, +5 MP5)
    [2716] = { Stamina = 16, Armor = 100 },        -- Fortitude of the Scourge (+16 Stamina, +100 Armor)
    [2717] = { AttackPower = 26, Crit = 1 },       -- Might of the Scourge (+26 Attack Power, +1% Crit)
    [2721] = { SpellPower = 15, Crit = 1 },        -- Power of the Scourge (+15 Spell Power, +1% Spell Crit)
}

-- Universal "+Spell Power" enchants that grant both Spell Damage & Healing and route to HealingPower for healers
GSI_EnchantBonus.UniversalSPEnchants = {
    [2587] = true, -- Vodouisant's Vigilant Embrace (+13 Spell Damage & Healing)
    [2588] = true, -- Presence of Sight (+18 Spell Damage & Healing)
    [2589] = true, -- Hoodoo Hex (+18 Spell Damage & Healing)
    [2605] = true, -- Zandalar Signet of Mojo (+18 Spell Damage & Healing)
    [2721] = true, -- Power of the Scourge (+15 Spell Damage & Healing)
}

-- Enchantments whose worth no one set of stats can say, because it depends on the class and talent tree: what each
-- is worth to the specs it helps, in points of their stats (hand-made, with the why). [enchantID] = { name, why,
-- role, [CLASS] = { [specIndex] = stats } }, the spec index as GSI_ClassicData.Classes numbers the trees. The value
-- counts only while the spec is scored in that role (a Discipline priest played for damage gets nothing from a
-- healer's value); a spec not listed gets nothing. They win over KnownEnchants and the generated stats.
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

-- What an enchantment gives: the hand-made values above where there are some (procs as stats, health as stamina),
-- else the generated ones; and whether they are hand-made. A flat damage bonus on a weapon's hits counts as weapon
-- DPS by the speed of the weapon it is on (itemLink; a usual speed where that is not known).
function GSI_EnchantBonus:GetEnchantStats(enchantID, itemLink)
    if not enchantID or enchantID == 0 then return nil end
    local known = self.KnownEnchants[enchantID]
    if known then return known, true end
    local stats = GeneratedStats()
    local s = stats and stats[enchantID]
    if not s or not s.wd then return s, false end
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
    return out, false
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

-- An enchantment's score for the spec and mode (the item it is on: itemLink, for a weapon's speed)
function GSI_EnchantBonus:ScoreEnchant(enchantID, itemLink, overrideSpecIndex, overrideMode)
    local enchantStats, handMade
    local specEntry = enchantID and self.SpecEnchants[enchantID]
    if specEntry then
        enchantStats, handMade = SpecStats(specEntry, overrideSpecIndex, overrideMode), true
    else
        enchantStats, handMade = self:GetEnchantStats(enchantID, itemLink)
    end
    if not enchantStats then return 0 end

    local weights = GSI_StatWeights and GSI_StatWeights:GetWeights(overrideSpecIndex, overrideMode) or {}
    local healer = GSI_StatWeights and GSI_StatWeights.GetRole
        and GSI_StatWeights:GetRole(overrideSpecIndex, overrideMode) == "healer"
    local side
    local score = 0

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
            if handMade then
                -- hand-made "+Spell Power" enchantments of damage and healing alike (UniversalSPEnchants) heal
                if self.UniversalSPEnchants[enchantID] then w = weights.HealingPower or 1.0 end
            elseif enchantStats.HealingPower then
                -- a generated healing enchantment carries its healing apart: its smaller spell damage does not heal
                skip = true
            else
                -- spell damage and healing alike, generated: healing for a healer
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

-- Calculates the score contribution of the item's enchant for the given spec and mode
function GSI_EnchantBonus:GetEnchantScore(itemLink, overrideSpecIndex, overrideMode)
    return self:ScoreEnchant(self:GetEnchantIDFromLink(itemLink), itemLink, overrideSpecIndex, overrideMode)
end
