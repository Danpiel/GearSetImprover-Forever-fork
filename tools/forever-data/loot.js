#!/usr/bin/env node
// Copies LibForeverLoot-1.0 into Libs/LibForeverLoot from a release of it: WoW Forever's dungeons and
// raids, their bosses and what each drops with the chances players saw
// (https://github.com/Danpiel/LibForeverLoot, MIT; its data is built from the game's tables, EG Link
// (CC BY 4.0) and AllTheThings, see its NOTICE.md). Its CI rebuilds the data every day and tags a
// release when anything changed; this takes the files of one release tag from a checkout of it: the
// scripts its lib.xml loads, lib.xml itself, LICENSE and NOTICE.md. Files of an older copy that the
// release no longer has are deleted. Never edit the copy by hand.
//   git clone https://github.com/Danpiel/LibForeverLoot
//   node loot.js <LibForeverLoot checkout> [tag]         (the newest v* tag by default)
'use strict';
const fs = require('fs');
const path = require('path');
const { execFileSync } = require('child_process');

const OUT = path.join(__dirname, '..', '..', 'Libs', 'LibForeverLoot');
const repo = process.argv[2];
if (!repo) { console.error('usage: node loot.js <LibForeverLoot checkout> [tag]'); process.exit(2); }

const git = (...args) => execFileSync('git', ['-C', repo, ...args], { maxBuffer: 64 << 20 });
const tag = process.argv[3] || git('tag', '--list', 'v*', '--sort=-v:refname').toString().split('\n')[0].trim();
if (!/^v\d+(\.\d+)*$/.test(tag)) { console.error(`not a release tag: "${tag}"`); process.exit(1); }
const show = file => git('show', `${tag}:${file}`);

// lib.xml names the scripts in their load order; the folder holds those, lib.xml and the licence texts
const xml = show('lib.xml').toString();
const scripts = [...xml.matchAll(/<Script\s+file="([^"]+)"/g)].map(m => m[1].replace(/\\/g, '/'));
if (!scripts.includes('LibForeverLoot.lua')) { console.error(`${tag}: lib.xml does not load LibForeverLoot.lua`); process.exit(1); }
const files = ['lib.xml', ...scripts, 'LICENSE', 'NOTICE.md'];

const version = tag.slice(1);
const main = show('LibForeverLoot.lua').toString();
if (!main.includes(`lib.version = "${version}"`)) { console.error(`${tag}: LibForeverLoot.lua is not version ${version}`); process.exit(1); }

const fresh = new Set(files);
const walk = dir => fs.existsSync(dir) ? fs.readdirSync(dir, { withFileTypes: true }).flatMap(d =>
  d.isDirectory() ? walk(path.join(dir, d.name)) : [path.relative(OUT, path.join(dir, d.name)).split(path.sep).join('/')]) : [];
for (const old of walk(OUT)) {
  if (!fresh.has(old)) { fs.unlinkSync(path.join(OUT, old)); console.log(`deleted ${old}`); }
}
for (const file of files) {
  const data = show(file);
  if (data.includes(13)) { console.error(`${tag}:${file} has CR line endings`); process.exit(1); }
  const dest = path.join(OUT, file);
  fs.mkdirSync(path.dirname(dest), { recursive: true });
  fs.writeFileSync(dest, data);
}
console.log(`Libs/LibForeverLoot: LibForeverLoot ${version}, ${files.length} files (${files.join(', ')})`);
