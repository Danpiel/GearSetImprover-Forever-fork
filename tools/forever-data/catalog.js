#!/usr/bin/env node
// Builds Libs/LibForeverItemData-1.0/Data/Catalog.lua: every piece of gear
// that can be had in WoW Forever, with its slot, level, stats and where it
// comes from, for GearSetImprover's Recommendations tab. From wowsims/forever's
// item database (MIT): phase 1 is what can be had now; the classic raids
// Forever has not opened (Molten Core, Blackwing Lair, Zul'Gurub, both
// Ahn'Qiraj, Naxxramas) are left out, and the loot of a raid opening on a
// date (OPENS) carries that date.
// Which boss of an open raid drops what comes from LibForeverLoot's dataset
// (https://github.com/Danpiel/LibForeverLoot, MIT; built from the game's
// tables, EG Link's drops, CC BY 4.0, and AllTheThings, MIT): inside the raids
// it lists, its bosses replace wowsims's drop sources, and a boss's tier
// tokens add the tier pieces they buy.
//   node catalog.js <wowsims checkout>/assets/database/db.json <LibForeverLoot>/dataset/forever-loot.json
'use strict';
const fs = require('fs');
const path = require('path');

const OUT = path.join(__dirname, '..', '..', 'Libs', 'LibForeverItemData-1.0', 'Data', 'Catalog.lua');
const [src, lootSrc] = process.argv.slice(2);
if (!src || !lootSrc) {
  console.error('usage: node catalog.js <wowsims>/assets/database/db.json <LibForeverLoot>/dataset/forever-loot.json');
  process.exit(2);
}
const db = JSON.parse(fs.readFileSync(src, 'utf8'));
const loot = JSON.parse(fs.readFileSync(lootSrc, 'utf8'));
const today = new Date().toISOString().slice(0, 10);

const CLOSED = new Set(['Molten Core', 'Blackwing Lair', "Zul'Gurub", "Ruins of Ahn'Qiraj", "Ahn'Qiraj", "Temple of Ahn'Qiraj", 'Naxxramas']);
// raids that open on a date, by zone name: { [name] = Unix time }. None now: Onyxia's Lair, Hyjal Summit and
// The Barrow Deeps opened on 9 December 2026.
const OPENS = {};
// quests that need a dated raid's loot but are handed in elsewhere: { [quest ID] = Unix time }
const OPENS_QUESTS = {};

// Forever's tier 1 tokens: wowsims ItemType of the piece they buy (1 head, 3 shoulder, 5 chest, 10 feet) and the
// classes that share them (wowsims Class: 1 warrior, 2 paladin, 3 hunter, 4 rogue, 5 priest, 7 shaman, 8 mage,
// 9 warlock, 11 druid). A token buys its slot's piece of each tier set of those classes.
const HARBINGER = [1, 7, 9], SENTINEL = [2, 4, 5], WARDEN = [3, 8, 11];
const TOKENS = {
  279031: [1, WARDEN], 279032: [1, SENTINEL], 279033: [1, HARBINGER], // Corrupted Helm of the ...
  279028: [3, WARDEN], 279029: [3, SENTINEL], 279030: [3, HARBINGER], // Corrupted Pauldrons of the ...
  279024: [5, WARDEN], 279025: [5, SENTINEL], 279026: [5, HARBINGER], // Corrupted Chestguard of the ...
  279040: [10, WARDEN], 279041: [10, SENTINEL], 279042: [10, HARBINGER], // Corrupted Boots of the ...
};
// The pieces are of item level 65 to 72 by slot (a few of a slot can differ from the rest); the same sets' pieces of
// item level 60 in those slots are not the tokens'.
const TIER_SETS = [2098, 2115], TOKEN_MIN_LEVEL = 65;

// wowsims Stat index -> [GearSetImprover stat key, rating per percent]
const STATS = {
  0: ['Strength'], 1: ['Agility'], 2: ['Stamina'], 3: ['Intellect'], 13: ['Spirit'],
  6: ['ArcaneSpellPower'], 7: ['FireSpellPower'], 8: ['FrostSpellPower'], 9: ['HolySpellPower'],
  10: ['NatureSpellPower'], 11: ['ShadowSpellPower'], 12: ['SpellPenetration'],
  16: ['FeralAttackPower'], 17: ['Hit', 10], 18: ['Crit', 14], 19: ['Haste', 10],
  20: ['ArmorPenetration'], 21: ['AvoidanceReduction', 10], 22: ['Defense'], 23: ['Block', 5],
  24: ['BlockValue'], 25: ['Dodge', 12], 26: ['Parry', 15], 27: ['Armor'], 28: ['Armor'], 31: ['MP5'],
  32: ['ArcaneResist'], 33: ['FireResist'], 34: ['FrostResist'], 35: ['NatureResist'], 36: ['ShadowResist'],
};
const PSEUDO = { 4: 'Dodge', 5: 'Parry', 12: 'Hit', 13: 'Hit', 14: 'Crit', 15: 'Crit', 16: 'Block', 20: 'Haste', 22: 'Haste', 27: 'AvoidanceReduction' };

const zoneName = new Map(db.zones.map(z => [z.id, z.name]));
const npcName = new Map((db.npcs || []).map(n => [n.id, n.name]));
const factionName = new Map((db.factions || []).map(f => [f.id, f.name]));
const used = { npc: new Map(), zone: new Map(), quest: new Map(), faction: new Map() };
const use = (kind, id, name) => { if (id && name && !used[kind].has(id)) used[kind].set(id, name); return id || 0; };

// the tier pieces each token buys
const tierPieces = id => {
  const [type, classes] = TOKENS[id];
  return db.items.filter(it => it.type === type && it.setId >= TIER_SETS[0] && it.setId <= TIER_SETS[1] &&
    it.scalingOptions && it.scalingOptions['0'] && it.scalingOptions['0'].ilvl >= TOKEN_MIN_LEVEL &&
    (it.classAllowlist || []).some(c => classes.includes(c))).map(it => it.id);
};

// item -> the open raids' bosses that drop it (LibForeverLoot). A raid is wowsims's zone of the same name. A boss is
// its first creature, or an id of its own below 0 when it has none; the bosses' shared loot and the trash's are
// left out, as the closed raids are.
const RAID = new Map(), LOOT_ZONES = new Set();
const zoneByName = new Map(db.zones.map(z => [z.name, z.id]));
let noNpc = 0, raids = 0, tokens = 0;
for (const inst of loot.instances) {
  if (inst.kind !== 'raid' || CLOSED.has(inst.name)) continue;
  const zone = zoneByName.get(inst.name);
  if (!zone) { console.error(`LibForeverLoot's ${inst.name} has no zone in wowsims's database`); process.exit(1); }
  LOOT_ZONES.add(zone);
  raids++;
  for (const b of inst.bosses) {
    if (!['boss', 'rare', 'chest'].includes(b.kind) || !(b.loot || []).length) continue;
    const drop = { npc: (b.creatures && b.creatures[0]) || --noNpc, name: b.name, zone, zoneName: inst.name };
    const ids = [];
    for (const [id] of b.loot) {
      ids.push(id);
      if (TOKENS[id]) { ids.push(...tierPieces(id)); tokens++; }
    }
    for (const id of ids) {
      if (!RAID.has(id)) RAID.set(id, []);
      if (!RAID.get(id).includes(drop)) RAID.get(id).push(drop);
    }
  }
}
if (tokens !== Object.keys(TOKENS).length) console.warn(`LibForeverLoot has ${tokens} of the ${Object.keys(TOKENS).length} tier tokens`);

const q = s => '"' + String(s).replace(/\\/g, '\\\\').replace(/"/g, '\\"') + '"';
const r3 = v => Math.round(v * 1000) / 1000;
// A Lua long string, with a bracket level the text does not close
function LongString(s) {
  let eq = '==';
  while (s.includes(']' + eq + ']')) eq += '=';
  return '[' + eq + '[' + s + ']' + eq + ']';
}

let items = '', n = 0, skipped = 0, dated = 0;
for (const it of db.items.sort((a, b) => a.id - b.id)) {
  if (!it.type || it.phase !== 1) continue;
  const so = it.scalingOptions && it.scalingOptions['0'];
  // sources; an item from a closed raid is out (unless an open raid drops it too: then only that raid's source goes),
  // one from a raid opening later carries the date
  const parts = [], raid = RAID.get(it.id);
  let closed = false, opens = 0;
  for (const s of it.sources || []) {
    const k = Object.keys(s)[0], v = s[k];
    const zone = v && v.zoneId > 0 ? zoneName.get(v.zoneId) : '';
    if (zone && CLOSED.has(zone)) { closed = true; if (raid) continue; }
    // in a raid LibForeverLoot lists, its bosses are the item's drops there
    if (k === 'drop' && raid && LOOT_ZONES.has(v.zoneId)) continue;
    const dated = (zone && OPENS[zone]) || (k === 'quest' && OPENS_QUESTS[v.id]);
    if (dated) opens = opens ? Math.min(opens, dated) : dated;
    if (k === 'drop') parts.push(`{"d",${use('npc', v.npcId, npcName.get(v.npcId) || v.otherName)},${use('zone', v.zoneId, zone)}}`);
    else if (k === 'quest') parts.push(`{"q",${use('quest', v.id, v.name)},${v.zoneId > 0 ? use('zone', v.zoneId, zone) : 0},${v.faction || 0}}`);
    else if (k === 'soldBy') parts.push(`{"v",${use('npc', v.npcId, v.npcName)},${use('zone', v.zoneId, zone)},${v.faction || 0}}`);
    else if (k === 'crafted') parts.push(`{"c",${v.profession || 0},${v.spellId || 0}}`);
    else if (k === 'rep') parts.push(`{"r",${use('faction', v.repFactionId, factionName.get(v.repFactionId))},${v.repLevel || 0},${v.factionId || 0}}`);
    else if (k === 'pvp') parts.push('{"p"}');
  }
  for (const d of raid || []) {
    const p = `{"d",${use('npc', d.npc, d.name)},${use('zone', d.zone, d.zoneName)}}`;
    if (!parts.includes(p)) parts.push(p);
    if (OPENS[d.zoneName]) opens = opens ? Math.min(opens, OPENS[d.zoneName]) : OPENS[d.zoneName];
  }
  if (closed && !raid && !parts.some(p => !p.startsWith('{"d"'))) { skipped++; continue; }
  // stats for a quick first pick (the tab scores the best of them with GearSetImprover itself)
  const st = (so && so.stats) || {}, out = {};
  const add = (k, v) => { if (v) out[k] = r3((out[k] || 0) + v); };
  for (const [i, v] of Object.entries(st)) { const m = STATS[i]; if (m) add(m[0], v / (m[1] || 1)); }
  const ap = st[14] || 0, rap = st[15] || 0;
  add('AttackPower', ap);
  if (rap > ap) add('RangedAttackPower', rap - ap);
  const heal = st[4] || 0, dmg = st[5] || 0;
  add('SpellPower', dmg);
  if (heal > dmg) add('HealingPower', heal);
  const ps = it.pseudoStats || [], best = {};
  for (const [i, k] of Object.entries(PSEUDO)) if (ps[i]) best[k] = Math.max(best[k] || 0, ps[i]);
  for (const [k, v] of Object.entries(best)) add(k, v);
  let dps = 0;
  if (so && so.weaponDamageMax && it.weaponSpeed) dps = r3((so.weaponDamageMin + so.weaponDamageMax) / 2 / it.weaponSpeed);
  // wowsims has no required level for some items (1058 pieces): estimated from the item level as the game does for
  // gear of its quality, so a level filter does not let level 60 gear through to low characters
  let req = it.reqLvl || 0;
  if (!req && so && so.ilvl && (it.quality || 1) >= 2) req = Math.max(1, Math.min(60, so.ilvl - 5));
  let e = `[${it.id}]={t=${it.type},q=${it.quality || 1},r=${req}`;
  if (so && so.ilvl) e += `,l=${so.ilvl}`;
  if (it.handType) e += `,h=${it.handType}`;
  if (it.weaponType) e += `,w=${it.weaponType}`;
  if (it.rangedWeaponType) e += `,rw=${it.rangedWeaponType}`;
  if (it.armorType) e += `,a=${it.armorType}`;
  if (it.classAllowlist) e += `,c={${it.classAllowlist.join(',')}}`;
  if (dps) e += `,dps=${dps}`;
  // the item set it belongs to (LibForeverItemData Sets), so the tab counts the bonus a candidate would complete
  if (it.setId) e += `,set=${it.setId}`;
  if (opens) { e += `,o=${opens}`; dated++; }
  const keys = Object.keys(out).sort();
  if (keys.length) e += ',s={' + keys.map(k => `${k}=${out[k]}`).join(',') + '}';
  if (parts.length) e += ',src={' + parts.join(',') + '}';
  items += '    ' + e + '},\n';
  n++;
}

const names = kind => [...used[kind].entries()].sort((a, b) => a[0] - b[0]).map(([id, nm]) => `[${id}]=${q(nm)}`).join(',');
const lua = `-- LibForeverItemData-1.0: the gear that can be had in WoW Forever
-- Generated by tools/forever-data/catalog.js from wowsims/forever's item
-- database (MIT) and, for the open raids' bosses, LibForeverLoot's dataset
-- (MIT; from the game's tables, EG Link's drops by Efficient Games, CC BY 4.0,
-- and AllTheThings, MIT), build ${loot.build}, on ${today}. Do not edit by hand.
-- items[itemID] = { t = wowsims ItemType (1 head ... 12 trinket, 13 weapon,
--   14 ranged), q = quality, r = required level, l = item level, h = hand type
--   (1 main, 2 one, 3 off, 4 two hand), w / rw = weapon / ranged type, a = armor
--   type, c = { class IDs } of class items, dps, set = item set ID (lib.Sets),
--   o = time its raid opens, s = { stats, GearSetImprover keys }, src = { sources } }
-- Sources: {"d", npc, zone} drop, {"q", quest, zone, side} quest, {"v", npc,
--   zone, side} vendor, {"c", profession, spell} craft, {"r", faction, standing,
--   side} reputation, {"p"} PvP; side 1 Alliance, 2 Horde, 0 both. English
--   names of npcs, zones, quests and factions below; the client's own names
--   win where it has them (C_Map, C_QuestLog, GetFactionInfoByID).
-- Kept as text: as tables it takes about 5 MB, and only a gear browser reads
-- it. lib.Catalog makes the tables the first time it is read
-- (LibForeverItemData-1.0.lua).
local lib = LibStub and LibStub("LibForeverItemData-1.0", true)
if not lib then return end
lib.Catalog = nil
lib.CatalogSource = ${LongString(`return {
  npc = {${names('npc')}},
  zone = {${names('zone')}},
  quest = {${names('quest')}},
  faction = {${names('faction')}},
  items = {
${items}  },
}`)}
`;
fs.writeFileSync(OUT, lua);
const raidItems = [...RAID.keys()].filter(id => items.includes(`[${id}]=`)).length;
console.log(`Catalog.lua: ${n} items (${dated} from raids opening later, ${raidItems} of the ${RAID.size} items ${raids} open raids drop in LibForeverLoot), ${skipped} from closed raids left out`);
