// Hand-set values for trinket and gear effects the text does not give in
// numbers: percent and class effects, procs whose amount is only in the
// spell, pets. Keyed by item ID, so they hold for every client language. Each
// entry matches one Use/proc effect by its English text or wowsims spell name
// and sets fields on it (amounts per firing, as parse.js Values):
//   damage, heal, absorb, mana, rage, energy, extraAttacks, stats = {...},
//   chance (%), ppm, icd, duration, cooldown
// Stats replace those of the same name the text or wowsims gave.
// Amounts are rough level 60 estimates; `why` says how they were reached.
'use strict';

module.exports = {
  // ---------------------------------------------------------- procs
  12805: [{ match: /Firebolt/, set: { damage: 60 },
    why: 'Firebolt (16982): 50 to 70 Fire damage, 1% chance on hit' }],
  19287: [{ match: /Heroism/, set: { heal: 198 },
    why: 'Heroism (23689): heals the bearer for 158 to 238, 2 per minute' }],
  11810: [{ match: /reduce all damage taken by 51/, set: { absorb: 255 },
    why: '51 less damage on each of about 5 hits taken in 10 sec' }],

  // ---------------------------------------------------------- pets and helpers
  7734: [{ match: /Blasts enemies/, set: { damage: 160 },
    why: 'random Fireball / Chain Lightning / polymorph, about 160 damage on average' }],
  16022: [{ match: /Arcanite Dragonling/, set: { damage: 3000 },
    why: 'dragonling fights 1 min at about 50 DPS' }],
  276744: [{ match: /Black Dragon Whelp/, set: { damage: 600 },
    why: 'whelp fights about 20 sec at about 30 DPS' }],
  21579: [{ match: /Vanquished Tentacle/, set: { damage: 1200 },
    why: 'tentacle casts Mind Flay for 30 sec, about 40 DPS' }],
  21326: [{ match: /Timbermaw Ancestor/, set: { damage: 300, heal: 800 },
    why: 'ancestor fights and heals you for 20 sec' }],
  268873: [{ match: /Barkskin Ancestor/, set: { damage: 300, heal: 800 },
    why: 'ancestor fights and heals you for 20 sec' }],

  // ---------------------------------------------------------- tank
  5079: [{ match: /time between target's attacks by 20%/, set: { absorb: 750 },
    why: 'target hits 17% less often for 15 sec: about 750 damage avoided' }],

  // ---------------------------------------------------------- class trinkets (ZG, BWL)
  19337: [{ match: /pet damage by 100%/, set: { damage: 2000 },
    why: 'warlock demon deals double damage for 30 sec (about 65 DPS more)' }],
  19340: [{ match: /shapeshifting forms by 100%/, set: { mana: 600 },
    why: 'free shapeshifts for 20 sec, about 2 shifts' }],
  19341: [{ match: /15% of your maximum health/, set: { heal: 750, stats: { Health: 750 } },
    why: '15% of about 5000 health healed and added for 20 sec' }],
  19342: [{ match: /Rogue poisons/, set: { damage: 400 },
    why: '30% more poison procs for 20 sec, about 3 more Instant Poisons' }],
  19344: [{ match: /Aligns the Shaman/, set: { stats: { SpellPower: 120 } },
    why: '+20% spell damage and healing for 20 sec, about 120 spell power, less the 20% mana cost' }],
  19953: [{ match: /clears the cooldowns of Aimed Shot/, set: { damage: 900 },
    why: 'one more Aimed Shot and Multi-Shot' }],
  19955: [{ match: /Healing Touch/, set: { heal: 1500 },
    why: 'Healing Touch 40% faster for 15 sec: about one more cast' }],
  19956: [{ match: /Lightning Shield/, set: { damage: 600 },
    why: 'Lightning Shield deals double for 20 sec, about 3 orbs' }],
  19958: [{ match: /Greater Heal/, set: { heal: 1500 },
    why: 'Greater Heal 40% faster for 15 sec: about one more cast' }],
  19959: [{ match: /Arcane spells by 5%/, set: { stats: { Crit: 10 } },
    why: '+5% Arcane crit chance and +50% Arcane crit damage, together about 10% crit' }],
  20036: [{ match: /Fire Ward/, set: { damage: 300 },
    why: 'Fire Ward again and a stronger Fire Blast' }],
  21625: [{ match: /absorbs damage equal to 15%/, set: { heal: 1800 },
    why: 'shields 15% of about 400 healing per second for 30 sec' }],

  // ---------------------------------------------------------- other gear (Data/Gear.lua)
  12590: [{ match: /critical strikes for the next 3 sec/, set: { stats: { Crit: 70, Hit: 8 } },
    why: 'Felstriker: every attack lands and crits for 3 sec, from about 30% crit and 8% misses' }],
  18348: [{ match: /Grants the wielder 13 Defense/, set: { stats: { Defense: 13, Armor: 300, AttackPower: 30 } },
    why: "Quel'Serrar: the text's stats; wowsims has the armor and attack power, not the defense" }],
  278216: [{ match: /whenever you block/, set: { chance: 30 },
    why: 'Bulwark of Lost Seasons: a shield tank blocks about 30% of the melee hits taken' }],
  278218: [{ match: /chance to strike again/, set: { chance: 4 },
    why: 'Rumination: 50% of the misses, about 8% of the swings of a two-hander at a raid boss' }],
};

// Set bonuses that are procs (Data/Sets.lua, lib.Sets[setID].bonuses[].effects), keyed by set ID:
// each entry matches the bonus of `pieces` pieces by its English text and either sets fields on
// the one effect parse.js reads from it (`set`, as above) or replaces what the text gives with its
// own effects (`effects`: one text that is several procs). A proc rate wowsims knows
// (wowsims-sets.json) fills in a lone proc without one; the rates below come from wowsims's
// spell data where it has none there.
const WILDHEART_ENERGIZE = [
  { kind: 'proc', trigger: 'cast', ppm: 1, mana: 200 },
  { kind: 'proc', trigger: 'hit', ppm: 1, energy: 20 },
  { kind: 'proc', trigger: 'struck', ppm: 1, rage: 10 },
];
const WILDHEART_WHY = 'wowsims 450608: 1 proc a minute on casts that cost mana (200 mana, 27782), on landed white ' +
  'swings (20 energy over 5 sec, 27784) and on melee swings taken (10 rage, 27783)';
// "Chance on melee autoattack and spellcast": a melee spec fires it with swings, a caster with spells
const SPELL_POWER_65 = [
  { kind: 'proc', trigger: 'hit', ppm: 1, duration: 10, stats: { SpellPower: 65 } },
  { kind: 'proc', trigger: 'cast', ppm: 1, duration: 10, stats: { SpellPower: 65 } },
];
const SPELL_POWER_65_WHY = 'wowsims 450625 / 450626 (Crusader\'s Wrath, The Furious Storm): 1 proc a minute on ' +
  'landed white swings and on casts that cost mana; +65 spell damage and healing for 10 sec';

module.exports.sets = {
  // ---------------------------------------------------------- dungeon sets 1 and their Forever reissues
  185: [{ pieces: 5, match: /Chance on spellcast to restore/, effects: WILDHEART_ENERGIZE, why: WILDHEART_WHY }],
  1667: [{ pieces: 4, match: /Chance on spellcast to restore/, effects: WILDHEART_ENERGIZE, why: WILDHEART_WHY }],
  1666: [{ pieces: 6, match: /Chance on spellcast to restore/, effects: WILDHEART_ENERGIZE, why: WILDHEART_WHY }],
  187: [{ pieces: 5, match: /Chance on melee autoattack and spellcast/, effects: SPELL_POWER_65, why: SPELL_POWER_65_WHY }],
  188: [{ pieces: 5, match: /Chance on melee autoattack and spellcast/, effects: SPELL_POWER_65, why: SPELL_POWER_65_WHY }],
  1673: [{ pieces: 4, match: /Chance on melee autoattack and spellcast/, effects: SPELL_POWER_65, why: SPELL_POWER_65_WHY }],
  1679: [{ pieces: 4, match: /Chance on melee autoattack and spellcast/, effects: SPELL_POWER_65, why: SPELL_POWER_65_WHY }],

  // ---------------------------------------------------------- other sets
  65: [{ pieces: 2, match: /lowers their armor by 100/, set: { stats: { ArmorPenetration: 100 } },
    why: "Spider's Kiss: the target's armor 100 lower for 10 sec, a debuff of its own that stacks with the raid's (wowsims)" }],
  2071: [{ pieces: 2, match: /increase your Attack Power by 40/,
    effects: [{ kind: 'proc', trigger: 'hit', chance: 10, duration: 15, stats: { AttackPower: 40 } }],
    why: 'Teachings of the Furbolgs: only the attack power half procs in game (no effect of 1294087 casts the ' +
      'Intellect half, wowsims); 10% chance (wowsims setBonusProcRates)' }],

  // ---------------------------------------------------------- class sets
  506: [{ pieces: 3, match: /when you cast a Judgement/,
    effects: [{ kind: 'proc', trigger: 'hit', ppm: 1.2, mana: 100 }],
    why: 'Battlegear of Eternal Justice: Retribution and Protection, who fight in melee (the hit trigger), judge ' +
      'about every 10 sec; 20% of 6 Judgements a minute is 1.2 procs' }],
  525: [{ pieces: 8, match: /Epiphany/, set: { stats: { MP5: 24 } },
    why: 'Vestments of Faith: Epiphany (28804) is 24 mana per 5 sec for 30 sec; 5% of casts (wowsims setBonusProcRates)' }],
  526: [{ pieces: 6, match: /take up to 200 increased damage/, set: { damage: 163 },
    why: 'Frostfire Regalia: the next spell that hits the target takes up to 200 more at its own coefficient, ' +
      'about 163 for Frostbolt (0.814); 20% of damage spells (wowsims setBonusProcRates)' }],
};
