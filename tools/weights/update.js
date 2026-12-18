#!/usr/bin/env node
// The one way simmed numbers get into the addon (tools/weights/README.md).
//
//   node tools/weights/update.js [result.json ...] [--report report.md] [--date YYYY-MM-DD]
//   node tools/weights/update.js --check
//
// A result is what a sim run printed, of any of the six kinds (told apart by content):
//   * stat weights: sim-weights.json of the GitHub workflow "Sim weights" (tools/simweights);
//   * trinket values: the JSON of simbot's "trinkets" Job on hive;
//   * relic values: the JSON of simbot's "trinkets -kind relic" Job;
//   * set bonus values: the JSON of simbot's "trinkets -kind set" Job;
//   * enchant values: the JSON of simbot's "trinkets -kind enchant" Job;
//   * temporary enchant values (oils, poisons): the JSON of simbot's "trinkets -kind enchantvalue" Job.
// Each one is merged into tools/weights/results/ (stat weights by profile, values by spec: a run of a
// few profiles or specs replaces only those), and the addon's files are written whole from the results:
//   Weights/Profiles_Sim.lua
//   Libs/LibForeverTrinketData-1.0/Data/SimValues.lua
//   Libs/LibForeverTrinketData-1.0/Data/RelicSimValues.lua
//   Libs/LibForeverTrinketData-1.0/Data/SetSimValues.lua
//   Libs/LibForeverTrinketData-1.0/Data/EnchantSimValues.lua (enchant and temporary enchant values)
// Without a result it only writes the files again. --check writes nothing and fails when a file is not
// what the results give (CI: nobody edited a generated file or a result by hand without the other).
// --date: the day of a trinket, relic, set or enchant run, when it is not today. Node.js, no packages.
'use strict';
const fs = require('fs');
const path = require('path');

const ROOT = path.resolve(__dirname, '..', '..');
const RESULTS = path.join(__dirname, 'results');
const FILES = {
  stats: { results: path.join(RESULTS, 'stat-weights.json'), lua: path.join(ROOT, 'Weights', 'Profiles_Sim.lua') },
  trinkets: { results: path.join(RESULTS, 'trinkets.json'), lua: path.join(ROOT, 'Libs', 'LibForeverTrinketData-1.0', 'Data', 'SimValues.lua') },
  relics: { results: path.join(RESULTS, 'relics.json'), lua: path.join(ROOT, 'Libs', 'LibForeverTrinketData-1.0', 'Data', 'RelicSimValues.lua') },
  sets: { results: path.join(RESULTS, 'setbonuses.json'), lua: path.join(ROOT, 'Libs', 'LibForeverTrinketData-1.0', 'Data', 'SetSimValues.lua') },
  enchants: { results: path.join(RESULTS, 'enchants.json'), lua: path.join(ROOT, 'Libs', 'LibForeverTrinketData-1.0', 'Data', 'EnchantSimValues.lua') },
  // written into the enchants' Lua file, beside their procs
  tempEnchants: { results: path.join(RESULTS, 'enchantvalues.json') },
};
// The temporary enchantments of weapons GSI offers (its temp list), for their effect IDs
const ENCHANT_DATA = path.join(ROOT, 'Libs', 'LibForeverItemData-1.0', 'Data', 'Enchants.lua');
const CONFIG = path.join(ROOT, 'tools', 'simweights', 'config.json');
const rel = f => path.relative(ROOT, f).split(path.sep).join('/');

// ------------------------------------------------------------ arguments
const args = process.argv.slice(2);
const flag = n => { const i = args.indexOf(n); if (i < 0) return null; const v = args[i + 1]; args.splice(i, 2); return v; };
const reportOut = flag('--report');
const dateArg = flag('--date');
const check = args.includes('--check');
const inputs = args.filter(a => !a.startsWith('--'));
if (check && inputs.length) { console.error('--check takes no result files'); process.exit(2); }
const today = dateArg || new Date().toISOString().slice(0, 10);

const readJson = f => JSON.parse(fs.readFileSync(f, 'utf8'));
const config = readJson(CONFIG);
const results = {
  stats: fs.existsSync(FILES.stats.results) ? readJson(FILES.stats.results) : { profiles: {} },
  trinkets: fs.existsSync(FILES.trinkets.results) ? readJson(FILES.trinkets.results) : { specs: {} },
  relics: fs.existsSync(FILES.relics.results) ? readJson(FILES.relics.results) : { specs: {} },
  sets: fs.existsSync(FILES.sets.results) ? readJson(FILES.sets.results) : { specs: {} },
  enchants: fs.existsSync(FILES.enchants.results) ? readJson(FILES.enchants.results) : { specs: {} },
  tempEnchants: fs.existsSync(FILES.tempEnchants.results) ? readJson(FILES.tempEnchants.results) : { specs: {} },
};
const fail = msg => { console.error(msg); process.exit(1); };

// ------------------------------------------------------------ taking a run's result
const problems = [];

// sim-weights.json: { wowsims, wowsimsRepo, wowsimsDate, date, run, epCi, profiles: [ { id, name, metric, value, ep, ci, caps, ... } ] }
// wowsimsRepo: the GitHub repository the run's wowsims came from; the healers are simmed on a fork with them
// (Danpiel/forever), and its commits are not in wowsims/forever.
const UPSTREAM = 'wowsims/forever';
const commitUrl = s => `https://github.com/${s.repo || UPSTREAM}/commit/${s.wowsims}`;
function takeStats(sim, file) {
  const source = { wowsims: sim.wowsims || '', wowsimsDate: sim.wowsimsDate || '', date: sim.date || '', run: String(sim.run || ''), epCi: sim.epCi || 0 };
  if (sim.wowsimsRepo && sim.wowsimsRepo !== UPSTREAM) source.repo = sim.wowsimsRepo;
  let n = 0;
  for (const p of sim.profiles) {
    if (p.error || !p.ep) { problems.push(`${file}: ${p.id} failed in the run (${p.error || 'no weights'}): its earlier result is kept`); continue; }
    const kept = {};
    for (const k of ['name', 'metric', 'reference', 'value', 'ep', 'ci', 'caps', 'throughput', 'hitKind', 'iterations', 'setup', 'notes']) if (p[k] !== undefined) kept[k] = p[k];
    kept.source = source;
    results.stats.profiles[p.id] = kept;
    n++;
  }
  console.log(`${file}: stat weights of ${n} profile(s), run ${source.run || '?'}, wowsims ${source.wowsims.slice(0, 7) || '?'}`);
}

// simbot trinkets: [ { spec: { key }, kind: '' | 'relic' | 'enchant', ref, base, iterations, sim: { ref }, items: [ { item, name,
// effect, skip, implemented, model, slot } ] } ]; an enchant's item is its effect ID (an item link's enchant ID)
// A template that sims to almost nothing (warrior_protection: 57 DPS) says nothing about trinkets
const MIN_BASE_DPS = 100;
function takeValues(sims, kind, file) {
  const into = results[kind];
  let specs = 0, n = 0;
  for (const s of sims) {
    if (s.base < MIN_BASE_DPS) { console.log(`${file}: skipped ${s.spec.key}: base ${Math.round(s.base)} DPS`); continue; }
    // A relic or enchant the sim has no code for sims as nothing: GSI reads the relic's tooltip instead, and
    // keeps its own value of the enchant
    const items = s.items.filter(v => !v.skip && ((kind !== 'relics' && kind !== 'enchants') || v.implemented));
    if (!items.length) continue;
    const spec = { ref: s.ref, iterations: s.iterations, source: { date: today }, items: {} };
    // a local build without -ldflags says "dev"
    if (s.sim && s.sim.ref && s.sim.ref !== 'dev') spec.source.wowsims = s.sim.ref.slice(0, 7);
    for (const v of items) {
      const kept = { value: Math.round(v.effect * 10) / 10, name: String(v.name).replace(/\n/g, ' ') };
      // an enchant: the slot it was simmed on, and whether the effect is simbot's model (no wowsims code)
      if (kind === 'enchants') { if (v.slot) kept.slot = v.slot; if (v.model) kept.model = true; }
      spec.items[v.item] = kept;
      n++;
    }
    into.specs[s.spec.key] = spec;
    specs++;
  }
  console.log(`${file}: ${{ relics: 'relic', enchants: 'enchant' }[kind] || 'trinket'} values of ${specs} spec(s), ${n} values`);
}

// simbot trinkets -kind set: [ { spec: { key }, kind: 'set', ref, base, iterations, sim: { ref }, sets: [ { set, name,
// pieces, effect, skip } ] } ]; effect: the bonus whole, its stats included, in points of ref
function takeSets(sims, file) {
  let specs = 0, n = 0;
  for (const s of sims) {
    if (s.base < MIN_BASE_DPS) { console.log(`${file}: skipped ${s.spec.key}: base ${Math.round(s.base)} DPS`); continue; }
    // A bonus the sim saw no change from at all (the same DPS to the last digit: the same fights) is one wowsims has
    // no code for, or one this spec has no use for. Neither is a measurement, so it is left out and GSI keeps its
    // hand-made value or procs for it.
    const values = (s.sets || []).filter(v => !v.skip && v.dps !== v.stats);
    if (!values.length) continue;
    const spec = { ref: s.ref, iterations: s.iterations, source: { date: today }, sets: {} };
    if (s.sim && s.sim.ref && s.sim.ref !== 'dev') spec.source.wowsims = s.sim.ref.slice(0, 7);
    for (const v of values) {
      const set = spec.sets[v.set] || (spec.sets[v.set] = { name: String(v.name).replace(/\n/g, ' '), bonuses: {} });
      set.bonuses[v.pieces] = Math.round(v.effect * 10) / 10;
      n++;
    }
    results.sets.specs[s.spec.key] = spec;
    specs++;
  }
  console.log(`${file}: set bonus values of ${specs} spec(s), ${n} values`);
}

// The temporary enchantments of weapons in LibForeverItemData's Data/Enchants.lua (its temp list, text in a long
// string): the item that puts each on -> its effect ID, the ID GSI scores it by (EnchantAdvisor's temporary rows)
let tempByItem = null;
function tempEnchantIDs() {
  if (tempByItem) return tempByItem;
  const text = fs.existsSync(ENCHANT_DATA) ? fs.readFileSync(ENCHANT_DATA, 'utf8') : '';
  const at = text.search(/^ *temp = \{$/m);
  if (at < 0) fail(`${rel(ENCHANT_DATA)} has no temp list: GSI offers no temporary enchantment to put the values on`);
  const end = text.indexOf('\n  },', at);
  tempByItem = new Map();
  for (const m of text.slice(at, end < 0 ? undefined : end).matchAll(/\{e=(\d+),n="(?:[^"\\]|\\.)*",item=(\d+)[,}]/g)) {
    tempByItem.set(Number(m[2]), Number(m[1]));
  }
  return tempByItem;
}

// simbot trinkets -kind enchantvalue: as -kind enchant, plus imbues: [ { item, name, effect, skip, implemented, slot } ],
// the temporary enchantments of weapons (stones, oils, poisons ...) by the item that puts each on. Effect: the
// enchantment whole against the hand without one of its kind, in points of ref; the run's items (the permanent
// enchantments whole, their stats included) are not taken, GSI scores those by their stats and -kind enchant's procs.
// Only the imbues the sim has code for count: one of stats alone (Wizard Oil) GSI scores by its stats, which come
// with nothing beside them that the sim would add. Each hand's values apart: a dual wielder's off hand is simmed with
// the main hand's template enchantment left on, as the main hand is with the off hand's, and a rogue's poisons are
// worth very different amounts on the two (Deadly Poison V 63.8 attack power on the main hand, 334.5 on the off
// hand). The main hand's go in items, the off hand's in offHand. The values go in by the effect ID of the item's
// enchantment, as GSI scores it.
const HANDS = { 'main hand': 'items', 'off hand': 'offHand' };
function takeTempEnchants(sims, file) {
  const ids = tempEnchantIDs();
  let specs = 0, n = 0, off = 0;
  for (const s of sims) {
    if (s.base < MIN_BASE_DPS) { console.log(`${file}: skipped ${s.spec.key}: base ${Math.round(s.base)} DPS`); continue; }
    const imbues = (s.imbues || []).filter(v => v.implemented && !v.skip && HANDS[v.slot]);
    if (!imbues.some(v => v.slot === 'main hand')) continue;
    const spec = { ref: s.ref, iterations: s.iterations, source: { date: today }, items: {} };
    if (s.sim && s.sim.ref && s.sim.ref !== 'dev') spec.source.wowsims = s.sim.ref.slice(0, 7);
    for (const v of imbues) {
      const name = String(v.name).replace(/\n/g, ' ');
      const e = ids.get(Number(v.item));
      if (!e) fail(`${file}: ${s.spec.key}: ${name} (item ${v.item}) is not in the temp list of ${rel(ENCHANT_DATA)}`);
      const list = spec[HANDS[v.slot]] || (spec[HANDS[v.slot]] = {});
      if (list[e]) fail(`${file}: ${s.spec.key}: ${name} and ${list[e].name} put on the same enchantment ${e} (${v.slot})`);
      list[e] = { value: Math.round(v.effect * 10) / 10, name, item: Number(v.item), slot: v.slot };
      n++;
      if (v.slot === 'off hand') off++;
    }
    results.tempEnchants.specs[s.spec.key] = spec;
    specs++;
  }
  console.log(`${file}: temporary enchant values of ${specs} spec(s), ${n} values (${off} of them off hand)`);
}

for (const file of inputs) {
  const j = readJson(file);
  if (j && Array.isArray(j.profiles)) takeStats(j, file);
  else if (Array.isArray(j) && j.length && j[0].spec) {
    const kinds = new Set(j.map(s => s.kind || ''));
    if (kinds.size > 1) { console.error(`${file}: sweeps of several kinds in one file (${[...kinds].join(', ')})`); process.exit(1); }
    const kind = [...kinds][0];
    if (kind === 'set') takeSets(j, file);
    else if (kind === 'enchantvalue' && Array.isArray(j[0].imbues)) takeTempEnchants(j, file);
    else if ((kind === '' || kind === 'relic' || kind === 'enchant') && Array.isArray(j[0].items)) {
      takeValues(j, { relic: 'relics', enchant: 'enchants' }[kind] || 'trinkets', file);
    }
    else { console.error(`${file}: a simbot sweep of a kind this tool does not know: "${kind}"`); process.exit(1); }
  } else { console.error(`${file}: not a sim result this tool knows (sim-weights.json, simbot trinkets JSON)`); process.exit(1); }
}

// ------------------------------------------------------------ Weights/Profiles_Sim.lua
// Stats a profile keeps hand-made: config.json's "handMade", with its "why"; a healer's AoE profile ("also"), which
// takes the healer's weights, keeps the same ones
const handMade = {};
for (const p of config.profiles || []) {
  if ((p.handMade || []).length) for (const id of [p.id, ...(p.also || [])]) handMade[id] = { stats: new Set(p.handMade), why: p.why || '' };
}
const kept = (id, k) => !!(handMade[id] && handMade[id].stats.has(k));

// A healer's share of its sim with mana to spare (config.json "throughput"); its AoE profile ("also") takes the same
const throughputShare = {};
for (const p of config.profiles || []) if (p.throughput > 0) for (const id of [p.id, ...(p.also || [])]) throughputShare[id] = p.throughput;
// The share a profile's weights take from its sim with mana to spare: 0 without one in its result (a run from
// before that sim, or a profile without a share)
const shareOf = (id, p) => (p.throughput && p.throughput.ep && throughputShare[id]) || 0;
// A profile's EP and their ±. A healer's sim paces its mana and spends all of it, so its weights value what adds
// mana (Intellect, Spirit, MP5) and next to nothing what only casts sooner (haste); its sim with mana to spare
// values only what makes heals bigger or sooner. Its weights mix the two by its share. Both count against healing
// power (1.00), which makes every heal bigger by about the same part in both sims, so the mix weighs each stat by
// what it adds to the healing in each. The ± of the mix: the two sims' as independent.
function epOf(id, p) {
  const s = shareOf(id, p);
  if (!s) return p.ep || {};
  const m = p.ep || {}, t = p.throughput.ep, out = {};
  for (const k of new Set([...Object.keys(m), ...Object.keys(t)])) out[k] = Math.round(((1 - s) * (m[k] || 0) + s * (t[k] || 0)) * 100) / 100;
  return out;
}
function ciOf(id, p) {
  const s = shareOf(id, p);
  if (!s) return p.ci || {};
  const m = p.ci || {}, t = p.throughput.ci || {}, out = {};
  for (const k of new Set([...Object.keys(m), ...Object.keys(t)])) out[k] = Math.round(Math.hypot((1 - s) * (m[k] || 0), s * (t[k] || 0)) * 100) / 100;
  return out;
}

const SKIP = new Set(['Stamina', 'Armor', 'Defense', 'Dodge', 'Parry', 'Block', 'BlockValue', 'FlatWeaponDamage']);
const ORDER = ['Strength', 'Agility', 'Intellect', 'Spirit', 'AttackPower', 'RangedAttackPower', 'SpellPower', 'HealingPower',
  'ArcaneSpellPower', 'FireSpellPower', 'FrostSpellPower', 'HolySpellPower', 'NatureSpellPower', 'ShadowSpellPower', 'Hit', 'Crit',
  'Haste', 'AvoidanceReduction', 'ArmorPenetration', 'SpellPenetration', 'MP5', 'Mana', 'WeaponDamage', 'WeaponDamageOH',
  'RangedDPS', 'WeaponSkill'];
const num = v => (Math.round(v * 100) / 100).toFixed(2);
const pct = v => (Math.round(v * 10) / 10).toFixed(1);
// rating per GSI unit (per 1%): each ± is shown per rating point, like the sim's target (epCi)
const PER_UNIT = { Hit: 10, Crit: 14, Haste: 10, AvoidanceReduction: 10, Dodge: 12, Parry: 15, Block: 5 };
const perPoint = (k, v) => v / (PER_UNIT[k] || 1);

// A stat the sim reads below 0 (Shadow's haste: the rotation's fixed timings lose a little with it) counts 0: a
// player adapts the rotation, and an item should not score lower for having it.
const floor0 = v => Math.max(v, 0);
// The weights, without the capped stats measured at points: ApplySimWeights sets those from the points.
function weightsOf(id, p) {
  const w = {};
  for (const [k, v] of Object.entries(epOf(id, p))) if (!SKIP.has(k) && !(p.caps && p.caps[k]) && !kept(id, k)) w[k] = floor0(v);
  // GSI's rule for damage specs: healing counts a third of spell damage
  if (typeof w.SpellPower === 'number') w.HealingPower = Math.round(w.SpellPower / 3 * 100) / 100;
  return w;
}
function floored(id, p) {
  const out = [];
  for (const [k, v] of Object.entries(epOf(id, p))) if (!SKIP.has(k) && v < 0 && !(p.caps && p.caps[k]) && !kept(id, k)) out.push(`${k} ${num(v)}`);
  for (const [k, pts] of Object.entries(p.caps || {})) if (!kept(id, k)) for (const x of pts) if (x.w < 0) out.push(`${k} at ${pct(x.pct)}% ${num(x.w)}`);
  return out;
}
// every ± of a profile per rating point: the EP's and the cap points'
function intervals(id, p) {
  const out = [];
  for (const [k, v] of Object.entries(ciOf(id, p))) if (!SKIP.has(k)) out.push([k, perPoint(k, v)]);
  for (const [k, pts] of Object.entries(p.caps || {})) for (const x of pts) if (x.run !== 'set') out.push([`${k} at ${pct(x.pct)}%`, perPoint(k, x.ci)]);
  return out.sort((a, b) => b[1] - a[1]);
}

// The profiles in config.json's order (the order of a full run), each followed by the profiles that take its
// weights ("also"); one config.json no longer has comes last
let ordered = null;
const configIds = () => (config.profiles || []).flatMap(p => [p.id, ...(p.also || [])]);
function orderedProfiles() {
  if (ordered) return ordered;
  const have = results.stats.profiles;
  const ids = configIds().filter(id => have[id]);
  for (const id of Object.keys(have).sort()) {
    if (!ids.includes(id)) { ids.push(id); problems.push(`${id} is in the results but not in tools/simweights/config.json`); }
  }
  ordered = ids.map(id => [id, have[id]]);
  return ordered;
}
const sourceKey = s => [s.run, s.wowsims, s.date].join('|');
// The run most profiles come from (the newest of equals): the file's meta. Others carry their own.
function mainSource(list) {
  const count = new Map();
  for (const [, p] of list) {
    const k = sourceKey(p.source);
    const e = count.get(k) || { n: 0, source: p.source };
    e.n++;
    count.set(k, e);
  }
  return [...count.values()].sort((a, b) => b.n - a.n || String(b.source.date).localeCompare(String(a.source.date)))[0];
}
const luaMeta = s => `{ wowsims = "${s.wowsims}", wowsimsDate = "${s.wowsimsDate}", date = "${s.date}", run = "${s.run}", epCi = ${s.epCi || 0} }`;

function buildProfilesSim() {
  const list = orderedProfiles();
  const main = list.length ? mainSource(list).source : { wowsims: '', wowsimsDate: '', date: '', run: '', epCi: 0 };
  let lua = `-- ============================================================
-- GearSetImprover - Profiles_Sim.lua (WoW Forever)
-- The stat weights wowsims/forever sims for each damage profile, each AoE profile with a
-- rotation, each tank's threat profile and each healer. Generated by tools/weights/update.js from
-- tools/weights/results/stat-weights.json (tools/weights/README.md); do not edit by hand.
-- Profiles_Core.lua's ApplySimWeights puts them over the hand-made profiles at load; hit and
-- expertise come as points { total %, weight }, which it places on the profile's caps.
-- meta is the sim run most profiles come from; a profile from another run carries its own.
-- ============================================================

GSI_Config = GSI_Config or {}
GSI_Config.SimWeights = {
    meta = ${luaMeta(main)},
    profiles = {
`;
  for (const [id, p] of list) {
    const w = weightsOf(id, p);
    const keys = Object.keys(w).sort((a, b) => (ORDER.indexOf(a) + 1 || 99) - (ORDER.indexOf(b) + 1 || 99) || a.localeCompare(b));
    const own = sourceKey(p.source) !== sourceKey(main);
    const share = shareOf(id, p);
    const spare = share ? `, ${num(p.throughput.value)} with mana to spare (${Math.round(share * 100)}% of the weights)` : '';
    lua += `        ["${id}"] = { -- ${p.name}: ${p.metric.toUpperCase()} ${num(p.value)}${spare}${own ? ` (run ${p.source.run}, wowsims ${p.source.wowsims.slice(0, 7)})` : ''}\n`;
    if (own) lua += `            meta = ${luaMeta(p.source)},\n`;
    lua += `            weights = { ${keys.map(k => `${k} = ${num(w[k])}`).join(', ')} },\n`;
    const caps = Object.entries(p.caps || {}).filter(([k]) => !kept(id, k));
    if (caps.length) {
      lua += `            spellHit = ${p.hitKind === 'spell'},\n`;
      lua += `            points = { ${caps.map(([k, pts]) => `${k} = { ${pts.map(x => `{ ${pct(x.pct)}, ${num(floor0(x.w))} }`).join(', ')} }`).join(', ')} },\n`;
    }
    lua += '        },\n';
  }
  lua += `    },
}
if GSI_Config.ApplySimWeights then GSI_Config:ApplySimWeights(GSI_Config.SimWeights) end
`;
  return lua;
}

// ------------------------------------------------------------ SimValues.lua, RelicSimValues.lua, EnchantSimValues.lua
const ENCHANT_HEADER = `-- LibForeverTrinketData-1.0: enchant effect values simmed with wowsims
-- Generated by tools/weights/update.js from tools/weights/results/enchants.json
-- and enchantvalues.json (simbot's "trinkets -kind enchant" and "-kind
-- enchantvalue" runs; tools/weights/README.md). Do not edit by hand.
-- specs[wowsims spec] = { ref = stat the values count in, iterations,
--   items = { [enchant effect ID] = procs' DPS in points of ref },
--   offHand = { [enchant effect ID] = the same on the off hand } or nil }
-- Each value: the spec's template gear with the enchant on the item of its
-- slot (a weapon's on the main hand), against that item bare with only the
-- enchant's own stats, the same fights for both. Only the enchants the sim
-- has code for (or simbot's model of: Grand Crusader, Grand Inquisitor), on
-- a template item that takes them. The temporary enchants of weapons
-- (oils, poisons; marked temporary) have no stats of their own: each is the
-- enchant on the main hand against that hand without one of its kind, the
-- off hand's as the template has it. Where the template has an off-hand
-- weapon they are in offHand too: the enchant on the off hand against that
-- hand without one of its kind, the main hand's as the template has it.
local lib = LibStub and LibStub("LibForeverTrinketData-1.0", true)
if not lib then return end
lib.EnchantSimValues = {
`;
// The enchant sweep's procs and the temporary enchants' values as one list by spec and effect ID, the temporary
// enchants' off-hand values in a second (offHand). The two kinds' effect IDs are apart in the game, so an ID in both is
// an error, as is a spec whose two runs count in two stats. A temporary enchant's value is kept under the effect ID
// its item puts on now (Enchants.lua's temp list).
function enchantSpecs() {
  const out = {};
  for (const [key, s] of Object.entries(results.enchants.specs)) out[key] = { ...s, items: { ...s.items } };
  const temps = Object.entries(results.tempEnchants.specs);
  const ids = temps.length ? tempEnchantIDs() : null;
  for (const [key, t] of temps) {
    const s = out[key] || (out[key] = { ref: t.ref, iterations: t.iterations, source: t.source, items: {} });
    if (s.ref !== t.ref) fail(`${key}: enchant values in ${s.ref}, temporary enchant values in ${t.ref}`);
    for (const list of Object.values(HANDS)) {
      for (const [id, v] of Object.entries(t[list] || {})) {
        if (ids.get(v.item) !== Number(id)) {
          fail(`${rel(FILES.tempEnchants.results)}: ${key}: ${v.name} (item ${v.item}) puts on enchantment ${ids.get(v.item)} in ${rel(ENCHANT_DATA)}, not ${id}`);
        }
        const perm = s.items[id];
        if (perm && !perm.temp) fail(`${key}: enchantment ${id} is both ${perm.name} and the temporary ${v.name}`);
        const into = s[list] || (s[list] = {});
        into[id] = { ...v, temp: true, iterations: t.iterations };
      }
    }
  }
  return out;
}
function buildValues(kind) {
  const relics = kind === 'relics';
  const all = kind === 'enchants' ? enchantSpecs() : results[kind].specs;
  const specs = Object.keys(all).sort().map(k => [k, all[k]]);
  // the newest run among the specs (for enchants, the temporary enchants' runs too): the file's wowsims and date
  const runs = specs.map(([, s]) => s.source || {});
  if (kind === 'enchants') for (const t of Object.values(results.tempEnchants.specs)) runs.push(t.source || {});
  const newest = runs.sort((a, b) => String(b.date || '').localeCompare(String(a.date || '')))[0] || {};
  let lua = kind === 'enchants' ? ENCHANT_HEADER : relics ? `-- LibForeverTrinketData-1.0: relic effect values simmed with wowsims
-- Generated by tools/weights/update.js from tools/weights/results/relics.json
-- (simbot's "trinkets -kind relic" runs; tools/weights/README.md). Do not edit by hand.
-- specs[wowsims spec] = { ref = stat the values count in, iterations,
--   items = { [itemID] = Equip effects' DPS in points of ref } }
-- Each value: the spec's template gear with the relic in the ranged slot,
-- against only the relic's own stats, the same fights for both. Librams,
-- idols and totems: only the specs of their class, and only those whose
-- effects the sim has code for.
local lib = LibStub and LibStub("LibForeverTrinketData-1.0", true)
if not lib then return end
lib.RelicSimValues = {
` : `-- LibForeverTrinketData-1.0: trinket effect values simmed with wowsims
-- Generated by tools/weights/update.js from tools/weights/results/trinkets.json
-- (simbot's "trinkets" runs; tools/weights/README.md). Do not edit by hand.
-- specs[wowsims spec] = { ref = stat the values count in, iterations,
--   items = { [itemID] = Use/proc effects' DPS in points of ref } }
-- Each value: the spec's template gear, the other trinket slot empty, the
-- trinket against only its own stats, the same fights for both.
local lib = LibStub and LibStub("LibForeverTrinketData-1.0", true)
if not lib then return end
lib.SimValues = {
`;
  if (newest.wowsims) lua += `    wowsims = "${newest.wowsims}",\n`;
  lua += `    date = "${newest.date || ''}",\n    specs = {\n`;
  for (const [key, s] of specs) {
    lua += `        ${key} = { ref = "${s.ref}", iterations = ${s.iterations}, items = {\n`;
    // the temporary enchants after the others, each with its run's iterations where they are not the spec's; their
    // off-hand values (enchants only) in a list of their own after them
    const write = list => {
      const order = id => (list[id].temp ? 1 : 0);
      for (const id of Object.keys(list).map(Number).sort((a, b) => order(a) - order(b) || a - b)) {
        const v = list[id];
        const note = v.temp ? ` (temporary${v.iterations !== s.iterations ? `, ${v.iterations} iterations` : ''})` : '';
        lua += `            [${id}] = ${v.value}, -- ${v.name}${note}\n`;
      }
    };
    write(s.items);
    if (s.offHand && Object.keys(s.offHand).length) {
      lua += '        }, offHand = {\n';
      write(s.offHand);
    }
    lua += '        } },\n';
  }
  lua += '    },\n}\n';
  return lua;
}

// ------------------------------------------------------------ SetSimValues.lua
function buildSetValues() {
  const specs = Object.keys(results.sets.specs).sort().map(k => [k, results.sets.specs[k]]);
  const newest = specs.map(([, s]) => s.source || {}).sort((a, b) => String(b.date || '').localeCompare(String(a.date || '')))[0] || {};
  let lua = `-- LibForeverTrinketData-1.0: set bonus values simmed with wowsims
-- Generated by tools/weights/update.js from tools/weights/results/setbonuses.json
-- (simbot's "trinkets -kind set" runs; tools/weights/README.md). Do not edit by hand.
-- specs[wowsims spec] = { ref = stat the values count in, iterations,
--   sets = { [item set ID] = { [pieces] = the bonus's DPS in points of ref } } }
-- Each value: the spec's template gear with the bonus's pieces on, against
-- the same with the last of them taken off and its own stats added instead,
-- the same fights for both: the bonus whole, its stats included. Only the
-- sets wowsims has code for whose pieces WoW Forever has, and only bonuses
-- that changed the spec's DPS at all.
local lib = LibStub and LibStub("LibForeverTrinketData-1.0", true)
if not lib then return end
lib.SetSimValues = {
`;
  if (newest.wowsims) lua += `    wowsims = "${newest.wowsims}",\n`;
  lua += `    date = "${newest.date || ''}",\n    specs = {\n`;
  for (const [key, s] of specs) {
    lua += `        ${key} = { ref = "${s.ref}", iterations = ${s.iterations}, sets = {\n`;
    for (const id of Object.keys(s.sets).map(Number).sort((a, b) => a - b)) {
      const set = s.sets[id];
      const bonuses = Object.keys(set.bonuses).map(Number).sort((a, b) => a - b).map(p => `[${p}] = ${set.bonuses[p]}`).join(', ');
      lua += `            [${id}] = { ${bonuses} }, -- ${set.name}\n`;
    }
    lua += '        } },\n';
  }
  lua += '    },\n}\n';
  return lua;
}

// ------------------------------------------------------------ report (stat weights)
function buildReport() {
  const list = orderedProfiles();
  const main = list.length ? mainSource(list).source : null;
  if (!main) return '## Sim weights\n\nNo results.\n';
  const epCi = main.epCi;
  let md = `## Sim weights\n\n${main.repo || UPSTREAM} [${main.wowsims.slice(0, 7)}](${commitUrl(main)}) (${main.wowsimsDate}), ${main.date}`;
  md += `, EP to ±${epCi} per rating point at 90%. Weights in GSI units (rating stats per 1%, weapon DPS per point), against the profile's 1.00 stat.`;
  md += ' Hit and expertise: the weight of the next points at each total % on the character sheet (without the set\'s rating, at the set, above it); the addon places these on the profile\'s caps.\n\n';
  md += '| Profile | Metric | Hit: % → weight | Crit | Haste | Expertise: % → weight | Weapon DPS | Off hand | Ranged | Weapon skill | Largest ± per point | Iterations | Run |\n';
  md += '|---|---|---|---|---|---|---|---|---|---|---|---|---|\n';
  const over = [], low = [];
  const runOf = p => `${p.source.run} (${p.source.repo ? p.source.repo + ' ' : ''}${p.source.wowsims.slice(0, 7)})`;
  const healers = [], unmixed = [];
  for (const [id, p] of list) {
    const e = p.ep;
    const f = k => (typeof e[k] === 'number' ? num(e[k]) : '');
    const capped = k => kept(id, k) ? `hand-made${typeof e[k] === 'number' ? ` (sim ${num(e[k])})` : ''}`
      : (p.caps && p.caps[k]) ? p.caps[k].map(x => `${pct(x.pct)}%: ${num(x.w)}`).join('<br>') : f(k);
    const iv = intervals(id, p);
    const worst = iv.length ? iv[0] : ['', 0];
    if (worst[1] > (p.source.epCi || epCi) + 1e-9) over.push(`\`${id}\` ${worst[0]} ±${num(worst[1])}`);
    const fl = floored(id, p);
    if (fl.length) low.push(`\`${id}\` ${fl.join(', ')}`);
    if (p.metric === 'hps') {
      // with a sim with mana to spare: the mix, then (mana-paced / with mana to spare)
      const s = shareOf(id, p), mix = epOf(id, p), t = s ? p.throughput : null;
      const h = k => (typeof e[k] !== 'number' ? '' : s ? `${num(mix[k])} (${f(k)} / ${num(t.ep[k] || 0)})` : f(k));
      if (!s && throughputShare[id]) unmixed.push(`\`${id}\``);
      healers.push(`| ${p.name} (\`${id}\`) | ${num(p.value)}${s ? ` / ${num(t.value)}` : ''} | ${(p.setup || {}).duration || ''} s | ${s ? `${Math.round(s * 100)}%` : ''} | ${h('Intellect')} | ${h('Spirit')} | ${h('MP5')} | ${h('Crit')} | ${h('Haste')} | ${num(worst[1])} ${worst[0]} | ${s ? Math.max(p.iterations, t.iterations) : p.iterations} | ${runOf(p)} |\n`);
      continue;
    }
    md += `| ${p.name} (\`${id}\`) | ${p.metric.toUpperCase()} ${num(p.value)} | ${capped('Hit')} | ${f('Crit')} | ${f('Haste')} | ${capped('AvoidanceReduction')} | ${f('WeaponDamage')} | ${f('WeaponDamageOH')} | ${f('RangedDPS')} | ${f('WeaponSkill')} | ${num(worst[1])} ${worst[0]} | ${p.iterations} | ${runOf(p)} |\n`;
  }
  if (healers.length) {
    md += '\nHealers, against healing power (1.00): HPS of the mana-paced raid healing sim and, after the slash, of the same sim with mana to spare.';
    md += ' The weights mix the two by the share of the sim with mana to spare; each shows the mix, then (mana-paced / with mana to spare).\n\n';
    md += '| Profile | HPS | Fight | Mana to spare | Intellect | Spirit | MP5 | Crit | Haste | Largest ± per point | Iterations | Run |\n';
    md += '|---|---|---|---|---|---|---|---|---|---|---|---|\n';
    md += healers.join('');
    if (unmixed.length) md += `\nWith a share of the sim with mana to spare in config.json but none in their result (a run from before it), so the mana-paced weights alone: ${unmixed.join(', ')}.\n`;
  }
  md += `\nOver the ± target (the run reached its iteration ceiling, or wowsims's three top-up passes, first): ${over.length ? over.join('; ') : 'none'}.\n`;
  md += `\nRead below 0 and put into the addon as 0: ${low.length ? low.join('; ') : 'none'}.\n`;
  const keptList = Object.entries(handMade).map(([id, h]) => `\`${id}\` ${[...h.stats].join(', ')}`);
  md += `\nKept hand-made (config.json \`handMade\`): ${keptList.length ? keptList.join('; ') : 'none'}.`;
  const whys = [...new Set(Object.values(handMade).map(h => h.why).filter(Boolean))];
  md += whys.length ? ` Why: ${whys.join(' / ')}.\n` : '\n';
  const simmed = new Set(list.map(([id]) => id));
  const missing = configIds().filter(id => !simmed.has(id));
  md += `\nIn config.json without a result: ${missing.length ? missing.map(id => '`' + id + '`').join(', ') : 'none'}.\n`;
  md += '\n<details><summary>Setups</summary>\n\n| Profile | Race | Talents | Rotation | Files | Targets | Notes |\n|---|---|---|---|---|---|---|\n';
  for (const [id, p] of list) {
    const s = p.setup || {};
    md += `| \`${id}\` | ${(s.race || '').replace('Race', '')} | \`${s.talents || ''}\` | ${(s.rotation || '').replace(/\|/g, '/')} | ${(s.files || []).map(x => '`' + x + '`').join('<br>')} | ${s.targets || ''} | ${(p.notes || []).join('<br>').replace(/\|/g, '/')} |\n`;
  }
  md += '\n</details>\n';
  return md;
}

// ------------------------------------------------------------ writing, or checking
// The results as JSON a diff can be read in: a profile's field, or an item's value, per line; profiles in
// config.json's order, specs by name, items by ID
const one = v => JSON.stringify(v);
const block = (entries, indent) => entries.map(([k, v]) => `${indent}${one(k)}: ${v}`).join(',\n');
function statsJson() {
  const profiles = orderedProfiles().map(([id, p]) =>
    [id, `{\n${block(Object.entries(p).map(([k, v]) => [k, one(v)]), '   ')}\n  }`]);
  return `{\n "profiles": {\n${block(profiles, '  ')}\n }\n}\n`;
}
// lists: the fields of a spec with its values by ID ("items", or "sets" for set bonuses; "items" and "offHand" for
// the temporary enchants), each written a value per line after the spec's other fields, where the spec has it
function valuesJson(kind, lists = ['items']) {
  const specs = Object.keys(results[kind].specs).sort().map(key => {
    const spec = results[kind].specs[key];
    const head = Object.entries(spec).filter(([k]) => !lists.includes(k));
    const fields = head.map(([k, v]) => [k, one(v)]);
    for (const list of lists) {
      const items = spec[list];
      if (!items) continue;
      const rows = Object.keys(items).map(Number).sort((a, b) => a - b).map(id => [String(id), one(items[id])]);
      fields.push([list, `{\n${block(rows, '    ')}\n   }`]);
    }
    return [key, `{\n${block(fields, '   ')}\n  }`];
  });
  return `{\n "specs": {\n${block(specs, '  ')}\n }\n}\n`;
}
const outputs = [
  [FILES.stats.results, statsJson()],
  [FILES.trinkets.results, valuesJson('trinkets')],
  [FILES.relics.results, valuesJson('relics')],
  [FILES.sets.results, valuesJson('sets', ['sets'])],
  [FILES.enchants.results, valuesJson('enchants')],
  [FILES.tempEnchants.results, valuesJson('tempEnchants', Object.values(HANDS))],
  [FILES.stats.lua, buildProfilesSim()],
  [FILES.trinkets.lua, buildValues('trinkets')],
  [FILES.relics.lua, buildValues('relics')],
  [FILES.sets.lua, buildSetValues()],
  [FILES.enchants.lua, buildValues('enchants')],
];

if (check) {
  let stale = 0;
  for (const [file, text] of outputs) {
    const have = fs.existsSync(file) ? fs.readFileSync(file, 'utf8').replace(/\r\n/g, '\n') : null;
    if (have !== text) { console.error(`${rel(file)} is not what tools/weights/results give: run "node tools/weights/update.js" and commit its files together`); stale++; }
  }
  for (const p of problems) console.error(p);
  if (stale || problems.length) process.exit(1);
  console.log(`weights: ${Object.keys(results.stats.profiles).length} simmed profiles, ${Object.keys(results.trinkets.specs).length} specs of trinket values, ${Object.keys(results.relics.specs).length} of relic values, ${Object.keys(results.sets.specs).length} of set bonus values, ${Object.keys(results.enchants.specs).length} of enchant values, ${Object.keys(results.tempEnchants.specs).length} of temporary enchant values; the addon's files match the results`);
  process.exit(0);
}

fs.mkdirSync(RESULTS, { recursive: true });
for (const [file, text] of outputs) {
  const have = fs.existsSync(file) ? fs.readFileSync(file, 'utf8') : null;
  if (have === text) continue;
  fs.writeFileSync(file, text);
  console.log(`wrote ${rel(file)}`);
}
if (reportOut) {
  fs.writeFileSync(reportOut, buildReport());
  console.log(`wrote ${reportOut}`);
}
for (const p of problems) console.error(p);
if (problems.length) process.exit(1);
