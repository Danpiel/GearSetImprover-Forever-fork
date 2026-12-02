# WoW Forever BiS lists: sources compared (2 December 2026)

How the public pre-raid Best in Slot lists of WoW Forever compare, which of
them a sim confirms, and what that showed about GearSetImprover's stat weights.
The Recommendations tab ranks by GSI's own score, not by any of these lists;
the lists are the yardstick the weights were checked against.

## The sources and where their lists come from

| Source | Specs | Alternatives per slot | Who and how | Notes |
|---|---|---|---|---|
| [Wowhead](https://www.wowhead.com/forever/guide/classes/warrior/fury/bis-gear) | 28 | 3-10, BiS/Great/Good words | Named class writers per guide. Method differs by guide: the warlock guides sim every slot with a full raid setup, the feral tank guide uses the wowsims bear sim, several writers say in comments they use WoWSims; the Fury guide still calls itself completely speculative. | Most copied: overgear.com matches it in 84% of picks. |
| [wowtbc.gg](https://wowtbc.gg/warcraftforever/bis-list/fury-warrior/) | 28 (+2) | about 10, each with an "estimated value vs BiS" in % | Anonymous. Each list carries a `simmed` flag (false for the 5 healer lists) and asks readers for "a list that sims better"; the tool is not named. A "Realistic" variant without epics. | Upstream of conquestcapped.com (says so on 8 pages, 67% same picks) and of the CurseForge addon "WoW Forever BiS Gear". No terms of use found. |
| wowsims/forever presets | 26 | none (one set) | The sim's class maintainers (git history: e.g. Warrior Pre-BiS "searched again" by sim, Hunter sets from the hunter guide). MIT. | Healer sets are dev-only or missing. |
| [Col-Verger/forever-bis](https://github.com/Col-Verger/forever-bis) | 21 (18 DPS) | yes, sim delta and error per option | Per-slot searches with WoWSims Forever, daily re-sim, sim commit in the data. | No licence (all rights reserved by default). No assassination/subtlety, healers taken from Wowhead. |
| [mythicsim.com](https://mythicsim.com/wow-forever/bis) | 28 (+12) | up to 5, sim DPS delta | Own Rust engine ported from a wowsims fork, 10k iterations, reference build per spec. Its per-slot deltas reproduce in wowsims (Fury head -1.67/-1.69/-2.15% there, -1.90/-1.90/-2.23% in wowsims; legs tie/-0.64/-0.77% vs +0.01/-0.59/-0.70%). | Terms forbid scraping or mirroring its rankings without written permission. |
| [wowforeverbislist.com](https://wowforeverbislist.com/) | 28 (+8) | names | Anonymous; a program scores Wowhead's item data daily with WoWSims stat weights and builds a set with caps and set bonuses. | Its stat priorities look odd (Fury: hit last). |
| [infinitysims.org](https://infinitysims.org/bis/) | 25 | yes | One developer; optimizer over weights from its own WoWSims-based sim. | 110 of 333 picks are phase 2 (not in the game now). |
| [timesaver.gg](https://timesaver.gg/tools/wow-forever/bis) | 27 | yes, "% of BiS" | Boosting shop. Not a sim: items scored with weights made from Icy Veins/Wowhead stat priorities; the % is a weight-score ratio. | Assassination picks a mace off hand for Mutilate. |
| conquestcapped.com | 29 | yes | Named writers of a boosting shop; sets "based on" wowtbc.gg. | |
| overgear.com | 28 | one | One named writer; no method stated. | 84% the same as Wowhead; Assassination empty. |
| frostyboost.com | 29 | one | One named writer (PvP player); no method. | 17 phase 2 picks, other classes' items (Forest's Embrace on paladins). |
| wowbuildsforever.com, theforeverera.com | 26, 28 | some | Fan sites, no method / own weights over blue items. | theforeverera: 31 phase 2 picks. |
| woweternity.com | 18 | none | Claims "10,000 Monte Carlo simulations". | Every page shows the same Fury Warrior gear, also on mage and priest pages; invented item names. |
| expcarry.com | (29) | none | Editorial team. | No per-slot lists at all. |

## The check: every source's BiS set simmed the same way

Each source's BiS set was simmed in wowsims/forever (simbot-hive's engine and
spec templates, wowsims commit b86b443): the same talents (the wowsims preset
of the spec), race, enchants (the preset's, slot by slot), consumables, buffs
and rotation for every source, 20,000 iterations. An item the sim database
does not have, or that cannot be had now (phase 2, a closed raid, a raid
opening on 9 December), was replaced by the preset's item of the slot, so a
list neither loses nor gains by it; sets that still had such items are counted
apart. Tanks (TPS) and healers (no sim) are not in the averages.

| Source | Specs simmed | Avg % of the best clean set | Best set | Within 1% | Worst |
|---|---|---|---|---|---|
| Col-Verger/forever-bis | 18 | 99.6 | 14 | 16 | 95.8 |
| wowsims presets | 20 | 97.7 | 2 | 7 | 93.8 |
| wowforeverbislist | 20 | 96.9 | 1 | 2 | 91.3 |
| **wowtbc.gg** | 20 | **96.6** | 1 | 4 | **94.7** |
| Wowhead | 20 | 96.4 | 3 | 6 | 86.7 |
| mythicsim | 20 | 96.1 | 1 | 2 | 87.1 |
| conquestcapped | 20 | 95.0 | 1 | 4 | 82.5 |
| overgear | 20 | 89.4 | 1 | 5 | 8.4 |
| wowbuildsforever | 18 | 88.7 | 0 | 0 | 78.0 |
| timesaver | 18 | 84.7 | 0 | 0 | 32.9 |

The sim-built lists (Col-Verger, the wowsims presets) win, partly because
they were found with these same talents and rotations; mythicsim builds for its
own reference builds and loses some of that here. wowforeverbislist, wowtbc.gg
and Wowhead are within 0.5% of each other on average.

A wowtbc.gg spot check in wowsims: its Fury neck values (0, -0.5, -1%) match
(-0.05, -0.47, -0.74%), the head order matches but its gaps are smaller
(-1.5/-2% vs -2.5/-3%), and one legs value disagrees (+0.5% there, -0.96% in
wowsims, the Devilsaur set bonus).

## Which list to trust

The sim-built lists win: Col-Verger's per-slot WoWSims searches and the
wowsims presets. They cannot be shipped in an addon as they are (Col-Verger has
no licence, mythicsim's terms forbid mirroring, the presets are one set with no
alternatives). Of the hand-made ones with every spec and ranked alternatives,
wowtbc.gg has the best worst case; it is anonymous and its healer lists are not
simmed. The weights below were simmed on wowtbc.gg's sets.

## GSI's stat weights, from EP simmed on the BiS sets

First GSI's profile weights (`modules/profiles`) were held against the EP
presets of wowsims/forever (MIT), in GSI units and scaled on GSI's 1.00 stat.
The clearest finding: **weapon DPS was weighted 1.6-4x higher than the sim
says** in every melee and hunter profile (Fury main hand 9.2 against 4.8 simmed
on its BiS set, Arms 12.2 against 7.6, Retribution 11.8 against 5.9, rogues
8.6-9.4 against 4-5.5, hunters' ranged DPS 7.2-8.6 against 1.7-3.3), so GSI
put high-DPS weapons above better stat and proc weapons; haste was too high for
most physical specs. The presets themselves lag the sim in places (the Fury
preset values hit at half of what the sim gives on the Fury BiS set), so the
weights were simmed again.

**How.** simbot `weights` (EP, each stat simmed above and below, to within
±0.07 of the reference stat at 90%) on every spec's wowtbc.gg BiS set, with the
same talents and enchants as the comparison above. It ran on hive, the guild sim server's cluster: a one-off
indexed Job with the server's image, wowsims/forever commit 6fc57db
(1 December 2026), 22 damage specs and Feral Bear, about 6 minutes in all.

**What changed** (`modules/profiles`, effective from GSI_Config.Stand
2026-12-02):

- The single-target profile of every damage spec and the threat profile of
  the three tanks take the simmed EP for every stat the sim weighs, scaled so
  the profile's 1.00 stat stays 1.00. Threat profiles take the TPS EP.
- Hit and expertise are only raised, never lowered: a set at or near its cap
  reads low there (Arms simmed hit 0.49), and GSI's caps already zero what is
  above the cap. They went up for Retribution (hit 29.4, expertise 21.8),
  Enhancement (hit 32.1, expertise 22.6) and the tanks' expertise.
- Hunters: simbot's EP does not weigh weapon DPS for them, so their weapon
  DPS comes from the wowsims presets (Weave for Beast Mastery, Turret for
  Marksmanship). GSI's Survival profile is a melee profile while the sim's SV
  build weaves, so Survival takes only the Melee preset's weapon DPS (4.86,
  off hand 1.18, ranged 0.27).
- Not changed: healers (wowsims sims no healing), the tanks' survival
  profiles, the AoE profiles, and stats the damage sims do not weigh (stamina,
  armor, defense, dodge, parry, block). Assassination and Subtlety were simmed
  with the template's rotation (simbot has no site build for those trees), so
  their numbers are the least sure.

| Spec | Weapon DPS | Off hand DPS | Ranged DPS | Hit | Crit | Haste | Expertise |
|---|---|---|---|---|---|---|---|
| warrior/arms | 12.2 → **7.37** | 0 |  | 14.8 | 13.6 → **14.84** | 10.5 → **7.79** | 11.4 |
| warrior/fury | 9.2 → **4.84** | 4.6 → **1.7** |  | 14.5 | 12.8 → **13.88** | 11.4 → **9.06** | 13 |
| warrior/protection (threat) | 4.2 → **2.23** | 0 |  | 14.5 | 11.5 → **9.04** | 11.4 → **3.76** | 13.5 → **32.31** |
| paladin/protection (threat) | 4 → **5.38** |  |  | 14.5 → **17.56** | 10.85 → **24.77** | 10.2 → **18.78** | 11 → **46.96** |
| paladin/retribution | 11.8 → **5.89** | 0 |  | 14.6 → **29.37** | 13.65 → **14.76** | 10.2 → **12.99** | 13.2 → **21.78** |
| hunter/beast-mastery | 0.5 | 0.5 | 7.2 → **1.69** | 14.1 | 12.65 → **12.7** | 11.8 → **6.97** | – → **5.05** |
| hunter/marksmanship | 0.4 | 0.4 | 8.6 → **3.29** | 15.4 | 14.5 → **11.84** | 12.4 → **8.24** |  |
| hunter/survival | 8.5 → **4.86** | 4.65 → **1.18** | 0.5 → **0.27** | 13.9 | 13.85 | 10.6 | 12.9 |
| rogue/assassination | 9.1 → **3.7** | 5.4 → **1.65** |  | 14.2 | 13.9 → **13.09** | 12.2 → **6.95** | 13.4 |
| rogue/combat | 9.4 → **5.46** | 4.5 → **1.66** |  | 14.4 | 12.4 → **11.71** | 12.8 → **7.44** | 13.8 |
| rogue/subtlety | 8.6 → **4.19** | 3.8 → **1.09** |  | 13.8 | 12.9 → **11.64** | 11.5 → **7.81** | 13.1 |
| priest/shadow |  |  |  | 14.9 | 11.1 → **14.08** | 12.8 → **1.45** |  |
| shaman/elemental |  |  |  | 14.5 | 13.6 → **10.14** | 14.1 → **8.03** |  |
| shaman/enhancement | 11.4 → **6.33** | 0 |  | 14.7 → **32.05** | 13.9 → **17.63** | 11.8 → **11.02** | 13.6 → **22.61** |
| mage/arcane |  |  |  | 14.2 → **14.27** | 11.4 → **9.81** | 13.6 → **19.63** |  |
| mage/fire |  |  |  | 14.6 → **14.88** | 14.5 → **10.78** | 12.7 → **9.94** |  |
| mage/frost |  |  |  | 14.1 → **14.24** | 12.6 → **9.54** | 13.4 → **10.48** |  |
| warlock/affliction |  |  |  | 14.3 | 12.4 → **10.25** | 12.9 → **4.26** |  |
| warlock/demonology |  |  |  | 13.6 | 11.2 → **8.12** | 11.5 → **6.64** |  |
| warlock/destruction |  |  |  | 14.7 | 12.85 → **8.89** | 13.2 → **7.35** |  |
| druid/balance |  |  |  | 14.3 | 13.65 → **8.71** | 13.15 → **8.73** |  |
| druid/feral-dps | 8.3 → **3.59** | 0 |  | 13.2 | 13.2 → **11.45** | 8.4 → **4.38** | 12.8 |
| druid/feral-tank (threat) | 5.5 → **6.36** |  |  | 14 | 12 → **10.53** | 11.5 → **4.54** | 13.5 → **26.32** |

Per spec, every stat and its old value: the profiles diff of this change.

## Does GSI's own ranking match the BiS lists?

Every BiS pick of the best simmed set of each damage spec (and of the wowtbc.gg
and Wowhead sets) was ranked among all the catalog's gear of its slot that the
class can use and can have now, by the Recommendations tab's quick score:
catalog stats times the profile weights, weapon DPS times its weight. That
score has no set bonuses, procs, hit caps or trinkets (GSI's full score in the
game has set bonuses and its proc overrides), so it is the stats-only part of
the answer.

| BiS picks | Picks | GSI's #1, old → new weights | GSI's top 3, old → new |
|---|---|---|---|
| best simmed set, armor and jewelry | 236 | 47% → 47% | 73% → 76% |
| best simmed set, weapons | 45 | 13% → 20% | 38% → 51% |
| wowtbc.gg, armor and jewelry | 240 | 38% → 38% | 62% → 64% |
| wowtbc.gg, weapons | 53 | 25% → 32% | 47% → 51% |
| Wowhead, armor and jewelry | 240 | 39% → 38% | 64% → 67% |
| Wowhead, weapons | 51 | 18% → 27% | 47% → 53% |

So the new weights move GSI's picks toward the BiS sets, most for weapons, but
they do not reproduce them. Of the 281 picks of the best simmed sets, 120 are
GSI's #1 with the new weights; of the other 161:

- 61 are pieces of a set whose other pieces are in the same BiS set (Tier 0.5,
  Devilsaur, Feralheart, Five Thunders, Sorcerer's ...): their bonus is not in
  the stats, GSI's full score counts it once you wear pieces;
- 39 are GSI's 2nd or 3rd, mostly within a point or two;
- 20 lose to PvP rank gear (Premier ...) that the lists leave out;
- 11 have a proc or Use effect the stats do not show;
- 30 are 4th or lower by stats alone, mostly rings (Cutthroat's Signet,
  Channeler's Ring behind Don Julio's Band, Warden's Signet of Brilliance),
  items valued for hit a capped set does not need (Battleborn Armbraces over
  Vambraces of the Sadist for Arms), and the Survival hunter, whose GSI profile
  is a melee one while the best simmed SV set weaves.
