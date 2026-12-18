# simweights: GearSetImprover's stat weights from wowsims

GSI's default weights for every damage spec, the AoE profiles that have a
rotation, the tanks' threat profiles and the healers come from wowsims/forever,
the WoW Forever combat simulator (the healers from its fork with healing sims,
below). This folder holds the tool that sims them
(`main.go`) and what it sims (`config.json`, `templates/`, `rotations/`). Its
result, `sim-weights.json`, goes into the addon through
`tools/weights/update.js`, the one way simmed numbers get there
(`tools/weights/README.md`): it writes `Weights/Profiles_Sim.lua`. At load,
`GSI_Config:ApplySimWeights` (`Weights/Profiles_Core.lua`) puts those weights
over the hand-made profiles.

## How a profile is simmed

Each entry of `config.json` is one GSI profile (`krieger_furor`,
`magier_feuer_aoe`, ...). Its sim setup is built in layers:

1. **Template** (`templates/<spec>.json`): the spec's setup as wowsims.com
   exports it (Export → CLI): raid and party buffs, debuffs on the target,
   consumables, class options (pet, demon, imbues), the encounter. Templates
   come from the guild sim bot (simbot) and are read leniently: a field whose
   type wowsims changed since is fitted to the current protos, with a note in
   the report.
2. **The site's own build** for the spec, from the wowsims checkout's
   `ui/specs/<class>/<spec>/`, where it has one: `defaults.siml` and
   `builds/*.siml` / `*.build.json` (talents, rotation, gear, consumables,
   class options, buffs). Otherwise the site's rotation (`apls/*`), its
   pre-raid gear set (`gear_sets/*`) and the talents of its preset
   (`presets.ts`). These follow wowsims: every run uses the checkout's current
   files.

   **Discipline DPS** (`priester_disziplin_dps`, Discipline played for damage
   with Smite) has no site build: wowsims removed its Smite testing build in
   572038df4 (26 November 2026). Its template, `templates/priest_smite.json`,
   holds the whole setup instead: the priest template's raid buffs, debuffs,
   consumables and encounter with that build's talents
   (`525235031030001001-30515100002-3`: 31 Discipline with Power in Light,
   Twin Disciplines, Holy Precision and Penance, 17 Holy, 3 Shadow), its gear
   (pre-raid, no enchants) and its rotation (Holy Fire and Shadow Word: Pain
   kept up, Penance on cooldown, Smite, lower ranks and the wand when mana
   runs low). It does not follow wowsims; change it there when the class
   changes.
3. **AoE profiles**: the rotation, talents and target count of a saved rotation
   written from Wowhead's class guide (`rotations/wowhead_*_aoe.json`, from
   simbot): 4 targets (Combat 2, Balance 5), at level 62 (`aoeLevel`): GSI's
   AoE profiles are for trash packs, and their caps are trash caps (6% melee
   hit, 4.5% expertise), not a boss's.
4. **Race**: one without weapon or stat racials for the class (Night Elf
   warriors, hunters, rogues and Balance druids, Dwarf paladins, Tauren
   shamans and Feral druids, Undead priests, mages and warlocks). GSI adds racials itself
   (`RaceBonus.lua`), so the base weights must not hold them.

The encounter is the template's (or the site build's, where it sets one): one
level 63 boss (four or five level 62 targets for AoE), a 3-minute fight with
±5 s variation, the last 20% as execute.

**Stat weights.** wowsims's own stat weights (`core.StatWeights`, as the site's
"Stat weights" button): each stat is added and taken away in the same fights
(paired iterations from one seed, `seed` in the config) and its DPS change,
or TPS for the tanks, is divided by the reference stat's. The reference is
the profile's 1.00 stat (Strength, Agility or spell power), so the result
drops straight into the profile. Every weight runs until its 90% interval is
within ±`epCi` (0.05 of the reference stat per rating point, or per point of
weapon DPS or skill): wowsims probes with 1000 iterations, then tops up to
what each stat needs, at most `maxMultiplier` (100) times the probe. The report
shows each profile's widest interval per rating point and names any profile
that reached the ceiling before the target. Units are GSI's: rating stats per
1% (hit and haste 10 rating, crit 14, expertise 10, dodge 12, parry 15, block
5), weapon DPS per point of DPS, Feral Combat or weapon skill per point.

**Caps.** wowsims weighs hit and expertise only above the set's own value (the
next points): a set at its cap reads about 0, though both are worth a lot
below it. So each is measured at three points: at the set, without any of the
set's rating (what is left is talents', never below 0 rating), and with more
(hit +100 rating, expertise +80). Each point keeps its total % on the character
sheet (`ComputeStats`: melee, ranged or spell hit, the profile's `hit`; spell
hit of the best school, which holds the spec's school talents), the number
GSI's caps compare. `ApplySimWeights` (`Profiles_Core.lua`) places the points
on the profile's own caps (`caps.HIT`, `caps.SPELL_HIT`, `caps.AVOID_RED`): a
tier (the dual-wield rogues' and Survival's 0-9% and 9-27% hit, Fury and
Combat AoE's) takes the mean of the points inside it, what is past the last
tier or the cap goes to `above_w`, and the profile's weight is the first
tier's, or without tiers the lowest point's below the cap. Where a later point
below GSI's cap is worth next to nothing (under a tenth of the lowest point),
the sim's cap is lower than GSI's, and the cap moves down to that point (Shadow
AoE: 7.4 at 5%, 0.2 at 9%, GSI's cap 10% → 9%). A tier or side without a point
keeps its hand-made value; a profile without the cap gets one at GSI's default
(9% melee, 16% spell, 5.6% expertise). The set's rating and % are in `-dry`'s
output, the points in the report.

**Kept hand-made on purpose** (`handMade` and `why` in a profile's config
entry): a stat whose simmed value is an artefact of the sim, not of the game.
Now: the mages' AoE hit. Raising hit changed nothing in any iteration of the
three mage AoE sims (weight and spread exactly 0, also at 0% hit), though
wowsims gives spells 6% miss against level 62 and its AoE damage path rolls for
hit; single-target Fire on the same gear reads 18.3. Worth a look upstream.
And the Holy priest's MP5 (with its AoE profile, which takes its weights): the
mana-paced sim read it at -0.52 ± 0.04 on wowsims abea724 (run 50262786645),
though more mana can only help a healer who adapts, and simbot's sweep on the
same wowsims at 3 minutes reads +3.9. The rotation drinks its Major Mana
Potion and Demonic Rune at fixed mana deficits, so regeneration that delays
them likely pushes the second potion past the end of the 4-minute fight.
Worth a look in the fork's Holy rotation.

**What goes into the addon** (`tools/weights/update.js`): every simmed stat except the
survival ones (stamina, armor, defense, dodge, parry, block), which the damage
and threat sims do not measure; healing power as a third of spell power, GSI's
rule for damage specs. A weight the sim reads below 0 goes in as 0 (the report
lists them): Shadow's and Frost AoE's haste read slightly negative because the
fixed rotation loses a little to shifted timings, which a player adapts to, and
an item should not score lower for having the stat. The tanks' survival
profiles and the AoE profiles without a rotation (Assassination, Subtlety,
Survival) stay hand-made, and so do the healers' stamina, armor and spell
damage (healers keep spell damage at 0: GSI counts "damage and healing" items
through their healing).

## Healers

wowsims/forever's site has no healer rotations. The fork
[Danpiel/forever](https://github.com/Danpiel/forever), branch `healing`, which
the guild sim bot (simbot) runs, is upstream plus healing sims for all five
healers: Restoration Druid, Restoration Shaman, Holy Paladin and the healer
priest's Holy and Discipline builds. Their setups are the fork's own
(`<class>/<spec>/defaults.siml`, the priest's `builds/holy.siml` and
`builds/disc.siml`) over simbot's healer templates.

- **The sim.** A 10-man raid: the healer and 9 target dummies in two parties,
  each heal on a random member. There is no incoming damage, so HPS counts
  everything healed (no overheal) and a shield in full.
- **Mana decides.** The rotations pace their mana: a heal is cast only while
  the mana left after it stays above a line from full at the pull to empty at
  the end of the fight (10% slack), and below the line the healer waits and
  regenerates. Over the fight the healer spends all its mana, so what a stat
  adds to mana (Intellect, Spirit through regeneration outside the five-second
  rule, MP5) is worth healing, and haste only casts sooner what the mana
  allows.
- **4 minutes** (`"duration": 240` in the config, over the setups' 3), a
  raid boss's length: the longer the fight, the more of the mana is
  regeneration rather than the pool.
- **Mana to spare.** A sim where mana decides values only mana: Restoration
  Druid on run 49391408856 read Spirit 3.18, Intellect 2.02, MP5 4.70 and
  haste 1.18 per 1% (its hand-made profile: 0.65, 0.60, 1.35 and 11.5), so
  GSI traded 650 healing power for 478 and spirit. A raid healer is also held
  back by cast time and by heals that land on full health, where only bigger
  or sooner heals help. So each healer with a `throughput` share in the config
  is simmed a second time with 1,000,000 mana more (`throughputMana`): the
  mana left never falls near the pacing line, no cast waits, and Spirit, MP5,
  mana and the mana of Intellect add nothing, while healing power, crit, haste and
  what Spirit heals itself (the druid's Bloom) count. Incoming damage, where
  the wowsims has it (`target_dummy_damage`), is left out of this sim: heals
  capped by the damage to heal would weigh nothing. The result keeps both
  sims, and `tools/weights/update.js` mixes their weights by the share:
  `(1 - share) × mana-paced + share × mana to spare`. Both count against
  healing power, which makes every heal bigger by about the same part in
  both sims, so the mix weighs each stat by what it adds to the healing in
  each. The share is 0.5 for every healer: no sim here measures how much of a
  raid healer's fight is held back by mana and how much by cast time, so
  half and half is a judgment, not a measurement; a new share needs only
  `update.js`. The rotations are the paced ones in both sims: Discipline's
  casts no filler between Penance and Renews, so its haste with mana to spare
  stays low.
- **Weights:** HPS against healing power (1.00): intellect, spirit, healing
  power, crit and haste per 1%, MP5 and mana, from each sim. Mana is weighed
  on its own because gear can give it alone (the Lesser Arcanum of
  Rumination's 150 mana); without the weight that scored nothing for a
  healer. Its ± is per point of mana, as every weight's is per point, so it
  is loose for a stat worth about a tenth of healing power. The
  sim heals the raid, not a tank, so a healer's AoE profile (`also`) takes
  the same weights.
- **Against simbot's whole-value enchant sweep** (`simbot trinkets -kind
  enchantvalue`): the sweep sims a healer mana-paced only, at the template's
  3 minutes. It reads Intellect, Spirit, MP5 and mana 2-3 times as high as
  GSI's mixed weights, and haste at or below 0 for the Holy priest and the
  druid, because it is the paced half alone and shorter, not because the
  sims disagree: on 18 December 2026 its MP5, which the fight's length does
  not change, was within 3-15% of the paced sim's for the priest, the
  paladin and the druid. GSI keeps the mix: without overheal, the paced sim
  turns every point of mana into healing, the most mana can be worth.
- **Race** without a healing racial (Tauren druids and shamans, Dwarf
  paladins, Undead priests): GSI adds a Human's spirit itself.

Run them with the workflow's `wowsims_repo` set to `Danpiel/forever`,
`wowsims_ref` to `healing` (or a commit of it), and `only` to the healer
profile ids. The fork follows upstream, so its other specs sim as upstream's.

## What the first simmed weights got wrong, and the fixes

The first simmed weights (2 December 2026, simbot `weights` on hive) were
simbot's character sims run on BiS sets. Checking them showed these errors;
each is fixed in this tool:

| Problem | Effect | Now |
|---|---|---|
| Assassination and Subtlety had no site build in simbot: the template's Combat rotation ran on their talents | their EP came from the wrong rotation | the site's rogue rotation with each spec's preset talents and gear set |
| The gear was wowtbc.gg's hand-made BiS sets, with the preset's enchants copied over | sets 2-5% below the best the sim finds; hit and expertise at other levels than the sim's sets | the site's own pre-raid set for the build |
| simbot's hunter EP does not weigh weapon DPS | ranged and melee weapon DPS had to be taken from wowsims's EP presets | ranged, main and off hand DPS weighed for hunters |
| Survival was simmed with a ranged weave build, while GSI's Survival profile is a melee one | wrong weights for the profile | the site's SV melee build |
| Hit and expertise read near 0 at the cap | a workaround only let them rise | simmed below and above the cap; above-cap weight into GSI's caps |
| Races with weapon racials (Orc warriors and hunters, Human paladins and rogues) | expertise and weapon skill read low for those weapons | races without weapon or stat racials |
| AoE profiles were not simmed | they kept the old hand-made weights, weapon DPS 2-3x too high | simmed with Wowhead-guide AoE rotations on 4 targets |
| EP to ±0.07 | | ±0.05 |

The first run of this tool (Sim weights run 46792709901, wowsims d7a4d67) was
checked the same way before its weights were taken, and so were the second
(46797266709) and later ones; these errors, fixed:

| Problem | Effect | Now |
|---|---|---|
| The report's ± was the spread of single samples, not of their mean (wowsims's `WeightsStdev` is per sample) | every ± read about √iterations too wide (Feral Cat hit ±46.6 per 1%, really ±0.46) | divided by √samples, shown per rating point as the target is |
| The below-cap run lowered hit by 50 rating whatever the set had | Feral Cat's set has 20 hit rating and no hit talent: at -30 the next points are worth nothing, so its hit read 0.96 below the cap, 8.85 at the set | the run removes the set's rating, never more |
| The runs were labelled "below" and "above" the cap without knowing where the cap is | a rogue set at 14.3% hit lowered by 5% is still past the 9% yellow cap, so its "below" was a white-hit value; GSI's tiered caps (rogues, Survival, Fury and Combat AoE) score hit by their tiers, so the simmed hit never reached them | each point keeps its total % from the character sheet and is placed on GSI's caps and tiers |
| AoE sims on four level 63 bosses | hit and expertise valued at boss caps, while GSI's AoE profiles cap them for trash (6% hit) | targets at level 62 |
| Weights the sim reads below 0 went in as they were | Shadow (haste -1.41 ±0.21) and Frost AoE (haste -2.04 ±0.81) would score haste items lower | floored at 0 and listed in the report |
| Iterations capped at 40 times the probe | 8 profiles stopped at 40,000 iterations, up to ±0.10 per point | 100 times; weapon skill, weighed on one side only, still ends at up to ±0.25 per skill point after wowsims's three top-up passes (under 3% of its weight), named in the report |
| The spell hit check looked for a `StatSpellPower` reference, a stat wowsims does not have (its spell power is `StatSpellDamage`), so every caster's hit points carried melee hit % (up to run 47450127683) | the points left out spell-only hit, Shadow Focus (5%) and the mages' Precision (6%): Shadow's cap moved to 14%, and Shadow AoE's to 4%, below the 5% Shadow Focus alone gives, so its hit scored about 0 | spell power profiles read the best school's spell hit (run 47557181249: Shadow's cap stays 16%, Shadow AoE's moves to 9%) |

Still not simmed: tank survival (threat only), tank healing (the healers'
sim heals the raid), AoE for Assassination, Subtlety and Survival (no AoE rotation
for those builds), the mages' AoE hit (above), raid gear (the sets are
pre-raid), and settings other than a raid's (the template's raid buffs,
debuffs and consumables are kept, so a cap the sim finds can sit below the
bare level-based one).

## Running it

**GitHub (the normal way):** Actions → **Sim weights** → Run workflow. Inputs:
the wowsims repository (default `wowsims/forever`; `Danpiel/forever` for the
healers) and ref (default `master`), the EP precision, profile ids to sim only
some, and whether to open a pull request with the result (default: yes). The
run clones wowsims, generates its protos, builds this tool, sims every profile
(half an hour to an hour), takes the result with `tools/weights/update.js`
(the run's profiles replace their earlier results, the addon's files are
written again, the report is the run's summary), runs the repository's checks,
uploads `sim-weights.json` and the report as the artifact `sim-weights`, and
pushes the changed files to a branch `data/weights-<run>` with a pull request
whose text is the report. A profile whose setup fails fails the run, so no
half-done weights are proposed.

**Releases** take nothing from a run: they pack the weights the repository
holds. Merge the pull request before tagging.

**Locally**, only to build the tool and check the setups (needs Go, `buf` and
`protoc-gen-go`). Sims do not run on a workstation: `-dry` is the local
limit.

```
git clone https://github.com/wowsims/forever wowsims
(cd wowsims && buf generate proto --template '{"version":"v2","plugins":[{"local":"protoc-gen-go","out":"sim/core","opt":["Mgoogle/protobuf/descriptor.proto=google.golang.org/protobuf/types/descriptorpb"]}]}')
go mod tidy && go build -tags with_db -o simweights .
./simweights -wowsims wowsims -dry            # builds and checks every setup, no sims
```

A run's `sim-weights.json` (its artifact) goes into the addon with
`node tools/weights/update.js sim-weights.json --report report.md`.

## Keeping it current

- A new or renamed build or gear set upstream: change the entry's paths in
  `config.json` (`-dry` shows what each entry resolves to).
- Templates: when the report notes many repairs, export the spec again from
  wowsims.com (Export → CLI, keep `raid.parties[0]` with its first player).
- Saved AoE rotations: from simbot's `templates/rotations/`, with their
  talents and target count.
- Before taking a run's weights, read its report: the widest ± per profile,
  weights floored at 0, and each capped stat's points (below the cap they
  should not fall as the % rises, past it they should be near 0 unless the
  stat still works there, as dual-wield hit and tanks' expertise do). A value
  that is an artefact of the sim goes into `handMade` with its `why`; take it
  out once wowsims fixes it.
