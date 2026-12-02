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
simmed. GSI's own weights are simmed on none of these sets (below).

## GSI's stat weights, simmed

First GSI's profile weights (`modules/profiles`) were held against the EP
presets of wowsims/forever (MIT), in GSI units and scaled on GSI's 1.00 stat.
The clearest finding: **weapon DPS was weighted 1.6-4x higher than the sim
says** in every melee and hunter profile, so GSI put high-DPS weapons above
better stat and proc weapons; haste was too high for most physical specs.

The weights now come from GSI's own sims. `tools/simweights` sims every damage
profile, the AoE profiles that have a rotation, and the tanks' threat profiles
with wowsims/forever's stat weights, each on the wowsims site's own build,
rotation, talents and pre-raid set for the spec (on no list's BiS set), and
writes `modules/profiles/Profiles_Sim.lua`, which puts them over the hand-made
profiles at load. [Its README](../simweights/README.md) has every setting and
the errors found and fixed on the way. The GitHub workflow **Sim weights** sims
them again, and each release takes the newest run's weights. A first try,
simbot's EP on wowtbc.gg's sets, was replaced; the README's first table lists
what it got wrong.

Current weights: Sim weights run 46803932396, wowsims d7a4d67 (1 December
2026). Hand-made → simmed, in GSI units against the profile's 1.00 stat. Hit
and expertise are their weight below the cap; what they are worth past it, and
where the sim puts the cap, go on the profile's caps (the run's report lists
every point).

| Profile | Weapon DPS | Off hand | Ranged | Hit | Crit | Haste | Expertise | Weapon skill |
|---|---|---|---|---|---|---|---|---|
| Arms | 12.2 → **7.71** | 0 |  | 14.8 → **23.74** | 13.6 → **14.9** | 10.5 → **4.92** | 11.4 → **8** | 3.2 → **6.39** |
| Fury | 9.2 → **4.87** | 4.6 → **1.64** |  | 14.5 → **23.66** | 12.8 → **15.54** | 11.4 → **8.41** | 13 → **11.69** | 3.2 → **4.84** |
| Protection Warrior (threat) | 4.2 → **2.38** | 0 |  | 14.5 → **18.47** | 11.5 → **9.37** | 11.4 → **4.21** | 13.5 → **33.18** | 3.2 → **2.78** |
| Protection Paladin (threat) | 4 → **5.83** |  |  | 14.5 → **49.65** | 10.85 → **24.93** | 10.2 → **21.16** | 11 → **46.97** | 2.4 → **16.31** |
| Retribution | 11.8 → **5.89** | 0 |  | 14.6 → **33.42** | 13.65 → **16.25** | 10.2 → **15.85** | 13.2 → **24.3** | 2.8 → **8.33** |
| Beast Mastery | 0.5 → **0.67** | 0.5 | 7.2 → **2.75** | 14.1 → **12.27** | 12.65 → **13.56** | 11.8 → **6.06** | – → **4.32** | 2.4 |
| Marksmanship | 0.4 → **0** | 0.4 | 8.6 → **3.37** | 15.4 → **14.12** | 14.5 → **11.96** | 12.4 → **6.88** | – → **0** | 2.6 |
| Survival (melee) | 8.5 → **4.52** | 4.65 → **1.11** | 0.5 → **0.23** | 13.9 → **24.33** | 13.85 → **15.53** | 10.6 → **8.28** | 12.9 → **18.6** | 2.5 → **4.78** |
| Assassination | 9.1 → **3.53** | 5.4 → **1.34** |  | 14.2 → **15.99** | 13.9 → **12.59** | 12.2 → **7.19** | 13.4 | 3.1 → **6.41** |
| Combat | 9.4 → **5.47** | 4.5 → **1.54** |  | 14.4 → **14.86** | 12.4 → **11.59** | 12.8 → **7.05** | 13.8 → **11.71** | 3.4 → **7.08** |
| Subtlety | 8.6 → **4.41** | 3.8 → **1.14** |  | 13.8 → **17.52** | 12.9 → **11.59** | 11.5 → **6.98** | 13.1 → **12.09** | 2.9 → **7.21** |
| Shadow |  |  |  | 14.9 → **12.19** | 11.1 → **13.43** | 12.8 → **0** |  |  |
| Elemental |  |  |  | 14.5 → **17.04** | 13.6 → **10.57** | 14.1 → **14.23** |  |  |
| Enhancement | 11.4 → **6.56** | 0 |  | 14.7 → **35.62** | 13.9 → **18.27** | 11.8 → **11.44** | 13.6 → **22.66** | 2.9 → **13.62** |
| Arcane |  |  |  | 14.2 → **18.07** | 11.4 → **9.43** | 13.6 → **19.42** |  |  |
| Fire |  |  |  | 14.6 → **18.29** | 14.5 → **11.97** | 12.7 → **10.3** |  |  |
| Frost |  |  |  | 14.1 → **18.12** | 12.6 → **10.01** | 13.4 → **11.11** |  |  |
| Affliction |  |  |  | 14.3 → **6.58** | 12.4 → **10.79** | 12.9 → **4.59** |  |  |
| Demonology |  |  |  | 13.6 → **14.11** | 11.2 → **8.48** | 11.5 → **6.7** |  |  |
| Destruction |  |  |  | 14.7 → **13.1** | 12.85 → **9.97** | 13.2 → **7.63** |  |  |
| Balance |  |  |  | 14.3 → **11.4** | 13.65 → **9.71** | 13.15 → **10.05** |  |  |
| Feral Cat | 8.3 → **3.55** | 0 |  | 13.2 → **8.56** | 13.2 → **12.49** | 8.4 → **4.17** | 12.8 → **8.66** | 3.1 → **7.01** |
| Feral Bear (threat) | 5.5 → **6.36** |  |  | 14 → **14.78** | 12 → **10.35** | 11.5 → **4.77** | 13.5 → **26.89** | 2.8 → **4.24** |
| Arms AoE | 14.8 → **7.58** | 0 |  | 8 → **22.33** | 15.5 → **12.64** | 10.2 → **7.3** | 10.5 → **10.56** | 2.5 → **3.48** |
| Fury AoE | 10.8 → **5.18** | 4.8 → **1.59** |  | 8.2 → **16.69** | 15.8 → **12.08** | 11 → **7.43** | 11.5 → **16.33** | 2.8 → **2.74** |
| Retribution AoE | 8.5 → **5.89** | 0 |  | 8 → **39.94** | 13 → **18.73** | 10.5 → **21.89** | 12 → **23.01** | 2.4 → **6.46** |
| Beast Mastery AoE | 0.5 → **0.13** | 0.5 | 13.5 → **2.46** | 7.5 → **17.72** | 12.6 → **14.85** | 11.2 → **8.48** | – → **2.49** | 2 |
| Marksmanship AoE | 0.4 → **0.12** | 0.4 | 15.2 → **2.71** | 7.5 → **16.91** | 15.5 → **13.32** | 10.8 → **10.1** | – → **0.83** | 2.2 |
| Combat AoE | 10.2 → **5.78** | 5 → **1.72** |  | 8.5 → **13.71** | 15.8 → **11.09** | 12 → **8.19** | 11 → **11.78** | 3 → **5.2** |
| Shadow AoE |  |  |  | 7.5 → **7.63** | 13.2 → **12.82** | 12.5 → **3.29** |  |  |
| Elemental AoE |  |  |  | 7.5 → **22.2** | 14.5 → **15.34** | 12.2 → **0** |  |  |
| Enhancement AoE | 11.8 → **6.54** | 0 |  | 8 → **49.56** | 14.8 → **23.84** | 11.5 → **18.13** | 11 → **24.41** | 2.4 → **7.14** |
| Arcane AoE |  |  |  | 7.5 | 13.8 → **16.53** | 12.5 → **7.44** |  |  |
| Fire AoE |  |  |  | 7.5 | 15.5 → **11.05** | 12 → **3.62** |  |  |
| Frost AoE |  |  |  | 7.5 | 14.2 → **24.15** | 11.5 → **0** |  |  |
| Affliction AoE |  |  |  | 7.5 → **37.86** | 13.5 → **24.41** | 12.8 → **6.76** |  |  |
| Demonology AoE |  |  |  | 7.5 → **63.95** | 14 → **54.11** | 12.2 → **8.52** |  |  |
| Destruction AoE |  |  |  | 7.5 → **56.79** | 14.8 → **46.19** | 12.5 → **11** |  |  |
| Balance AoE |  |  |  | 7.5 → **15.47** | 11.8 → **14.85** | 13.8 → **14.65** |  |  |
| Feral Cat AoE | 9.5 → **2.23** | 0 |  | 8 → **7.05** | 15.5 → **8.53** | 11.2 → **3.5** | 10.5 → **6.03** | 2.6 → **3.81** |

Still hand-made: healers, the tanks' survival profiles, the AoE profiles of
Assassination, Subtlety and Survival, the mages' AoE hit (the sim reads it as
worth nothing, an artefact: see the README), and the stats the damage sims do
not weigh (stamina, armor, defense, dodge, parry, block).

## Does GSI's own ranking match the BiS lists?

Every BiS pick of the best simmed set of each damage spec (and of the wowtbc.gg
and Wowhead sets) was ranked among all the catalog's gear of its slot that the
class can use and can have now, by the Recommendations tab's quick score:
catalog stats times the profile weights, weapon DPS times its weight. That
score has no set bonuses, procs or trinkets, and no caps: GSI's full score in
the game caps hit and expertise against what you wear. So it is shown two
ways: with hit and expertise at their weight below the cap (a character short
of it), and at their weight past it (a character at the cap). The BiS sets sit
at the cap but need hit items to get there, so for them the answer lies
between the two.

| BiS picks | Picks | GSI's #1, hand-made → simmed | GSI's top 3 | At the cap: #1 | At the cap: top 3 |
|---|---|---|---|---|---|
| best simmed set, armor and jewelry | 236 | 47% → 48% | 73% → 69% | 33% → 31% | 51% → 51% |
| best simmed set, weapons | 45 | 13% → 20% | 38% → 40% | 11% → 16% | 31% → 36% |
| wowtbc.gg, armor and jewelry | 240 | 38% → 36% | 62% → 59% | 27% → 25% | 43% → 44% |
| wowtbc.gg, weapons | 53 | 25% → 38% | 47% → 51% | 13% → 25% | 30% → 38% |
| Wowhead, armor and jewelry | 240 | 39% → 38% | 64% → 63% | 30% → 27% | 45% → 44% |
| Wowhead, weapons | 51 | 18% → 33% | 47% → 51% | 14% → 24% | 35% → 43% |

So the simmed weights move GSI's weapon picks toward the BiS sets in both
views and leave armor about where it was: they are not built to reproduce the
lists, and do not. Of the 281 picks of the best simmed sets, 123 are GSI's #1
short of the cap; of the other 158:

- 59 are pieces of a set whose other pieces are in the same BiS set (Tier 0.5,
  Devilsaur, Feralheart, Five Thunders, Sorcerer's ...): their bonus is not in
  the stats, GSI's full score counts it once you wear pieces;
- 26 are GSI's 2nd or 3rd;
- 13 have a proc or Use effect the stats do not show;
- 11 lose to PvP rank gear (Premier ...) that the lists leave out;
- 49 are 4th or lower by stats alone. Most lose to an item with hit, which
  this score values as if the character were short of the cap: Don Julio's
  Band over the physical specs' rings, Ironbark Staff over the casters' staves,
  Battleborn Armbraces over Vambraces of the Sadist for Arms, Star of Mystaria
  and Beads of Ogre Might over necks, Warden's Signet of Brilliance over
  warlock and Balance rings. In the game GSI stops counting hit at the cap.
