#!/usr/bin/env node
// Downloads Wowhead tooltips (WoW Forever) for item sets and items into
// tools/forever-data/cache/<kind>/<locale>/<id>.json, one request at a time.
//   node fetch.js sets  <ids.txt>     item sets (nether .../tooltip/item-set/<id>)
//   node fetch.js items <ids.txt>     items (nether .../tooltip/item/<id>)
//   a third argument picks locales: node fetch.js items ids.txt frFR,esES
// ids.txt: one ID per line. Cached files are not fetched again.
// The lists: set-ids.txt and trinket-ids.txt in every locale; gear-ids.txt
// (written by build.js --gear-ids) in enUS only, since build.js reads only the
// numbers of the other gear's effects: node fetch.js items gear-ids.txt enUS
'use strict';
const fs = require('fs');
const path = require('path');

// Wowhead locale numbers: every language WoW Forever's client comes in
const LOCALES = { enUS: 0, deDE: 3, ruRU: 7, frFR: 2, esES: 6, esMX: 11, ptBR: 8, itIT: 9, koKR: 1, zhCN: 4, zhTW: 10 };
const DELAY_MS = 800;
const KIND_PATH = { sets: 'item-set', items: 'item' };
const CACHE = path.join(__dirname, 'cache');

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
  return undefined; // gave up
}

async function main() {
  const [kind, idFile, only] = process.argv.slice(2);
  const pick = only ? only.split(',') : null;
  if (!KIND_PATH[kind] || !idFile) {
    console.log('usage: node fetch.js sets|items <ids.txt>');
    process.exit(2);
  }
  const ids = fs.readFileSync(idFile, 'utf8').split(/\s+/).filter(Boolean);
  let got = 0, cached = 0, missing = 0, failed = 0;
  for (const [locale, num] of Object.entries(LOCALES)) {
    if (pick && !pick.includes(locale)) continue;
    const dir = path.join(CACHE, kind, locale);
    fs.mkdirSync(dir, { recursive: true });
    for (const id of ids) {
      const file = path.join(dir, id + '.json');
      if (fs.existsSync(file)) { cached++; continue; }
      const url = `https://nether.wowhead.com/forever/tooltip/${KIND_PATH[kind]}/${id}` + (num ? `?locale=${num}` : '');
      const body = await Get(url);
      if (body === null) { missing++; fs.writeFileSync(file, '{"missing":true}'); }
      else if (body === undefined) { failed++; }
      else { got++; fs.writeFileSync(file, body); }
      await sleep(DELAY_MS);
    }
    console.log(`${kind} ${locale}: done`);
  }
  console.log(`fetched ${got}, cached ${cached}, not found ${missing}, failed ${failed}`);
}

main();
