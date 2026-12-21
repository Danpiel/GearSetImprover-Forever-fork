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
// The gear Forever's professions make that wowsims's database does not have (its own new recipes, low level
// crafts) comes from LibForeverProfessions' recipes (https://github.com/Danpiel/LibForeverProfessions, MIT: what
// each makes, the profession and the spell) and each item's English Wowhead tooltip (slot, armor or weapon type,
// levels, stats), which fetch.js caches: --craft-ids writes their list, craft-ids.txt, first.
//   node catalog.js <wowsims>/assets/database/db.json <LibForeverLoot>/dataset/forever-loot.json \
//       <LibForeverProfessions>/dataset/forever-professions.json [--craft-ids]
//   node fetch.js items craft-ids.txt enUS     (after --craft-ids, then catalog.js again without it)
'use strict';
const fs = require('fs');
const path = require('path');
const P = require('./parse');

const OUT = path.join(__dirname, '..', '..', 'Libs', 'LibForeverItemData-1.0', 'Data', 'Catalog.lua');
const CRAFT_IDS = path.join(__dirname, 'craft-ids.txt');
const TOOLTIPS = path.join(__dirname, 'cache', 'items', 'enUS');
const args = process.argv.slice(2);
const craftIds = args.includes('--craft-ids');
const [src, lootSrc, profSrc] = args.filter(a => !a.startsWith('--'));
if (!src || !lootSrc || !profSrc) {
  console.error('usage: node catalog.js <wowsims>/assets/database/db.json <LibForeverLoot>/dataset/forever-loot.json ' +
    '<LibForeverProfessions>/dataset/forever-professions.json [--craft-ids]');
  process.exit(2);
}
const db = JSON.parse(fs.readFileSync(src, 'utf8'));
const loot = JSON.parse(fs.readFileSync(lootSrc, 'utf8'));
const prof = JSON.parse(fs.readFileSync(profSrc, 'utf8'));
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

// LibForeverProfessions' professions (skill lines) as wowsims's Profession: 1 alchemy, 2 blacksmithing,
// 3 enchanting, 4 engineering, 8 leatherworking, 9 mining, 10 skinning, 11 tailoring
const PROFESSION = { 171: 1, 164: 2, 333: 3, 202: 4, 165: 8, 186: 9, 393: 10, 197: 11 };
// item -> [profession, spell] of the first recipe that makes it
const CRAFTED = new Map();
for (const p of prof.professions) {
  if (!PROFESSION[p.id]) continue;
  for (const r of p.recipes) if (r.item && !CRAFTED.has(r.item)) CRAFTED.set(r.item, [PROFESSION[p.id], r.spell || 0]);
}
const inWowsims = new Set(db.items.map(it => it.id));
const extraCrafts = [...CRAFTED.keys()].filter(id => !inWowsims.has(id)).sort((a, b) => a - b);
if (craftIds) {
  fs.writeFileSync(CRAFT_IDS, extraCrafts.join('\n') + '\n');
  console.log(`craft-ids.txt: ${extraCrafts.length} items Forever's professions make that wowsims's database has not`);
  process.exit(0);
}

const q = s => '"' + String(s).replace(/\\/g, '\\\\').replace(/"/g, '\\"') + '"';
const r3 = v => Math.round(v * 1000) / 1000;
// A Lua long string, with a bracket level the text does not close
function LongString(s) {
  let eq = '==';
  while (s.includes(']' + eq + ']')) eq += '=';
  return '[' + eq + '[' + s + ']' + eq + ']';
}

// A crafted item wowsims's database has not, read from its English Wowhead tooltip into a catalog entry as wowsims's
// would be: { t, q, r, l, h, w, rw, a, c, dps, set, s }; null for what is not gear (bags, kits, shirts), undefined
// when the tooltip is not in the cache.
const SLOT_TYPE = { Head: 1, Neck: 2, Shoulder: 3, Back: 4, Chest: 5, Wrist: 6, Hands: 7, Waist: 8, Legs: 9, Feet: 10,
  Finger: 11, Trinket: 12, 'One-Hand': 13, 'Main Hand': 13, 'Off Hand': 13, 'Two-Hand': 13, 'Held In Off-hand': 13,
  Ranged: 14, Thrown: 14, Relic: 14 };
const HAND = { 'Main Hand': 1, 'One-Hand': 2, 'Off Hand': 3, 'Held In Off-hand': 3, 'Two-Hand': 4 };
// the client's item subclasses: weapons (class 2) as wowsims's WeaponType or RangedWeaponType, armor (class 4) as its
// ArmorType, shields, off-hand frills and relics
const WEAPON = { 0: 1, 1: 1, 4: 4, 5: 4, 6: 6, 7: 9, 8: 9, 10: 8, 13: 3, 15: 2 };
const RANGED = { 2: 1, 3: 3, 16: 4, 18: 2, 19: 5 };
const RELIC = { 7: 7, 8: 6, 9: 8 };
const CLASS_ID = { Warrior: 1, Paladin: 2, Hunter: 3, Rogue: 4, Priest: 5, Shaman: 7, Mage: 8, Warlock: 9, Druid: 11 };
const PRIMARY = { Strength: 1, Agility: 1, Stamina: 1, Intellect: 1, Spirit: 1 };
function TooltipEntry(id) {
  const file = path.join(TOOLTIPS, id + '.json');
  if (!fs.existsSync(file)) return undefined;
  const j = JSON.parse(fs.readFileSync(file, 'utf8'));
  const tt = j.tooltip || '';
  const slotM = tt.match(/<table width="100%"><tr><td>([^<]+)<\/td>(?:<th>([\s\S]*?)<\/th>)?<\/tr><\/table>/);
  const t = slotM && SLOT_TYPE[slotM[1].trim()];
  if (!t) return null;
  const slot = slotM[1].trim();
  const sc = tt.match(/<!--scstart(\d+):(\d+)-->/);
  const cls = sc ? +sc[1] : -1, sub = sc ? +sc[2] : -1;
  const e = { t, q: j.quality || 1 };
  const num = re => { const m = tt.match(re); return m ? +m[1] : 0; };
  e.l = num(/<!--ilvl-->(\d+)/);
  e.r = num(/<!--rlvl-->(\d+)/);
  if (!e.r && e.l && e.q >= 2) e.r = Math.max(1, Math.min(60, e.l - 5));
  if (t === 13) {
    e.h = HAND[slot] || 2;
    if (cls === 2) e.w = WEAPON[sub];
    else if (cls === 4) e.w = sub === 6 ? 7 : 5;
  } else if (t === 14) {
    e.rw = cls === 2 ? RANGED[sub] : RELIC[sub];
  } else if (cls === 4 && sub >= 1 && sub <= 4) {
    e.a = sub;
  } else if (t === 4) {
    e.a = 1;
  }
  const classes = [...(tt.match(/Classes:([\s\S]*?)<br/) || ['', ''])[1].matchAll(/>([A-Z][a-z]+)</g)].map(m => CLASS_ID[m[1]]).filter(Boolean);
  if (classes.length) e.c = classes;
  const dps = tt.match(/\(([\d.]+) damage per second\)/);
  if (dps) e.dps = r3(+dps[1]);
  const set = tt.match(/\/item-set=(\d+)/);
  if (set) e.set = +set[1];
  // stats: armor, the "+N Stat" lines, and what the Equip lines give (parse.js)
  const stats = {};
  const add = (k, v) => { if (v) stats[k] = r3((stats[k] || 0) + v); };
  add('Armor', num(/<!--amr-->(\d+)/));
  for (const m of tt.matchAll(/<!--stat\d+-->\+(\d+) (\w+)/g)) if (PRIMARY[m[2]]) add(m[2], +m[1]);
  for (const m of tt.matchAll(/\+(\d+) (Fire|Frost|Nature|Shadow|Arcane) Resistance/g)) add(m[2] + 'Resist', +m[1]);
  for (const m of tt.matchAll(/<span class="q2">Equip: ([\s\S]*?)<\/span>(?=<br>|<!--|<\/td>)/g)) {
    for (const [k, v] of Object.entries(P.Stats(P.Clean(m[1])) || {})) add(k, v);
  }
  if (Object.keys(stats).length) e.s = stats;
  return e;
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

// The crafted gear wowsims has not: from the Wowhead tooltips fetch.js cached (craft-ids.txt)
let crafts = 0, notGear = 0, notCached = 0;
const extraRows = [];
for (const id of extraCrafts) {
  const e = TooltipEntry(id);
  if (e === undefined) { notCached++; continue; }
  if (e === null) { notGear++; continue; }
  const [profession, spell] = CRAFTED.get(id);
  let line = `[${id}]={t=${e.t},q=${e.q},r=${e.r}`;
  for (const k of ['l', 'h', 'w', 'rw', 'a']) if (e[k]) line += `,${k}=${e[k]}`;
  if (e.c) line += `,c={${e.c.join(',')}}`;
  if (e.dps) line += `,dps=${e.dps}`;
  if (e.set) line += `,set=${e.set}`;
  const keys = Object.keys(e.s || {}).sort();
  if (keys.length) line += ',s={' + keys.map(k => `${k}=${e.s[k]}`).join(',') + '}';
  line += `,src={{"c",${profession},${spell}}}`;
  extraRows.push([id, '    ' + line + '},\n']);
  crafts++;
  n++;
}
// (most of those are not gear: potions, bags, kits; fetch them all to be sure none is left out)
if (notCached) console.log(`${notCached} items of craft-ids.txt have no tooltip in the cache: node fetch.js items craft-ids.txt enUS`);
// (every entry in ID order, wowsims's and the crafted ones)
const allRows = [...items.split(/(?<=\n)/).filter(Boolean).map(l => [+l.match(/\[(\d+)\]/)[1], l]), ...extraRows]
  .sort((a, b) => a[0] - b[0]);
items = allRows.map(r => r[1]).join('');

const names = kind => [...used[kind].entries()].sort((a, b) => a[0] - b[0]).map(([id, nm]) => `[${id}]=${q(nm)}`).join(',');
const lua = `-- LibForeverItemData-1.0: the gear that can be had in WoW Forever
-- Generated by tools/forever-data/catalog.js from wowsims/forever's item
-- database (MIT); for the open raids' bosses, LibForeverLoot's dataset (MIT;
-- from the game's tables, EG Link's drops by Efficient Games, CC BY 4.0, and
-- AllTheThings, MIT); for the gear Forever's professions make that wowsims has
-- not, LibForeverProfessions' recipes (MIT) and the items' Wowhead tooltips;
-- build ${loot.build}, on ${today}. Do not edit by hand.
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
console.log(`Catalog.lua: ${n} items (${dated} from raids opening later, ${raidItems} of the ${RAID.size} items ${raids} open raids drop in LibForeverLoot), ${skipped} from closed raids left out; ${crafts} crafted items wowsims has not, from their tooltips (${notGear} of craft-ids.txt not gear)`);
