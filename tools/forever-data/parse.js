// Reads Wowhead (English) effect texts into stat tables for LibForeverItemData.
'use strict';

const SCHOOLS = { fire: 'Fire', frost: 'Frost', nature: 'Nature', shadow: 'Shadow', arcane: 'Arcane', holy: 'Holy' };
const PRIMARY = { stamina: 'Stamina', strength: 'Strength', agility: 'Agility', intellect: 'Intellect', spirit: 'Spirit' };
const NUM = '(\\d+(?:\\.\\d+)?)';

// Stat phrases found anywhere in a sentence: [regex, (match) => { stat: value }]
const PHRASES = [
  [/\+(\d+) All Resistances/i, m => Object.fromEntries(['Fire', 'Nature', 'Frost', 'Shadow', 'Arcane'].map(s => [s + 'Resist', +m[1]]))],
  [/increases (?:your )?resistance to all schools of magic by (\d+)/i, m => Object.fromEntries(['Fire', 'Nature', 'Frost', 'Shadow', 'Arcane'].map(s => [s + 'Resist', +m[1]]))],
  [/\+(\d+) (Fire|Frost|Nature|Shadow|Arcane) Resistance/i, m => ({ [SCHOOLS[m[2].toLowerCase()] + 'Resist']: +m[1] })],
  [/increases (?:your )?(fire|frost|nature|shadow|arcane) resistance by (\d+)/i, m => ({ [SCHOOLS[m[1].toLowerCase()] + 'Resist']: +m[2] })],
  [/increases healing done by up to (\d+) and damage done by up to (\d+) for all magical spells and effects/i, m => ({ HealingPower: +m[1], SpellPower: +m[2] })],
  [/increases damage and healing done by magical spells and effects by up to (\d+)/i, m => ({ SpellPower: +m[1] })],
  [/increases (?:your )?spell damage (?:and healing )?by up to (\d+)/i, m => ({ SpellPower: +m[1] })],
  [/increases healing done by (?:magical )?spells and effects by up to (\d+)/i, m => ({ HealingPower: +m[1] })],
  // listed after other stats: "+40 Attack Power, up to 23 increased damage from spells, and up to 44 increased healing from spells"
  [/up to (\d+) increased damage from spells/i, m => ({ SpellPower: +m[1] })],
  [/up to (\d+) increased healing from spells/i, m => ({ HealingPower: +m[1] })],
  [/increases damage done by (fire|frost|nature|shadow|arcane|holy) spells and effects by up to (\d+)/i, m => ({ [SCHOOLS[m[1].toLowerCase()] + 'SpellPower']: +m[2] })],
  [/\+(\d+) ranged attack power/i, m => ({ RangedAttackPower: +m[1] })],
  [/increases (?:your )?ranged attack power by (\d+)/i, m => ({ RangedAttackPower: +m[1] })],
  [/\+(\d+) attack power in cat, bear, dire bear(?:,)? and moonkin forms only/i, m => ({ FeralAttackPower: +m[1] })],
  [/\+(\d+) attack power(?! (?:against|when fighting))/i, m => ({ AttackPower: +m[1] })],
  [/increases (?:your )?(?:melee and ranged )?attack power by (\d+)(?! (?:against|when fighting))/i, m => ({ AttackPower: +m[1] })],
  [/\+(\d+) (stamina|strength|agility|intellect|spirit)\b/i, m => ({ [PRIMARY[m[2].toLowerCase()]]: +m[1] })],
  [/increased (stamina|strength|agility|intellect|spirit) \+(\d+)/i, m => ({ [PRIMARY[m[1].toLowerCase()]]: +m[2] })],
  [/increases (?:your )?(stamina|strength|agility|intellect|spirit) by (\d+)(?!%)/i, m => ({ [PRIMARY[m[1].toLowerCase()]]: +m[2] })],
  // gear Use wordings: "increasing Spirit by 25", "Gives 20 additional intellect"
  [/increasing (?:your )?(stamina|strength|agility|intellect|spirit) by (\d+)(?!%)/i, m => ({ [PRIMARY[m[1].toLowerCase()]]: +m[2] })],
  [/gives (\d+) additional (stamina|strength|agility|intellect|spirit)\b/i, m => ({ [PRIMARY[m[2].toLowerCase()]]: +m[1] })],
  [/restores (\d+) mana per 5 sec/i, m => ({ MP5: +m[1] })],
  [/increases mana regeneration by (\d+) every 5 sec/i, m => ({ MP5: +m[1] })],
  [/\+(\d+) mana every 5 sec/i, m => ({ MP5: +m[1] })],
  [/restores (\d+) health per 5 sec/i, m => ({ HP5: +m[1] })],
  [/\+(\d+) health every 5 sec/i, m => ({ HP5: +m[1] })],
  [new RegExp('improves your chance to hit(?: with (?:spells|melee attacks|ranged attacks|all spells and attacks))? by ' + NUM + '%', 'i'), m => ({ Hit: +m[1] })],
  [new RegExp('improves your chance to get a critical strike(?: with (?:spells|melee attacks|ranged attacks|all spells and attacks))? by ' + NUM + '%', 'i'), m => ({ Crit: +m[1] })],
  [new RegExp('increases (?:your )?(?:melee and ranged |spell )?critical strike chance(?: with (?:spells and attacks|spells|attacks|melee attacks))? by ' + NUM + '%', 'i'), m => ({ Crit: +m[1] })],
  // trinket Use wordings
  [new RegExp('increases your (?:spell )?hit chance by ' + NUM + '%', 'i'), m => ({ Hit: +m[1] })],
  [new RegExp('increases the critical (?:hit|strike) chance of (?:your )?spells by ' + NUM + '%', 'i'), m => ({ Crit: +m[1] })],
  [new RegExp('increases your critical strike chance with all spells and attacks by ' + NUM + '%', 'i'), m => ({ Crit: +m[1] })],
  [/increases your (?:spell|magical) resistances by (\d+)/i, m => Object.fromEntries(['Fire', 'Nature', 'Frost', 'Shadow', 'Arcane'].map(s => [s + 'Resist', +m[1]]))],
  [new RegExp('increases your chance to dodge (?:an attack )?by ' + NUM + '%', 'i'), m => ({ Dodge: +m[1] })],
  [new RegExp('increases your chance to parry (?:an attack )?by ' + NUM + '%', 'i'), m => ({ Parry: +m[1] })],
  [new RegExp('increases your chance to block attacks with a shield by ' + NUM + '%', 'i'), m => ({ Block: +m[1] })],
  [new RegExp('increases your block chance by ' + NUM + '%', 'i'), m => ({ Block: +m[1] })],
  [/increases (?:your )?maximum health by (\d+)(?!%)/i, m => ({ Health: +m[1] })],
  [new RegExp('increasing your critical strike chance against (?:them|the target|that target) by ' + NUM + '%', 'i'), m => ({ Crit: +m[1] })],
  [new RegExp('increases the critical (?:hit|strike) chance of your (?:fire|frost|arcane|shadow|nature|holy|destruction) spells by ' + NUM + '%', 'i'), m => ({ Crit: +m[1] })],
  [new RegExp("increasing (?:the \\w+'s |your )?(?:melee attack |attack |casting |spell casting )?speed by " + NUM + '%', 'i'), m => ({ Haste: +m[1] })],
  [/increases the block value of your shield by (\d+)/i, m => ({ BlockValue: +m[1] })],
  [/increased defense \+(\d+)/i, m => ({ Defense: +m[1] })],
  [/\+(\d+) defense/i, m => ({ Defense: +m[1] })],
  [/increases (?:your )?defense (?:skill )?by (\d+)/i, m => ({ Defense: +m[1] })],
  [new RegExp('increases your (?:melee and ranged )?attack (?:speed )?and casting speed by ' + NUM + '%', 'i'), m => ({ Haste: +m[1] })],
  [new RegExp('increases (?:your )?(?:melee |attack |casting |spell casting )?(?:attack )?speed by ' + NUM + '%', 'i'), m => ({ Haste: +m[1] })],
  [/decreases the magical resistances of your spell targets by (\d+)/i, m => ({ SpellPenetration: +m[1] })],
  [new RegExp('reduces the chance for your (?:melee )?attacks to be dodged or parried by ' + NUM + '%', 'i'), m => ({ AvoidanceReduction: +m[1] })],
  [/your attacks ignore (\d+) of (?:the target's|your opponent's) armor/i, m => ({ ArmorPenetration: +m[1] })],
  [/\+(\d+) armor\b/i, m => ({ Armor: +m[1] })],
  [/increases (?:your )?armor (?:value )?by (\d+)(?!%)/i, m => ({ Armor: +m[1] })],
  [/increased armor \+?(\d+)/i, m => ({ Armor: +m[1] })],
];

function Clean(text) {
  return String(text).replace(/<!--[\s\S]*?-->/g, '').replace(/<[^>]+>/g, '')
    .replace(/&#0?39;/g, "'").replace(/&quot;/g, '"').replace(/&amp;/g, '&').replace(/&nbsp;/g, ' ')
    .replace(/\s+/g, ' ').trim();
}

// All stat phrases in one sentence, or null
function Stats(text) {
  const out = {};
  let rest = ' ' + text + ' ';
  let any = false;
  for (const [re, fn] of PHRASES) {
    const m = rest.match(re);
    if (!m) continue;
    for (const [k, v] of Object.entries(fn(m))) out[k] = (out[k] || 0) + v;
    rest = rest.replace(m[0], ' ');
    any = true;
  }
  return any ? out : null;
}

function Seconds(n, unit) {
  n = +n;
  unit = (unit || '').toLowerCase();
  if (unit.startsWith('hour') || unit.startsWith('hr')) return n * 3600;
  if (unit.startsWith('min')) return n * 60;
  return n;
}

// An item effect line ("Equip: ...", "Use: ...", "Chance on hit: ...") ->
// { kind, trigger, stats, duration, cooldown, chance, icd }
function Effect(line) {
  const t = Clean(line);
  let m = t.match(/^(Equip|Use|Chance on hit):\s*(.*)$/i);
  if (!m) return null;
  const head = m[1].toLowerCase();
  let body = m[2];
  const e = { text: t };
  m = body.match(/\((\d+(?:\.\d+)?) (Sec|Secs|Min|Mins|Hour|Hours|Hr|Hrs) Cooldown\)\s*$/i);
  if (m) { e.cooldown = Seconds(m[1], m[2]); body = body.slice(0, m.index).trim(); }
  else {
    m = body.match(/\((\d+) Min, (\d+) Sec Cooldown\)\s*$/i);
    if (m) { e.cooldown = +m[1] * 60 + +m[2]; body = body.slice(0, m.index).trim(); }
  }
  // Forever's own proc note: "(Proc chance: 15%, 3s cooldown)"
  let note = null;
  m = body.match(/\(Proc chance: (\d+(?:\.\d+)?)%(?:, (\d+(?:\.\d+)?)s cooldown)?\)\s*$/i);
  if (m) { note = { chance: +m[1], icd: m[2] != null ? +m[2] : null }; body = body.slice(0, m.index).trim(); }
  else {
    // the internal cooldown alone: "(10s cooldown)", "(100ms cooldown)"
    m = body.match(/\((\d+(?:\.\d+)?)(ms|s) cooldown\)\s*$/i);
    if (m) { note = { icd: m[2].toLowerCase() === 'ms' ? +m[1] / 1000 : +m[1] }; body = body.slice(0, m.index).trim(); }
  }
  if (head === 'use') e.kind = 'use';
  else if (head === 'chance on hit') { e.kind = 'proc'; e.trigger = 'hit'; }
  else {
    // "Equip: Chance on hit to ...", "Your spells have a chance to ...", "When struck ..."
    if (/chance on (?:melee )?hit|chance on (?:melee or ranged )?attack|your (?:melee and ranged )?attacks have a chance|chance when hitting|dealing damage has a chance|when you deal damage|chance on melee hit|chance to strike your (?:melee )?target|attacks have a chance|casts and attacks .{0,40}have a chance|^misses with .{0,40}have a/i.test(body)) { e.kind = 'proc'; e.trigger = 'hit'; }
    // every hit: "Spells and attacks deal 2 Shadow damage"
    else if (/^(?:your )?spells and attacks deal \d+/i.test(body)) { e.kind = 'proc'; e.trigger = 'hit'; e.chance = 100; }
    else if (/(?:spells?|spellcasts?|casting) (?:have|has|gives?) a (?:\d+% )?chance|chance on (?:harmful )?spell ?cast|when you cast|chance to .* when you cast/i.test(body)) { e.kind = 'proc'; e.trigger = 'cast'; }
    else if (/when struck|when hit|struck in (?:melee )?combat|whenever you block/i.test(body)) {
      e.kind = 'proc'; e.trigger = 'struck';
      // thorns ("When struck in combat inflicts 13 Fire damage") fire every time
      if (!/chance/i.test(body)) e.chance = 100;
    }
    else e.kind = 'equip';
  }
  m = body.match(/(\d+(?:\.\d+)?)% chance/i);
  if (m) e.chance = +m[1];
  m = body.match(/(\d+(?:\.\d+)?) procs? per minute/i);
  if (m) e.ppm = +m[1];
  m = body.match(/for (\d+(?:\.\d+)?) (sec|secs|seconds|min|mins|minutes)\b/i);
  if (m) e.duration = Seconds(m[1], m[2]);
  m = body.match(/(?:can only occur|cannot occur more than) once every (\d+(?:\.\d+)?) (sec|min)/i);
  if (m) e.icd = Seconds(m[1], m[2]);
  if (note) { if (note.chance != null) e.chance = note.chance; if (note.icd != null) e.icd = note.icd; }
  const s = Stats(body);
  if (s) e.stats = s;
  Object.assign(e, Values(body));
  return e;
}

// casts per second for "mana cost reduced for N sec" (20 casts a minute)
const CASTS_PER_SEC = 20 / 60;
const AVG =(a, b) => (b != null ? (+a + +b) / 2 : +a);
// "Fire damage", "Nature or Arcane damage"
const SCHOOLS_RE = '(?:fire|frost|nature|shadow|arcane|holy|physical)';
const SCHOOL = '(?:' + SCHOOLS_RE + '(?: or ' + SCHOOLS_RE + ')? )?';

// Amounts an effect deals or restores each time it fires:
// { damage, heal, absorb, mana, extraAttacks } (averages of "N to M")
function Values(body) {
  const v = {};
  let m;
  // over time: "N Fire damage every T sec for D sec"
  m = body.match(new RegExp('(\\d+)(?: to (\\d+))? ' + SCHOOL + 'damage every (\\d+(?:\\.\\d+)?) sec(?:onds?)? for (\\d+) sec', 'i'));
  if (m) v.damage = AVG(m[1], m[2]) * Math.max(1, Math.floor(+m[4] / +m[3]));
  if (!v.damage) {
    // "suffer 140 Nature damage every 2 sec. ... Lasts for 20 sec."
    m = body.match(new RegExp('(\\d+)(?: to (\\d+))? ' + SCHOOL + 'damage every (\\d+(?:\\.\\d+)?) sec', 'i'));
    const d = body.match(/lasts for (\d+) sec/i);
    if (m && d) v.damage = AVG(m[1], m[2]) * Math.max(1, Math.floor(+d[1] / +m[3]));
  }
  if (!v.damage) {
    // "+40 melee and ranged damage for 20 sec, reduced by 2 on every hit":
    // the sum over the hits until it runs out
    m = body.match(/increases your (?:melee and ranged |melee )?damage by (\d+) for \d+ sec\.? every time you hit a target, this bonus is reduced by (\d+)/i);
    if (m) { let t = 0; for (let x = +m[1]; x > 0; x -= +m[2]) t += x; v.damage = t; }
  }
  if (!v.damage) {
    m = body.match(new RegExp('(?:deals?|dealing|inflicts?|inflicting|causing|causes|suffers?|strikes? .{0,40}?for|blasts? .{0,40}?for|burning .{0,40}?for|striking the enemy for) (\\d+)(?: to (\\d+))? (?:total )?' + SCHOOL + 'damage', 'i'));
    if (m) v.damage = AVG(m[1], m[2]);
  }
  if (!v.damage) {
    // "Fires a Flaming Cannonball at your target for 39 to 59 Fire damage", "bleed for 105 damage over 5 sec"
    m = body.match(new RegExp('\\bfor (\\d+)(?: to (\\d+))? ' + SCHOOL + 'damage', 'i'));
    if (m) v.damage = AVG(m[1], m[2]);
  }
  if (!v.damage) {
    // "you inflict 3 Nature and 3 Arcane damage"
    m = body.match(new RegExp('(\\d+) ' + SCHOOL + 'and (\\d+) ' + SCHOOL + 'damage', 'i'));
    if (m) v.damage = +m[1] + +m[2];
  }
  // "stealing 270 life from target enemy": as much damage as healing
  const steal = body.match(/stealing (\d+) life/i);
  if (steal) v.damage = (v.damage || 0) + +steal[1];
  // "to you or your current target": half of it lands on the player
  if (v.damage && /to you or your/i.test(body)) v.damage /= 2;
  if (steal) v.heal = +steal[1];
  // healing a pet is not the player's
  else if (/\bheal|restores? \d+(?: to \d+)? health/i.test(body) && !/heal\w* your pet/i.test(body)) {
    let heal = 0;
    const re = /(?:heal\w*(?: \w+){0,3} for|heals bearer of|ally for|restores?) (\d+)(?: to (\d+))?(?![\d%]| (?:sec|min|yd|mana))/gi;
    while ((m = re.exec(body))) heal += AVG(m[1], m[2]);
    m = body.match(/(\d+) health every (\d+(?:\.\d+)?) sec for (\d+) sec/i);
    if (m) heal = Math.max(heal, +m[1] * Math.floor(+m[3] / +m[2]));
    if (heal > 0) v.heal = heal;
  }
  m = body.match(new RegExp('absorb(?:s|ing)? (\\d+)(?: to (\\d+))? ' + SCHOOL + 'damage', 'i'));
  if (m) v.absorb = AVG(m[1], m[2]);
  m = body.match(/restor\w* (\d+)(?: to (\d+))? mana every (\d+(?:\.\d+)?) sec(?: for (\d+) sec)?/i);
  const lasts = m && (m[4] || (body.match(/for (\d+) sec/i) || [])[1]);
  if (m && lasts) v.mana = AVG(m[1], m[2]) * Math.floor(+lasts / +m[3]);
  else {
    // "drain 98 Mana": the drained mana goes to the player
    m = body.match(/(?:restor\w*|gain|regain|drain) (\d+)(?: to (\d+))? mana(?! per 5| every 5)/i);
    if (m) v.mana = AVG(m[1], m[2]);
  }
  // "Channels 59 to 99 health into mana every 1 sec for 10 sec"
  m = body.match(/(\d+)(?: to (\d+))? health into mana every (\d+(?:\.\d+)?) sec for (\d+) sec/i);
  if (m && !v.mana) v.mana = AVG(m[1], m[2]) * Math.floor(+m[4] / +m[3]);
  // "Reduces the Mana cost of all spells by 150 for 10 sec": the casts in that time
  m = body.match(/reduces the mana cost of all spells by (\d+) for (\d+) sec/i);
  if (m && !v.mana) v.mana = +m[1] * +m[2] * CASTS_PER_SEC;
  m = body.match(/increases your (rage|energy) by (\d+)/i);
  if (m) v[m[1].toLowerCase()] = +m[2];
  m = body.match(/(?:gain|grant) (\d+) extra attacks?/i);
  if (m) v.extraAttacks = +m[1];
  // "Misses with Rumination have a 50% chance to strike again"
  else if (/chance to strike again/i.test(body)) v.extraAttacks = 1;
  for (const k of Object.keys(v)) v[k] = Math.round(v[k] * 10) / 10;
  return v;
}

// Lasting stats in set bonus wordings the item texts do not use
const SET_STATS = [
  // Blessed Plate: "All party members within 30 yds are blessed, restoring 20 health every 5 sec" (the wearer too)
  [/restoring (\d+) health every 5 sec/i, m => ({ HP5: +m[1] })],
];

// A set bonus text: stats only when the whole text is a stat bonus
function SetBonus(text) {
  // Cryptstalker: "Increases Attack Power by 50 for both you and your pet": the hunter's part is a stat
  const t = Clean(text).replace(/\.$/, '').replace(/ for both you and your pet$/i, '');
  // Effects that are not lasting stats: procs, timed, conditional, pet. A lasting chance
  // ("Increases your chance to parry an attack by 1%") is a stat.
  if (/\d+(?:\.\d+)?% chance|chance on|chance to (?!hit|get|parry|dodge|block)|when struck|when you|for \d+ (?:sec|min)|against|while|if you|your next|pet/i.test(t)) return null;
  const s = Stats(t);
  if (s) return s;
  for (const [re, fn] of SET_STATS) {
    const m = t.match(re);
    if (m) return fn(m);
  }
  return null;
}

// Proc wordings of set bonuses that item texts do not use
const SET_HIT = /chance on melee (?:attack|swing|autoattack)|on a successful melee attack|your melee attacks a chance|melee swings have a chance|autoattacks have a/i;
const SET_CAST = /spell casts have a chance|chance on spellcast|each spell you cast/i;
// stats a set proc gives for a while: [regex, (match) => { stat: value }]
const SET_PROC_STATS = [
  [/increase (?:your )?damage and healing done by magical spells and effects by up to (\d+)/i, m => ({ SpellPower: +m[1] })],
  [/gain (\d+(?:\.\d+)?)% attack speed/i, m => ({ Haste: +m[1] })],
  [/increase your attack power by (\d+)/i, m => ({ AttackPower: +m[1] })],
  [/increase your critical strike chance by (\d+(?:\.\d+)?)%/i, m => ({ Crit: +m[1] })],
  // Stormcaller's Garb: "a 20% chance to grant up to 50 Nature damage to spells for 8 sec"
  [/grants? up to (\d+) (fire|frost|nature|shadow|arcane|holy) damage to spells/i, m => ({ [SCHOOLS[m[2].toLowerCase()] + 'SpellPower']: +m[1] })],
];
// amounts a set proc restores each time: [regex, key]
const SET_PROC_VALUES = [
  [/energize you for (\d+) mana/i, 'mana'],
  [/(?:restor\w*|regenerate) (\d+) energy/i, 'energy'],
  [/generate (\d+) rage/i, 'rage'],
];

// A set bonus text that is a proc ("Chance on melee attack to ...", "Your spellcasts have a 5% chance
// to ..."): an effect as Effect gives one ({ kind, trigger, stats, chance, ppm, icd, duration, damage,
// heal, ... }), or null for one that is no Use or proc. Set bonus texts have no "Equip:".
function SetEffect(text) {
  const t = Clean(text);
  const e = Effect('Equip: ' + t);
  if (e.kind === 'equip') {
    if (SET_HIT.test(t)) { e.kind = 'proc'; e.trigger = 'hit'; }
    else if (SET_CAST.test(t)) { e.kind = 'proc'; e.trigger = 'cast'; }
    else return null;
  }
  for (const [re, fn] of SET_PROC_STATS) {
    const m = t.match(re);
    if (m) e.stats = Object.assign(e.stats || {}, fn(m));
  }
  for (const [re, key] of SET_PROC_VALUES) {
    const m = t.match(re);
    if (m && e[key] == null) e[key] = +m[1];
  }
  // "steal 28 life": as much damage as healing, as Values reads "stealing"
  const steal = t.match(/\bsteal (\d+) life/i);
  if (steal && e.heal == null) { e.damage = (e.damage || 0) + +steal[1]; e.heal = +steal[1]; }
  return e;
}

module.exports = { Clean, Stats, Effect, SetBonus, SetEffect };
