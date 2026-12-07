#!/usr/bin/env node
// The layers of the addon (docs/ARCHITECTURE.md): Core < Weights < Scoring < Features and UI. A layer uses the
// layers below it. This check finds every place a file names a global table of a layer above its own and fails
// on one that is not in KNOWN: the upward calls the code already had when the layers were drawn (run-time
// notifications such as "refresh the window", each guarded with "if GSI_UI and GSI_UI.X then").
//   node tools/check/layers.js          fails on a new upward reference, and on a KNOWN entry that is gone
//   node tools/check/layers.js --list   also prints who refers to whom
// A global belongs to the folder of the file that creates it. Do not add to KNOWN: move the code to the layer
// it belongs to, or have the higher layer call down. Take an entry out when its last reference is gone.
'use strict';
const fs = require('fs');
const path = require('path');

const ROOT = path.resolve(__dirname, '..', '..');
const LEVEL = { Core: 0, Weights: 1, Scoring: 2, Features: 3, UI: 3 };
const KNOWN = {
  'Core/ItemData.lua': ['GSI_OptimizationEngine', 'GSI_TooltipCache', 'GSI_TooltipHook', 'GSI_UI'],
  'Core/Logger.lua': ['GSI_UI'],
  'Weights/Overrides.lua': ['GSI_StatWeights'],
  'Weights/Profiles_Core.lua': ['GSI_StatWeights'],
  'Scoring/CompareEngine.lua': ['GSI_ItemOverlay', 'GSI_TooltipHook'],
  'Scoring/OptimizationEngine.lua': ['GSI_TooltipHook', 'GSI_UI'],
  'Scoring/StatWeights.lua': ['GSI_TooltipHook', 'GSI_UI', 'GSI_UpgradeToast'],
};

// The addon's files in TOC order, by layer folder
const toc = fs.readFileSync(path.join(ROOT, 'GearSetImprover.toc'), 'utf8').split(/\r?\n/)
  .map(l => l.replace(/\s*\[[^\]]*\]\s*$/, '').trim().replace(/\\/g, '/'))
  .filter(l => /\.lua$/i.test(l) && !l.startsWith('#'));
const files = toc.filter(f => f.split('/')[0] in LEVEL);
const noComments = s => s.replace(/--\[(=*)\[[\s\S]*?\]\1\]/g, '').replace(/--[^\n]*/g, '');
const source = {};
for (const f of files) source[f] = noComments(fs.readFileSync(path.join(ROOT, f), 'utf8'));

// Who owns a global: the layer of the file that creates it ("GSI_X = {", "GSI_X = GSI_X or {", "function GSI_X(").
// GSI_UI is the window's, though Features add their parts of it to the same table.
const owner = { GSI_UI: 'UI' };
for (const f of files) {
  const layer = f.split('/')[0];
  const made = [
    ...source[f].matchAll(/^(GSI_[A-Za-z0-9_]+)\s*=\s*(?:\1\s+or\s+)?(?:\{|setmetatable)/gm),
    ...source[f].matchAll(/^function\s+(GSI_[A-Za-z0-9_]+)\s*\(/gm),
  ];
  for (const m of made) {
    if (m[1] === 'GSI_UI') continue;
    if (!(m[1] in owner) || LEVEL[layer] < LEVEL[owner[m[1]]]) owner[m[1]] = layer;
  }
}

const up = {};      // file -> Set of higher-layer globals it names
const matrix = {};  // layer -> layer -> references
for (const f of files) {
  const layer = f.split('/')[0];
  for (const m of source[f].matchAll(/\bGSI_[A-Za-z0-9_]+\b/g)) {
    const o = owner[m[0]];
    if (!o || o === layer) continue;
    matrix[layer] = matrix[layer] || {};
    matrix[layer][o] = (matrix[layer][o] || 0) + 1;
    if (LEVEL[o] > LEVEL[layer]) (up[f] = up[f] || new Set()).add(m[0]);
  }
}

if (process.argv.includes('--list')) {
  console.log('references from a layer to another (count):');
  for (const l of Object.keys(LEVEL)) console.log(' ', l.padEnd(9), JSON.stringify(matrix[l] || {}));
  console.log('upward references:');
  for (const f of Object.keys(up).sort()) console.log(' ', f, '->', [...up[f]].sort().join(', '));
}

let problems = 0;
for (const f of Object.keys(up)) {
  for (const g of up[f]) {
    if (!(KNOWN[f] || []).includes(g)) {
      console.error(`${f} (${f.split('/')[0]}) names ${g} of the layer ${owner[g]} above it: a layer uses only the layers below (docs/ARCHITECTURE.md)`);
      problems++;
    }
  }
}
for (const [f, globals] of Object.entries(KNOWN)) {
  for (const g of globals) {
    if (!up[f] || !up[f].has(g)) {
      console.error(`${f} no longer names ${g}: take it out of KNOWN in tools/check/layers.js`);
      problems++;
    }
  }
}
if (problems) process.exit(1);
const known = Object.values(KNOWN).reduce((n, g) => n + g.length, 0);
console.log(`layers: ${files.length} files, no new upward reference (${known} known ones left to remove)`);
