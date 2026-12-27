# Weights: the one way to update them

Every number in the addon that says what a stat or an effect is worth comes
from one of two places:

| What | Source of truth | In the addon |
|---|---|---|
| Simmed stat weights (damage, AoE, tank-threat and healer profiles) | `results/stat-weights.json` | `Weights/Profiles_Sim.lua` |
| Simmed trinket values (Use and proc effects) | `results/trinkets.json` | `Libs/LibForeverTrinketData-1.0/Data/SimValues.lua` |
| Simmed relic values (librams, idols, totems) | `results/relics.json` | `Libs/LibForeverTrinketData-1.0/Data/RelicSimValues.lua` |
| Simmed set bonus values | `results/setbonuses.json` | `Libs/LibForeverTrinketData-1.0/Data/SetSimValues.lua` |
| Simmed enchantment values (procs) | `results/enchants.json` | `Libs/LibForeverTrinketData-1.0/Data/EnchantSimValues.lua` |
| Simmed values of temporary weapon enchantments with procs (oils, poisons) | `results/enchantvalues.json` | `Libs/LibForeverTrinketData-1.0/Data/EnchantSimValues.lua`, beside the procs |
| Hand-made base profiles (tank survival, AoE without a rotation, everything a sim does not measure) | `Weights/Profiles_Core.lua`, `Weights/Profiles_<armor>.lua` | the same files |
| Hand-made item overrides, and set bonuses that change a class ability | `Weights/Overrides.lua` | the same file |
| Hand-made enchantment values (where no sim covers the spec) | `Scoring/EnchantBonus.lua` | the same file |
| Racials | `Weights/RaceBonus.lua` | the same file |

The five generated Lua files are written only by `update.js`, from the
results in this folder. Nobody edits them by hand, and no workflow writes them
any other way. The hand-made files are edited directly; they have no other
copy.

## Updating simmed numbers

1. **Sim.** Never on a workstation.
   - Stat weights: GitHub → Actions → **Sim weights** → Run workflow
     (`.github/workflows/sim-weights.yml`, the tool in `tools/simweights`).
     About 35 minutes for all profiles; `only` sims some of them. Every
     morning it runs by itself when the sim changed, on `Danpiel/forever`'s
     branch `healing`, and keeps one pull request from `data/weights-auto`
     with the newest weights.
   - Trinket, relic, set bonus and enchantment values: simbot's `trinkets`
     Job on hive (`scripts/trinkets.sh ids.txt sim-trinkets.json -iterations
     5000`, and the same with `-kind relic`, `-kind set`, `-kind enchant`
     with `-iterations 20000` and `-kind enchantvalue`, which sims the
     temporary enchantments of weapons). `ids.txt` is every trinket ID with a
     Use or proc effect in `Data/Trinkets.lua`; for relics, sets and
     enchantments an empty file sims all of them (every enchantment with a
     proc or with effect code in the sim).
2. **Take the result.** One command for any of them, any number at once:

   ```
   node tools/weights/update.js sim-weights.json sim-trinkets.json sim-relics.json sim-sets.json sim-enchants.json sim-enchantvalues.json
   ```

   It tells the six kinds apart by content, puts each into `results/`
   (stat weights by profile, values by spec: a run of a few profiles or specs
   replaces only those and keeps the rest), and writes the five Lua files
   again from all results. `--report report.md` writes the stat-weight report;
   `--date YYYY-MM-DD` is the day of a trinket, relic, set or enchantment run
   when it was not today. The Sim weights workflow runs this step itself and opens a pull
   request from a branch `data/weights-<run>` with the report as its text.
3. **Read the report** before taking the weights: the widest ± per profile,
   weights read below 0 (they go in as 0), each capped stat's points (below
   the cap they should not fall as the % rises; past it they should be near 0
   unless the stat still works there, as dual-wield hit and tanks' expertise
   do). A value that is an artefact of the sim goes into the profile's
   `handMade` in `tools/simweights/config.json` with its `why`.
4. **Check and commit.** `bash tools/check/all.sh`, then one commit with the
   results and the generated files together, on a branch
   `data/weights-YYYY-MM-DD`, as a pull request.

`node tools/weights/update.js` without a result writes the Lua files again
(after a change to `update.js` or to `handMade`). `--check` writes nothing and
fails when a generated file is not what the results give; CI and the release
run it, so a hand edit of a generated file, or results committed without
their Lua, do not pass.

To retire a profile or a spec, delete its entry from the results file and run
`update.js`. That is the only hand edit the results take.

## What goes into the addon

**Stat weights** (`Weights/Profiles_Sim.lua`): every simmed stat except the
survival ones (stamina, armor, defense, dodge, parry, block), which damage and
threat sims do not measure; healing power as a third of spell power, GSI's
rule for damage specs; hit and expertise as points `{ total %, weight }` that
`GSI_Config:ApplySimWeights` (`Weights/Profiles_Core.lua`) places on the
profile's caps. A weight the sim reads below 0 goes in as 0. Stats in a
profile's `handMade` are left out, so the hand-made value stays. A healer with
a `throughput` share in `config.json` takes the mix of its two sims, the
mana-paced one and the one with mana to spare, by that share
(`tools/simweights/README.md`, "Healers"); its result keeps both, so a new
share needs only `update.js`, no sim. Profiles are
written in `config.json`'s order. The file's `meta` is the run most profiles
come from; a profile from another run carries its own `meta`.

**Trinket and relic values**: per wowsims spec and item ID, the effect's DPS in
points of the spec's reference stat, rounded to 0.1. A spec whose template sims
to under 100 DPS is skipped (it says nothing about trinkets), and so are items
the sweep marked skipped; a relic counts only where the sim has code for its
effect (otherwise GSI reads its tooltip).

**Enchantment values**: the same, per wowsims spec and enchant ID (an item
link's enchant ID): what the enchantment's procs add beyond its own stats. Only
enchantments the sim has code for (or simbot's model of, marked `model` in the
results) count; for the others GSI keeps its hand-made value
(`Scoring/EnchantBonus.lua`). A simmed value takes the place of the hand-made
one for that spec; the hand-made value's survival part (Lifestealing's
Stamina) still counts beside it, and tanks scored for survival keep the
hand-made value.

**Temporary enchantment values** (`results/enchantvalues.json`, from
`-kind enchantvalue`): the temporary enchantments of weapons that the sim has
code for, by the enchant ID their item puts on (Data/Enchants.lua's `temp`
list in LibForeverItemData; `update.js` fails on an item it does not find
there). Such an enchantment states no stats, so its value is the whole of it:
on the main hand, against that hand without one of its kind, the template's
other consumables kept. Where the template has an off-hand weapon the run
sims each one there too, against the off hand without one of its kind and
the main hand's template enchantment on; that value is kept apart
(`offHand`), and GSI scores the off hand's row by it. The two differ most for
a rogue: Deadly Poison V is worth 63.8 attack power on the main hand and
334.5 on the off hand, Instant Poison VI 203.4 and 165.9. wowsims casts one
poison spell for both hands at the highest rank either carries, so each
hand's value holds for the template's poison on the other hand (Instant
Poison VI on the main hand, Deadly Poison IV on the off hand). The run's permanent enchantments
(each whole, its stats included) are not taken, and nor are oils and stones of
stats alone (Wizard Oil), which GSI scores by their stats. They go into
`EnchantSimValues.lua` beside the procs, marked temporary; an enchant ID in
both lists, or a spec whose two runs count in different stats, fails.

## Releases

A release packs the repository as the tag holds it: the addon and the weights
committed with it. It runs no sim, downloads no run and commits nothing. New
weights reach players by being merged before the tag.
