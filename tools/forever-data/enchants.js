#!/usr/bin/env node
// Builds Libs/LibForeverItemData-1.0/Data/Enchants.lua: the enchantments that can be had in WoW Forever, what each
// gives and goes on, what it takes and where it is learnt, for GearSetImprover's enchant scores and the enchant
// picks of its Gear to get tab.
// What an enchantment gives, what it goes on and where its formula or item comes from: wowsims/forever's item
// database (MIT). Phase 1 is what can be had now: the enchantments of the raids Forever has not opened (Zul'Gurub,
// Naxxramas, Ahn'Qiraj) are phase 2 there, marked ph=2 here and never a pick; those of them nothing says the source
// of (left over in the game's files) are left out. The enchanting recipes, their reagents, the trainers' and vendors'
// prices: LibForeverProfessions' dataset (https://github.com/Danpiel/LibForeverProfessions, MIT; from the game's
// tables, EG Link by Efficient Games, CC BY 4.0, and AllTheThings, MIT).
//   node enchants.js <wowsims checkout>/assets/database/db.json <LibForeverProfessions>/dataset/forever-professions.json
'use strict';
const fs = require('fs');
const path = require('path');

const OUT = path.join(__dirname, '..', '..', 'Libs', 'LibForeverItemData-1.0', 'Data', 'Enchants.lua');
const [src, profSrc] = process.argv.slice(2);
if (!src || !profSrc) {
  console.error('usage: node enchants.js <wowsims>/assets/database/db.json <LibForeverProfessions>/dataset/forever-professions.json');
  process.exit(2);
}
const db = JSON.parse(fs.readFileSync(src, 'utf8'));
const prof = JSON.parse(fs.readFileSync(profSrc, 'utf8'));
// What the quests that give an enchantment item ask for, and what vendors ask for such items (Wowhead's WoW Forever
// pages; neither wowsims nor LibForeverProfessions has them)
const extra = JSON.parse(fs.readFileSync(path.join(__dirname, 'enchant-sources.json'), 'utf8'));
const today = new Date().toISOString().slice(0, 10);

// wowsims Stat index -> [GearSetImprover stat key, rating per percent] (as catalog.js reads items); 29 Health counts
// as Stamina (15 health a point: WoW Forever's since 1 December 2026), 30 Mana as Mana, 38 armor as Armor
const STATS = {
  0: ['Strength'], 1: ['Agility'], 2: ['Stamina'], 3: ['Intellect'], 13: ['Spirit'],
  6: ['ArcaneSpellPower'], 7: ['FireSpellPower'], 8: ['FrostSpellPower'], 9: ['HolySpellPower'],
  10: ['NatureSpellPower'], 11: ['ShadowSpellPower'], 12: ['SpellPenetration'],
  16: ['FeralAttackPower'], 17: ['Hit', 10], 18: ['Crit', 14], 19: ['Haste', 10],
  20: ['ArmorPenetration'], 21: ['AvoidanceReduction', 10], 22: ['Defense'], 23: ['Block', 5],
  24: ['BlockValue'], 25: ['Dodge', 12], 26: ['Parry', 15], 27: ['Armor'], 28: ['Armor'], 29: ['Stamina', 15],
  30: ['Mana'], 31: ['MP5'],
  32: ['ArcaneResist'], 33: ['FireResist'], 34: ['FrostResist'], 35: ['NatureResist'], 36: ['ShadowResist'],
  38: ['Armor'],
};
// wowsims PseudoStat index -> key, in percent: dodge, parry, block, expertise
const PSEUDO = { 4: 'Dodge', 5: 'Parry', 16: 'Block', 27: 'AvoidanceReduction' };
// Hit, crit and haste in percent, as wowsims PseudoStat indexes of melee attacks, ranged attacks and spells. One that
// holds for all three is the key itself (Hit, Crit, Haste), as a rating's; one that holds for some of them only is a
// key for each it holds for (MeleeHaste, RangedHaste, SpellHaste, ...), which GearSetImprover counts for the specs whose
// attacks they are: Iron Counterweight's attack speed is nothing to a caster's staff.
const SIDED = { Hit: [12, 24, 13], Crit: [14, 25, 15], Haste: [20, 21, 22] };
const SIDES = ['Melee', 'Ranged', 'Spell'];
const r3 = v => Math.round(v * 1000) / 1000;

function Sided(add, key, [m, r, sp]) {
  if (!m && !r && !sp) return;
  if (m === r && r === sp) { add(key, m); return; }
  [m, r, sp].forEach((v, i) => add(SIDES[i] + key, v));
}

function Stats(e) {
  const st = e.stats || [], out = {};
  const add = (k, v) => { if (v) out[k] = r3((out[k] || 0) + v); };
  st.forEach((v, i) => { const m = STATS[i]; if (m && v) add(m[0], v / (m[1] || 1)); });
  const ap = st[14] || 0, rap = st[15] || 0;
  add('AttackPower', ap);
  if (rap > ap) add('RangedAttackPower', rap - ap);
  const heal = st[4] || 0, dmg = st[5] || 0;
  add('SpellPower', dmg);
  if (heal > dmg) add('HealingPower', heal);
  const ps = e.pseudoStats || [];
  for (const [i, k] of Object.entries(PSEUDO)) add(k, ps[i] || 0);
  for (const [k, idx] of Object.entries(SIDED)) Sided(add, k, idx.map(i => ps[i] || 0));
  if (e.weaponDamage) out.wd = r3(e.weaponDamage);
  return out;
}

// LibForeverProfessions: the enchanting recipes by spell, the recipes by the item they make, the formulas' sources
const recipeBySpell = new Map(), recipeByItem = new Map();
for (const p of prof.professions) {
  for (const r of p.recipes) {
    if (p.id === 333 && r.slot) recipeBySpell.set(r.spell, r);
    if (r.item && !recipeByItem.has(r.item)) recipeByItem.set(r.item, Object.assign({ prof: p.id }, r));
  }
}
const lfpNpc = id => prof.npcs[String(id)] && prof.npcs[String(id)].name;
const lfpQuest = id => prof.quests[String(id)];

const zoneName = new Map(db.zones.map(z => [z.id, z.name]));
const npcName = new Map((db.npcs || []).map(n => [n.id, n.name]));
const factionName = new Map((db.factions || []).map(f => [f.id, f.name]));
const used = { npc: new Map(), zone: new Map(), quest: new Map(), faction: new Map() };
const use = (kind, id, name) => { if (id && name && !used[kind].has(id)) used[kind].set(id, name); return id || 0; };
const q = s => '"' + String(s).replace(/\\/g, '\\\\').replace(/"/g, '\\"') + '"';

// The sources of a formula or of the item that puts an enchantment on, as the catalog writes them
function Sources(e, recipe) {
  const parts = [];
  for (const s of e.sources || []) {
    const k = Object.keys(s)[0], v = s[k];
    const zone = v && v.zoneId > 0 ? zoneName.get(v.zoneId) : '';
    // a drop with neither a creature nor a zone is a world drop: no source the tab can name
    if (k === 'drop' && !v.npcId && !(v.zoneId > 0)) continue;
    if (k === 'drop') parts.push(`{"d",${use('npc', v.npcId, npcName.get(v.npcId) || v.otherName)},${use('zone', v.zoneId, zone)}}`);
    else if (k === 'quest') parts.push(`{"q",${use('quest', v.id, v.name)},${v.zoneId > 0 ? use('zone', v.zoneId, zone) : 0},${v.faction || 0}}`);
    else if (k === 'soldBy') parts.push(`{"v",${use('npc', v.npcId, v.npcName)},${use('zone', v.zoneId, zone)},${v.faction || 0}}`);
    else if (k === 'crafted') parts.push(`{"c",${v.profession || 0},${v.spellId || 0}}`);
    else if (k === 'rep') parts.push(`{"r",${use('faction', v.repFactionId, factionName.get(v.repFactionId))},${v.repLevel || 0},${v.factionId || 0}}`);
  }
  // a formula wowsims has no source of: the vendors and quests LibForeverProfessions knows (no zone: its places are
  // map IDs, not the zones the catalog names)
  if (!parts.length && recipe && recipe.recipe_item) {
    for (const s of prof.recipe_items[String(recipe.recipe_item)] || []) {
      if (s[0] === 'v' && lfpNpc(s[1])) parts.push(`{"v",${use('npc', s[1], lfpNpc(s[1]))},0,0}`);
      else if (s[0] === 'q' && lfpQuest(s[1])) {
        const qd = lfpQuest(s[1]);
        parts.push(`{"q",${use('quest', s[1], qd.title)},0,${qd.side || 0}}`);
      } else if (s[0] === 'd' && lfpNpc(s[1])) parts.push(`{"d",${use('npc', s[1], lfpNpc(s[1]))},0}`);
    }
  }
  return parts;
}

// Whether anything says where a formula or item comes from: a source of wowsims', or one LibForeverProfessions knows
const HasSource = (e, recipe) => (e.sources || []).length > 0
  || Boolean(recipe && recipe.recipe_item && (prof.recipe_items[String(recipe.recipe_item)] || []).length);

const reagents = list => (list || []).map(([id, n]) => `${id},${n}`).join(',');
const stats = new Map();
let list = '', n = 0, nLater = 0, fromRecipe = 0, fromItem = 0, priced = 0;
const reagentIDs = new Set();
const sorted = db.enchants.slice().sort((a, b) => (a.phase || 1) - (b.phase || 1)).sort((a, b) => a.effectId - b.effectId || a.type - b.type);
for (const e of sorted) {
  const later = (e.phase || 1) > 1;
  // an enchanting recipe (its spell, or one of the spells that put the enchantment on), else the item that does
  let recipe;
  for (const sp of [e.spellId, ...(e.applySpellIds || [])]) if (sp && recipeBySpell.has(sp)) { recipe = recipeBySpell.get(sp); break; }
  const types = [e.type, ...(e.extraTypes || [])];
  // a later one has to have a source before it, its reagents or its names count for anything
  if (later && !HasSource(e, recipe)) continue;
  let entry = `e=${e.effectId},n=${q(e.name)},t={${types.join(',')}}`;
  if (later) entry += ',ph=2';
  if (e.enchantType) entry += `,et=${e.enchantType}`;
  if (e.quality) entry += `,q=${e.quality}`;
  if (e.classAllowlist && e.classAllowlist.length) entry += `,c={${e.classAllowlist.join(',')}}`;
  let made;
  if (recipe) {
    fromRecipe++;
    entry += `,sp=${recipe.spell},sk=${recipe.skill || 0}`;
    if (recipe.recipe_item) entry += `,fi=${recipe.recipe_item}`;
    if (recipe.trainer !== undefined) entry += `,tr=${recipe.trainer}`;
    else if (recipe.auto) entry += ',tr=0';
    made = recipe;
  } else if (e.itemId) {
    // armor kits, scopes, spikes, arcanums: the item, and what makes it where a profession does (its name the
    // game's: wowsims calls the five Lesser Arcanums of Burning Steppes "Lesser Arcane Amalgamation")
    fromItem++;
    const own = prof.items[String(e.itemId)];
    if (own && own.name) entry = entry.replace(`n=${q(e.name)}`, `n=${q(own.name)}`);
    entry += `,item=${e.itemId}`;
    const [lv, il] = extra.items[String(e.itemId)] || [e.lvl, 0];
    if (lv) entry += `,lv=${lv}`;
    if (il) entry += `,il=${il}`;
    made = recipeByItem.get(e.itemId);
    if (made) entry += `,pr=${made.prof}`;
  } else {
    continue; // neither a recipe Forever has nor an item: nothing a player can get
  }
  if (made && made.reagents && made.reagents.length) {
    entry += `,r={${reagents(made.reagents)}}`;
    for (const [id] of made.reagents) reagentIDs.add(id);
    priced++;
  }
  // an item a quest gives: what the quest asks for stands as its reagents (rq), the price of the item's making
  if (!recipe && !(made && made.reagents && made.reagents.length)) {
    const asks = (e.sources || []).map(x => x.quest && extra.quests[String(x.quest.id)]).find(Boolean);
    if (asks) {
      entry += `,r={${reagents(asks)}},rq=1`;
      for (const [id] of asks) reagentIDs.add(id);
      priced++;
    }
  }
  const parts = Sources(e, recipe);
  if (!parts.length && !(recipe && (recipe.trainer !== undefined || recipe.auto))) {
    // no source and no trainer: nothing says where it comes from now
    if (!recipe) continue;
  }
  if (parts.length) entry += `,src={${parts.join(',')}}`;
  const s = Stats(e);
  if (Object.keys(s).length && !stats.has(e.effectId)) stats.set(e.effectId, s);
  list += `    {${entry}},\n`;
  n++;
  if (later) nLater++;
}

// Temporary enchantments on a weapon (wowsims' consumables of the kinds imbue and weapon imbue): sharpening stones,
// weightstones and oils, firestones, spellstones, a mage's scrolls of imbue, poisons. The weapons each takes are the
// subclasses and inventory types of its spell's SpellEquippedItems masks (none: any).
const TRADE = { 171: 1, 164: 2, 333: 3, 202: 4, 165: 8, 186: 9, 393: 10, 197: 11 }; // LibForeverProfessions -> wowsims
const bits = mask => { const out = []; for (let i = 0; i < 31; i++) if (mask & (1 << i)) out.push(i); return out; };
let temp = '', nTemp = 0;
for (const c of db.consumables.filter(x => (x.type === 6 || x.type === 13) && x.temporaryEnchant).sort((a, b) => a.id - b.id)) {
  const te = c.temporaryEnchant, st = Stats(te);
  if (Object.keys(st).length && !stats.has(te.effectId)) stats.set(te.effectId, st);
  const own = prof.items[String(c.id)];
  let entry = `e=${te.effectId},n=${q((own && own.name) || c.name)},item=${c.id},ty=${c.type}`;
  if (c.lvl) entry += `,lv=${c.lvl}`;
  if (c.classAllowlist && c.classAllowlist.length) entry += `,c={${c.classAllowlist.join(',')}}`;
  if (c.weaponSubclassMask) entry += `,ws={${bits(c.weaponSubclassMask).join(',')}}`;
  if (c.weaponInventoryTypeMask) entry += `,wl={${bits(c.weaponInventoryTypeMask).join(',')}}`;
  const made = recipeByItem.get(c.id), parts = [];
  if (made) {
    entry += `,pr=${made.prof},sk=${made.skill || 0}`;
    if (made.recipe_item) entry += `,fi=${made.recipe_item}`;
    if (made.trainer !== undefined) entry += `,tr=${made.trainer}`;
    else if (made.auto) entry += ',tr=0';
    if (made.reagents && made.reagents.length) {
      entry += `,r={${reagents(made.reagents)}}`;
      for (const [id] of made.reagents) reagentIDs.add(id);
    }
    if (TRADE[made.prof]) parts.push(`{"c",${TRADE[made.prof]},${made.spell || 0}}`);
    parts.push(...Sources({}, made));
  }
  if (parts.length) entry += `,src={${parts.join(',')}}`;
  temp += `    {${entry}},\n`;
  nTemp++;
}

const vendorPrices = Object.assign({}, prof.vendor_prices, extra.vendor);
const vendorIDs = [...new Set([...reagentIDs, ...Object.keys(extra.vendor).map(Number)])];
const vendor = vendorIDs.filter(id => vendorPrices[String(id)]).sort((a, b) => a - b)
  .map(id => `[${id}]=${vendorPrices[String(id)]}`).join(',');
const statLines = [...stats.entries()].sort((a, b) => a[0] - b[0]).map(([id, s]) =>
  `  [${id}]={${Object.keys(s).sort().map(k => `${k}=${s[k]}`).join(',')}},`).join('\n');
const names = kind => [...used[kind].entries()].sort((a, b) => a[0] - b[0]).map(([id, nm]) => `[${id}]=${q(nm)}`).join(',');

// A long Lua string the text does not close early
function LongString(t) {
  let eq = '==';
  while (t.includes(']' + eq + ']')) eq += '=';
  return '[' + eq + '[' + t + ']' + eq + ']';
}

const lua = `-- LibForeverItemData-1.0: WoW Forever's enchantments
-- Generated by tools/forever-data/enchants.js from wowsims/forever's item
-- database (MIT) and LibForeverProfessions' dataset (MIT; from the game's
-- tables, EG Link by Efficient Games, CC BY 4.0, and AllTheThings, MIT), build
-- ${prof.build}, on ${today}. Do not edit by hand.
-- lib.EnchantStats[effect] = what an enchantment gives (GearSetImprover keys;
--   wd: flat damage on the weapon's hits; Melee*, Ranged*, Spell* Hit, Crit
--   and Haste: percent for those attacks only, as attack speed), for the
--   enchantments that give stats. Tables: scores read it for every enchanted
--   item.
-- lib.Enchants: kept as text, as the catalog is (as tables it takes about
--   250 KB and only the enchantment picks read it); its first read makes the
--   tables (LibForeverItemData-1.0.lua).
--   list = one entry an enchantment and the kind of item it goes on: e =
--   effect (the link's enchant ID), n = English name, t = { wowsims ItemTypes
--   it goes on: 1 head, 2 neck, 3 shoulder, 4 back, 5 chest, 6 wrist, 7 hands,
--   9 legs, 10 feet, 13 weapon, 14 ranged }, et = wowsims EnchantType (1
--   two-hand weapons, 2 shields, 3 armor kits, 4 staves, 5 held in off hand),
--   q = quality, c = { class IDs }; an enchanting recipe: sp = its spell, sk =
--   the skill, fi = the formula item, tr = a trainer's price in copper (0:
--   learnt with the profession or price unknown); an item that puts it on:
--   item, lv = the level it asks of the player, il = the least item level of
--   what it goes on, pr = the profession that makes it; ph = 2: of a raid
--   Forever has not opened; r = { reagent,
--   count, ... } of the recipe (rq = 1: what the quest that gives the item
--   asks for); src = where the formula or the item comes from, as the
--   catalog's sources (Catalog.lua).
--   temp = one entry a temporary enchantment of a weapon, the item that puts
--   it on: e = its effect, n, item, ty = wowsims ConsumableType (6 stone or
--   oil, 13 firestone, spellstone, scroll of imbue, poison: a weapon holds
--   one of each), lv, c; ws = { weapon subclasses it takes }, wl = { inventory
--   types it takes } (none: any); pr, sk, fi, tr, r, src as above.
--   vendor[item] = what a vendor asks for a reagent or an enchantment item, in
--   copper.
local lib = LibStub and LibStub("LibForeverItemData-1.0", true)
if not lib then return end
lib.EnchantStats = {
${statLines}
}
lib.Enchants = nil
lib.EnchantsSource = ${LongString(`return {
  npc = {${names('npc')}},
  zone = {${names('zone')}},
  quest = {${names('quest')}},
  faction = {${names('faction')}},
  vendor = {${vendor}},
  list = {
${list}  },
  temp = {
${temp}  },
}`)}
`;
fs.writeFileSync(OUT, lua);
console.log(`Enchants.lua: ${n} enchantments (${nLater} of raids not open, ${fromRecipe} enchanting recipes, ${fromItem} items), ${priced} with reagents, ` +
  `${nTemp} temporary ones, ${stats.size} with stats, ${vendor ? vendor.split(',').length : 0} items vendors sell`);
