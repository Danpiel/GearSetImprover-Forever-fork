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
