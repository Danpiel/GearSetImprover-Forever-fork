#!/usr/bin/env node
// Builds Libs/LibForeverItemData-1.0/Data/BiS.lua: per spec and slot, the WoW Forever pre-raid Best in Slot list of
// wowtbc.gg (wowtbc.gg/warcraftforever/bis-list/<spec>-<class>/), best first, with the site's "estimated value vs
// BiS" of each alternative. The Recommendations tab ranks every slot's items by it.
//   node bislist.js            pages cached in cache/wowtbc/ are not fetched again
//   node bislist.js --refresh  fetch every page again
//
// Why wowtbc.gg: of the 15 Forever BiS sources compared on 2 December 2026 (BiS sets simmed in wowsims with the
// same talents, enchants and buffs), it is the one with every spec, about ten ranked alternatives per slot with a
// value against the BiS, and sets close to the best (96.6% of the best clean set's DPS on average, 94.7% at worst).
// Its healer lists are not simmed (the site's own "simmed" flag).
'use strict';
const fs = require('fs');
const path = require('path');

const OUT = path.join(__dirname, '..', '..', 'Libs', 'LibForeverItemData-1.0', 'Data', 'BiS.lua');
const CACHE = path.join(__dirname, 'cache', 'wowtbc');
const BASE = 'https://wowtbc.gg/page-data/warcraftforever/bis-list/';
const DELAY_MS = 1000;

// GSI's guide key -> the site's page
const PAGES = {
  'warrior/arms': 'arms-warrior', 'warrior/fury': 'fury-warrior', 'warrior/protection': 'protection-warrior',
  'paladin/holy': 'holy-paladin', 'paladin/protection': 'protection-paladin', 'paladin/retribution': 'retribution-paladin',
  'hunter/beast-mastery': 'beast-mastery-hunter', 'hunter/marksmanship': 'marksmanship-hunter', 'hunter/survival': 'survival-hunter',
  'rogue/assassination': 'assassination-rogue', 'rogue/combat': 'combat-rogue', 'rogue/subtlety': 'subtlety-rogue',
  'priest/discipline': 'discipline-priest', 'priest/holy': 'holy-priest', 'priest/shadow': 'shadow-priest',
  'shaman/elemental': 'elemental-shaman', 'shaman/enhancement': 'enhancement-shaman', 'shaman/restoration': 'restoration-shaman',
  'mage/arcane': 'arcane-mage', 'mage/fire': 'fire-mage', 'mage/frost': 'frost-mage',
  'warlock/affliction': 'affliction-warlock', 'warlock/demonology': 'demonology-warlock', 'warlock/destruction': 'destruction-warlock',
  'druid/balance': 'balance-druid', 'druid/feral-dps': 'feral-dps-druid', 'druid/feral-tank': 'feral-tank-druid', 'druid/restoration': 'restoration-druid',
};
// the site's slots -> the lists' slots (both rings and both trinkets in one list each; two-handers with main hands)
const SLOTS = {
  head: 'head', neck: 'neck', shoulder: 'shoulders', back: 'back', chest: 'chest', wrist: 'wrists', hands: 'hands',
  waist: 'waist', legs: 'legs', feet: 'feet', 'finger 1': 'finger', 'finger 2': 'finger', 'trinket 1': 'trinket',
  'trinket 2': 'trinket', weapon: 'mainhand', 'off hand': 'offhand', ranged: 'ranged',
};
const ORDER = ['head', 'neck', 'shoulders', 'back', 'chest', 'wrists', 'hands', 'waist', 'legs', 'feet', 'finger', 'trinket', 'mainhand', 'offhand', 'ranged'];

// an alternative's tier from its value against the BiS: 1 as good, 2 within 1%, 3 within 2.5%, 4 further behind or
// no value (the healer lists, which the site did not sim, give none: their alternatives are options in its order)
function Tier(delta) {
  if (delta === undefined || delta === null) return 4;
  if (delta >= 0) return 1;
  if (delta >= -1) return 2;
  if (delta >= -2.5) return 3;
  return 4;
}

const sleep = ms => new Promise(r => setTimeout(r, ms));

async function Get(url) {
  for (let attempt = 1; attempt <= 4; attempt++) {
    try {
      const r = await fetch(url, { headers: { 'User-Agent': 'Mozilla/5.0' } });
      if (r.status === 404) return null;
      if (r.ok) return await r.text();
    } catch (e) { /* network: retry */ }
    await sleep(5000 * attempt);
  }
  return undefined;
}

// a spec's lists: slot -> [ { id, tier, pct } ], the site's BiS picks first (in its order), then the alternatives
// best first; an item in both ring or trinket rows keeps its better place
function Lists(gear) {
  const out = {};
  for (const [siteSlot, rows] of Object.entries(gear || {})) {
    const slot = SLOTS[siteSlot];
    if (!slot || !Array.isArray(rows)) continue;
    const l = out[slot] = out[slot] || { picks: [], alts: new Map() };
    for (const r of rows) {
      const id = Number(r.id);
      if (!id) continue;
      if (!r.alternative) { if (!l.picks.includes(id)) l.picks.push(id); continue; }
      const d = typeof r.delta === 'number' ? r.delta : null;
      if (!l.alts.has(id) || (d !== null && d > l.alts.get(id))) l.alts.set(id, d);
    }
  }
  const res = {};
  for (const slot of ORDER) {
    const l = out[slot];
    if (!l) continue;
    const list = l.picks.map(id => ({ id, tier: 1, pct: null }));
    const alts = [...l.alts].filter(([id]) => !l.picks.includes(id)).sort((a, b) => (b[1] ?? -99) - (a[1] ?? -99));
    for (const [id, d] of alts) list.push({ id, tier: Tier(d), pct: d });
    res[slot] = list;
  }
  return res;
}

async function main() {
  const refresh = process.argv.includes('--refresh');
  fs.mkdirSync(CACHE, { recursive: true });
  const today = new Date().toISOString().slice(0, 10);
  let lua = `-- LibForeverItemData-1.0: the WoW Forever pre-raid Best in Slot list of each spec, from wowtbc.gg
-- (wowtbc.gg/warcraftforever/bis-list/<spec>-<class>/). Generated by tools/forever-data/bislist.js on ${today}.
-- Do not edit by hand.
-- BiS[guide] = { simmed = the site simmed the list, <slot> = { { itemID, tier [, pct] }, ... } }, best first:
-- the site's BiS picks, then its alternatives by value; tier 1 BiS (or as good), 2 within 1%, 3 within 2.5%,
-- 4 further behind or no value (the healer lists); pct = the site's "estimated value vs BiS" in percent.
-- Slots: head neck shoulders back chest wrists hands waist legs feet finger trinket mainhand offhand ranged.
local lib = LibStub and LibStub("LibForeverItemData-1.0", true)
if not lib then return end
lib.BiSSource = "wowtbc.gg"
lib.BiSDate = "${today}"
lib.BiS = {
`;
  let n = 0;
  for (const [key, page] of Object.entries(PAGES)) {
    const file = path.join(CACHE, page + '.json');
    let body = (!refresh && fs.existsSync(file)) ? fs.readFileSync(file, 'utf8') : null;
    if (!body) {
      body = await Get(BASE + page + '/page-data.json');
      await sleep(DELAY_MS);
      if (!body) { console.log(`${key}: no page (${body === null ? '404' : 'failed'})`); continue; }
      fs.writeFileSync(file, body);
    }
    const bis = JSON.parse(body).result.pageContext.bisList;
    const lists = Lists(bis['pre-raid'] && bis['pre-raid'].gear);
    const slots = Object.keys(lists);
    if (!slots.length) { console.log(`${key}: no lists`); continue; }
    lua += `    ["${key}"] = { src = "wowtbc", simmed = ${bis.simmed ? 'true' : 'false'},\n`;
    for (const slot of slots) {
      lua += `        ${slot} = { ${lists[slot].map(e => e.pct === null ? `{ ${e.id}, ${e.tier} }` : `{ ${e.id}, ${e.tier}, ${e.pct} }`).join(', ')} },\n`;
    }
    lua += '    },\n';
    n++;
    console.log(`${key}: ${slots.map(s => s + ' ' + lists[s].length).join(', ')}${bis.simmed ? '' : ' (not simmed)'}`);
  }
  lua += '}\n';
  fs.writeFileSync(OUT, lua);
  console.log(`wrote ${path.relative(process.cwd(), OUT)}: ${n} specs`);
}

main();
