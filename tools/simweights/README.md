# simweights: GearSetImprover's stat weights from wowsims

GSI's default weights for every damage spec, the AoE profiles that have a
rotation, and the tanks' threat profiles come from wowsims/forever, the WoW
Forever combat simulator. This folder holds the tool that sims them
(`main.go`), what it sims (`config.json`, `templates/`, `rotations/`), and
`apply.js`, which writes the result into the addon as
`modules/profiles/Profiles_Sim.lua`. At load, `GSI_Config:ApplySimWeights`
(`Profiles_Core.lua`) puts those weights over the hand-made profiles.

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
3. **AoE profiles**: the rotation, talents and target count of a saved rotation
   written from Wowhead's class guide (`rotations/wowhead_*_aoe.json`, from
   simbot): 4 targets (Combat 2, Balance 5).
4. **Race**: one without weapon or stat racials for the class (Night Elf
   warriors, hunters, rogues and Balance druids, Dwarf paladins, Tauren
   shamans and Feral druids, Undead priests, mages and warlocks). GSI adds racials itself
   (`RaceBonus.lua`), so the base weights must not hold them.

The encounter is the template's (or the site build's, where it sets one): one
level 63 boss (four or five for AoE), a 3-minute fight with ±5 s variation, the
last 20% as execute.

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
below it. So each is simmed twice more: with the set's value lowered (hit by
50 rating, expertise by 30, but never below 0 rating: a set with less is
lowered to 0, and one with none keeps its own value) — that is the profile's
weight — and raised (hit by 100, expertise by 80) — that becomes the cap's
`above_w`, the weight GSI's ItemScore gives what is past the cap (`caps.HIT`,
`caps.SPELL_HIT`, `caps.AVOID_RED`; a profile without a cap gets one, at GSI's
default caps). The set's own rating is in the report and in `-dry`'s output.

**What goes into the addon** (`apply.js`): every simmed stat except the
survival ones (stamina, armor, defense, dodge, parry, block), which the damage
and threat sims do not measure; healing power as a third of spell power, GSI's
rule for damage specs. A weight the sim reads below 0 goes in as 0 (the report
lists them): Shadow's and Frost AoE's haste read slightly negative because the
fixed rotation loses a little to shifted timings, which a player adapts to, and
an item should not score lower for having the stat. Healer profiles, the tanks'
survival profiles, and the AoE profiles without a rotation (Assassination,
Subtlety, Survival) stay hand-made.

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
checked the same way before its weights were taken; three more errors, fixed:

| Problem | Effect | Now |
|---|---|---|
| The report's ± was the spread of single samples, not of their mean (wowsims's `WeightsStdev` is per sample) | every ± read about √iterations too wide (Feral Cat hit ±46.6 per 1%, really ±0.46) | divided by √samples, shown per rating point as the target is |
| The below-cap run lowered hit by 50 rating whatever the set had | Feral Cat's set has 20 hit rating and no hit talent: at -30 the next points are worth nothing, so its hit read 0.96 below the cap, 8.85 at the set | lowered only to 0 rating |
| Weights the sim reads below 0 went in as they were | Shadow (haste -1.41 ±0.21) and Frost AoE (haste -2.04 ±0.81) would score haste items lower | floored at 0 and listed in the report |
| Iterations capped at 40 times the probe | 8 profiles stopped at 40,000 iterations, up to ±0.10 per point | 100 times |

Still not simmed: healers (wowsims simulates no healing), tank survival
(threat only), AoE for Assassination, Subtlety and Survival (no AoE rotation
for those builds), raid gear (the sets are pre-raid), and settings other than
a raid's (the template's raid buffs and consumables are kept).

## Running it

**GitHub (the normal way):** Actions → **Sim weights** → Run workflow. Inputs:
the wowsims ref (default `master`), the EP precision, profile ids to sim only
some, and whether to commit the new `Profiles_Sim.lua` to the branch. The run
clones wowsims, generates its protos, builds this tool, sims every profile
(half an hour to an hour), writes `Profiles_Sim.lua` and a report (the run's summary),
lints, and uploads both as the artifact `sim-weights`. A profile whose setup
fails fails the run, so no half-done weights are taken.

**Releases** (`release.yml`) take the newest successful **Sim weights** run:
if its `Profiles_Sim.lua` differs from the repository's, the release commits it
to the default branch, so it stays the default, and packs it into the ZIP.

**Locally** (needs Go, `buf` and `protoc-gen-go`):

```
git clone https://github.com/wowsims/forever wowsims
(cd wowsims && buf generate proto --template '{"version":"v2","plugins":[{"local":"protoc-gen-go","out":"sim/core","opt":["Mgoogle/protobuf/descriptor.proto=google.golang.org/protobuf/types/descriptorpb"]}]}')
go mod tidy && go build -tags with_db -o simweights .
./simweights -wowsims wowsims -dry            # builds and checks every setup, no sims
./simweights -wowsims wowsims -out sim-weights.json
node apply.js sim-weights.json --report report.md
```

## Keeping it current

- A new or renamed build or gear set upstream: change the entry's paths in
  `config.json` (`-dry` shows what each entry resolves to).
- Templates: when the report notes many repairs, export the spec again from
  wowsims.com (Export → CLI, keep `raid.parties[0]` with its first player).
- Saved AoE rotations: from simbot's `templates/rotations/`, with their
  talents and target count.
