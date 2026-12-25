# Architecture

GearSetImprover Forever scores gear for WoW Forever (client 1.60.1, Interface
16001) and picks the best set from what a character has. This page says where
things live, in what order they load, what may depend on what, and how data
gets into the addon. The rules that follow from it are in `AGENTS.md`.

## Layout

The repository root is the addon folder: the game loads `GearSetImprover.toc`
from it, and a release is cut from it.

| Path | What it holds | In a release |
|---|---|---|
| `GearSetImprover.toc` | Metadata and the load order. The only list of what the client loads. | yes |
| `GearSetImprover.lua` | Entry point: events, slash commands, starts the modules on `PLAYER_LOGIN`. | yes |
| `Core/` | Foundation: logging, item-data availability, configuration and defaults, class and spec metadata, talents. | yes |
| `Weights/` | What stats and effects are worth: hand-made profiles, simmed weights, racials, item overrides. Data, almost no logic. | yes |
| `Scoring/` | The engines: active weights, tooltip parsing, caps, enchants, sockets, set bonuses, item score, set optimization, comparison, the best set to get, the best enchantments. | yes |
| `Features/` | What the player sees or triggers outside the main window: tooltip lines, bag and merchant overlays, toasts, minimap button, equipping, macros, spec sets, clean-up, the wish list. | yes |
| `UI/` | The main window: design system (`UI_Shared.lua`), shell, tabs (the settings are one of them), modals. | yes |
| `Locales/` | Translations of the addon's own texts, one folder per language (`Locales/README.md`). | yes |
| `Libs/` | Embedded libraries with generated game data: `LibForeverItemData-1.0` (sets, item stats, gear catalog, enchantments), `LibForeverTrinketData-1.0` (trinkets, the Use and proc effects of other gear, simmed values, BiS lists), `LibForeverLoot` (dungeons, raids, their bosses and what each drops, with the chances players saw: a copy of a release of its own repository), `LibStub`; and one without data, `LibDanpielUI` (the settings window several addons share, `/daddons`: a copy of its own repository, https://github.com/Danpiel/LibDanpielUI; GSI's page in it is `UI/UI_SharedSettings.lua`). | yes, with their licences, without READMEs |
| `Fonts/`, `Textures/` | Assets the code names. | yes |
| `tools/` | Development only: checks, the weights tool, the sim tool, data generators, localization, release packer. | no |
| `docs/` | This page. | no |
| `.github/workflows/` | CI, the sim run, the release. | no |

## Layers

```
Core  <  Weights  <  Scoring  <  Features, UI        GearSetImprover.lua wires them
```

A layer uses the layers below it. Modules are global tables (`GSI_Config`,
`GSI_ItemScore`, `GSI_UI`, ...); a table belongs to the folder of the file that
creates it. `Features` and `UI` are one level: both build what the player
sees, share the `GSI_UI` table, and use the widgets of `UI/UI_Shared.lua`.

Two things follow:

- **Load order is dependency order.** The TOC lists the files so that
  everything a file needs when it loads is already above it. A new file goes
  into its layer's block, after what it needs.
- **A lower layer does not name a higher one.** Where the code already does
  (14 places, the list is `KNOWN` in `tools/check/layers.js`), it is a
  run-time notification ("the weights changed, refresh"), guarded so that it
  works without the higher layer: `if GSI_UI and GSI_UI.Refresh then ... end`.
  The check fails on a new one. The way out is to move the code up, or to let
  the higher layer ask.

What each layer holds:

**Core**: `Logger` (decision log for export), `ItemData` (does the client have
an item's data yet), `Config` (defaults, constants, shared helpers),
`ClassicData` (classes, the 28 specs, slots), `TalentIntegration` (invested
talents through `C_Traits` / `C_ClassTalents`).

**Weights**: `Profiles_Core` (which profile a spec and mode use, profile
lookup and registration, the tanks' defense weights derived from their avoidance
weights, `ApplySimWeights`), `Profiles_Plate` / `Mail` / `Leather` / `Cloth` (the
hand-made profile of every spec and mode), `Profiles_Sim` (generated: simmed
weights laid over the hand-made ones at load), `RaceBonus` (racials),
`Overrides` (hand-made values of procs and special effects, by item ID, and
of set bonuses that change a class ability, by set ID and piece count:
`GSI_Overrides.Sets`), `ScoreScale` (generated: what each spec's best sets come
to by GSI's score, in each mode).

**Scoring**: `StatWeights` (the weights in force: profile, custom values,
race, talents), `TooltipScanner` (stats from tooltips in any client language),
`TooltipCache` (the scores' revision: the number the score caches follow; no
tooltip line is kept), `CapMath` (hit and expertise caps and tiers), `EnchantBonus`
(what an enchantment gives: the generated stats, hand-made values for procs
and threat; a proc whose worth
depends on the class and talent tree, as Insight's, by spec; where simbot's
enchant sweep simmed a proc for the spec, `EnchantSimValues`, the sim in place
of the hand-made value; each stat for the spec: healing beside spell damage
only for healers, attack speed, crit or hit of some attacks only for the specs
whose attacks they are),
`SocketBonus`, `SetBonus`, `ItemScore` (one item's score, in the gear worn or,
with `CalculateIn`, in a saved set; hit, defense and expertise from talents are
those of the talent group that plays the spec, `GSI_StatWeights:GetSpecTalents`),
`OptimizationEngine` (the best set across slots), `ScoreColor` (how high a
set's score is for its spec, as an item quality), `CompareEngine` (an item
against what is worn), `SetPlanner` (the best whole set out of gear not owned
yet, for Gear to get: a search over the candidates of every slot, a few
milliseconds a frame, scored as one set with caps and set bonuses; with a stat
goal each missing point has a price in score, raised until the goal is reached),
`EnchantAdvisor` (the enchantments that fit the gear worn, best first, and
the temporary ones of the weapons worn (stones and oils; firestones,
spellstones, scrolls of imbue, poisons), each scored for the hand it goes on
where simbot simmed the off hand apart, what their reagents cost (for an item a quest
gives, what the quest asks for): Auctionator's last scan, vendors' prices, and
the two picks for each item: the best one, and a cheaper one that keeps at
least half of its gain; for the whole list of an item also what the score has
nothing for and what comes from raids Forever has not opened, `ph = 2` in the
data, which is never a pick).

**Features**: `TooltipHook`, `ItemOverlay`, `UpgradeToast`, `MinimapButton`,
`SideTab`, `MerchantOverlay`, `JunkTab`, `EquipManager`, `MacroPresets`,
`SpecSets` (the sets of each spec; for a druid who turns it on in Settings,
the set Cat, Bear and Moonkin Form each put on when the druid shifts, chosen
per character on the Sets page, `GearSetImproverDB.formSets`), `WishList` (the
items starred in Gear to get, per character in
`GearSetImproverDB.wishlist`: the list on screen, the glow on a wished item in
the loot and roll windows, the message once it is yours, the search in
Auctionator). An entry keeps the name and the sources it was starred with, so
the list on screen needs neither the catalog nor LibForeverLoot's item index.
`InspectScore` (the score of the gear another player wears, on their tooltip
while the mouse is over them, for the spec their talents play: their gear and
talents come from an inspect GSI asks the game for without the inspect window,
paced so the server answers it and other inspects; kept per player for five
minutes; Settings > General > Other players turns it off).

**UI**: `UI_Shared` (design system), `UI_Style` (the two window styles),
`UI` (shell and routing),
`UI_Tab_Gear` / `Recs` / `Weights` / `Macros` / `Settings` (one file per tab;
Clean-up is `Features/JunkTab`), `UI_SpecCards`, `UI_Modals`. The addon's
settings are the Settings tab of the window; the game's Options window and
other addons' panels show none of them.

Gear to get can look at gear for another level than the character's (the level
range, `GearSetImproverDB.levelRanges`, per character). It calls the engines
through `GSI_ClassicData:AtLevel(level, fn, ...)`, and what depends on the level
there (armor type, Dual Wield, base defense) reads `GSI_ClassicData:GetLevel()`
instead of `UnitLevel`; a cache of such values has the level in its key. The
level holds for that call only, so nothing else of the addon sees it. The stat
goal (`GearSetImproverDB.statGoals`, per character and spec) is counted by
`EvaluateSetup`'s `countStat`.

Another player's gear is scored by the same engines (`Features/InspectScore`):
`GSI_ClassicData:AsCharacter(who, fn, ...)` puts that character in the
player's place for one call. `GetPlayerClass`, `GetLevel`, `GetRace`,
`GSI_StatWeights:GetActiveSpecIndex` and `GSI_TalentIntegration:GetSnapshot`
then answer for it (its talents are the ones read when its inspect came,
`ReadInspectSnapshot`), and the optimizer's cap baseline counts only its
talents, race and level: the client's hit and defense are the player's.
Enchantments follow one rule in every score, the player's and another's: "Ignore
item enchants", asked through `GSI_EnchantBonus:Counted`. The engines' caches do not say whom they were filled for, so
`GSI_OptimizationEngine:EvaluateFor` puts the player's aside while it runs.
Code reached from `EvaluateSetup` reads the character through `ClassicData`,
not from the "player" unit.

The window has two styles, Flat (GSI's own) and Blizzard (the game's buttons,
check boxes, slider and window border), chosen on the Settings tab and saved
in `GearSetImproverDB.windowStyle`. Frames are skinned when they are built, so
a change takes effect at the next login or reload. Code that draws a frame
calls the skin functions of `UI_Shared` (`SkinFrame`, `SkinButton`,
`SkinCheckbox`, `SkinSlider`, `CreateText`, `CreatePill`) and takes colours
from `GSI_UI.THEME`; it does not test the style itself. A frame built at file
scope is built before the saved style is known: the skin functions keep such
calls and make them again at login when the style is not Flat.

The window is moved by its header and resized by the grip in its bottom right
corner, from 940 x 660 (the size the tabs are laid out for, 748 x 605 for a
tab) up to the screen. Its size and place are saved in
`GearSetImproverDB.window`, which is account-wide, and put back, within the
screen, when the window first opens in a session; Settings > General resets
them. The client's own per-character layout cache is turned off for it. A tab
fills a wider or taller window by anchoring to both sides: a list's scroll
child follows the scroll frame's width (`GSI_UI:FitScrollChild`) and its rows
are anchored to both of its sides, while controls in a row keep their place.
What has a fixed composition keeps its size: the Gear tab's character window
layout stays in the middle, the macro cards take as many columns as fit.

Text is drawn at its style's size times the player's text size (90% to 140%,
`GearSetImproverDB.textScale`, account-wide; Settings > General > Window).
Every font that `CreateText`, `ApplyFont`, `SkinButton`, `SkinEditBox`, the
shared font objects and the upgrade toast's font helper set goes through
`GSI_UI:SetTextFont`. That function keeps each text weakly with its font, size
and outline, so a new text size sets them all again at once, and login does
the same for the texts made before the saved value was loaded. Frames keep
their sizes; a badge or button that fits its text measures it again when it
next shows one. Item tooltips and the ratings on bag items are not GSI's
windows and keep their own sizes.

The Gear tab has two layouts: as the character window (the default) and a list
with a row per slot, chosen on the Settings tab and saved in
`GearSetImproverDB.gearLayout`. Each is a frame over the tab, built when it is
first shown; a change shows at once, without a reload.
In both layouts, each slot has an item-bound lock that cycles between
unlocked, current-build, and all-build states. A current-build lock retains its
item target across specialization changes and suggests that item when it is
available, even when it scores lower for the active build. That specific
suggestion can be equipped directly; `Equip All` still skips locked slots. In
the list layout, clicking a slot's item toggles its bag-item dropdown; clicking
a listed item equips it.

`UI_Modals` also has What's new: the changes of the version in a line each,
with an icon. Its version (`WHATS_NEW_VERSION`) is raised and its lines are
rewritten with each release that has news for players. It opens by itself at
the first login with that version on the account (`GearSetImproverDB.whatsNewSeen`;
a first install gets the quick guide instead), and from the What's new button
above Help in the sidebar or `/gsi whatsnew`.

State that outlives a session is in the SavedVariables `GearSetImproverDB`
(settings, custom weights, per-character sets) and `GearSetImproverLog`.

## How a score is made

```
item link ──> TooltipScanner + client API ──> stats
                                              │
Weights/Profiles_* (+Sim) ─┐                  │
custom weights, race, ─────┼─> StatWeights ───┼─> ItemScore ──> OptimizationEngine / CompareEngine
talents                    │                  │        │
Weights/Overrides ─────────┘                  │        └──> TooltipHook, ItemOverlay, UpgradeToast, tabs
LibForeverItemData (stats by ID, sets) ───────┤
LibForeverTrinketData (effects, sim values) ──┘
```

Use and proc effects are averaged into a rate over a fight by
`LibForeverTrinketData` (a Use every cooldown, a proc every PPM or chance per
hit, cast or hit taken, its internal cooldown as a floor) and valued by
`ItemScore` in the profile's own points: damage per second as attack or spell
power, healing as healing power for healers and as survival for the others,
mana as MP5, stats up part of the time as that share of the stats. This holds
for trinkets (`lib.Trinkets`) and for the other gear (`lib.Gear`). A gear
proc counts only for the specs that make its trigger: weapon hits for the specs
that fight with that weapon (a ranged one only for hunters, a melee one not for
Beast Mastery and Marksmanship), spell casts for casters and healers, hits
taken for tanks; healers and simmed trinkets get no damage. An item in
`Weights/Overrides.lua` takes its override instead, and effects without a
number (summons, stuns, slows) are worth nothing.

Set bonuses count in `SetBonus` for every piece count the set has a bonus at,
so a partial set is scored like a whole one, in the optimizer
(`EvaluateSetup`, and through it the Recommendations tab's score) and in the
next piece's tooltip line. The tab's quick first pick adds the bonus a
candidate would complete with the pieces worn (`GetNextPieceScoreByID`, by the
set ID the catalog keeps for each piece). A bonus's stats count as an item's
stats; its procs (`effects` on a bonus in `LibForeverItemData`'s `Sets.lua`)
like gear procs, with the triggers of the spec; a bonus that changes a class
ability (a cooldown, a cost, a percent on one spell) by its hand-made value per
spec in `GSI_Overrides.Sets`: percent damage or healing, resources per second, or
stat equivalents, each with the reasoning behind its number. A bonus with
neither is worth nothing.
Where simbot has simmed the bonus for the spec (`SetSimValues`, the bonus
whole in points of a reference stat), the sim takes the place of both: what it
finds beyond the bonus's stats at the spec's weights, never below 0, while the
stats keep their weights. Tanks scored for survival, healers, sets
wowsims has no code for or Forever has no pieces of, and bonuses that did not
change the spec's DPS at all in the sim keep the hand-made value or the procs.

## What loads, and what it costs

The client compiles and runs every file the TOC lists at login, and keeps what
they build in memory until logout. So the load is a budget:

- **A language's files load only on that language's client.** Every locale
  line in the TOC ends in `[AllowLoadTextLocale xxXX]`: the addon's own texts
  (`Locales/<locale>/`) and the libraries' set and trinket texts
  (`Libs/*/Data/Locales/`). The libraries' main data files carry English only.
  `LibForeverLoot` is the exception, being another repository's library: its
  `Data/Names.lua` holds the dungeons' and bosses' names in every language and
  keeps only the client's once it has run.
- **The other gear's effects are numbers only.** `LibForeverTrinketData`'s
  `Data/Gear.lua` (epic and better gear of level 50 and up, about 40 items)
  keeps the item names and effect texts as comments, so it needs no locale
  file and takes about 20 KB.
- **The gear catalog is text until it is read.** `LibForeverItemData`'s catalog
  of all obtainable gear takes about 5 MB as tables and is used by one tab
  (Recommendations). `Data/Catalog.lua` keeps it as a string; the first read of
  `lib.Catalog` turns it into tables. `LibForeverLoot`'s bosses and their loot
  are tables from login (about 0.3 MB); its index of the bosses by item (about
  0.3 MB more) is built on first use, when the tab opens. The enchantments
  work the same way: what each gives (`lib.EnchantStats`, read by every score
  of an enchanted item) is tables, the rest (`lib.Enchants`, about 250 KB as
  tables) is text until the enchantment picks are first shown.
- **Nothing in a release is unused.** The packer takes the TOC, the files it
  loads, the assets the code names and the licences of the libraries it loads,
  and fails on code no TOC line loads and on an asset no code names.

Data in memory after load, measured headless in Lua 5.1
(`lua5.1 tools/check/load.lua` prints it for every language):

| | at login | with the Recommendations tab opened |
|---|---|---|
| before this layout (every language, catalog as tables) | about 11 MB | about 11 MB |
| now, English client | 3.6 MB | 8.9 MB |
| now, Russian client | 4.4 MB | 9.7 MB |

When adding data: generated tables go into a library's `Data/`, texts in
another language into its `Locales/` file with the bracket, and anything large
that only one screen needs is built when that screen opens.

## Weights

There is one way in for simmed numbers (`tools/weights/README.md`):

```
sim run (GitHub "Sim weights", simbot on hive)
   └─> result JSON ─> node tools/weights/update.js <result> ─┬─> tools/weights/results/*.json   (kept, the source of truth)
                                                             └─> Weights/Profiles_Sim.lua
                                                                 Libs/LibForeverTrinketData-1.0/Data/SimValues.lua
                                                                 Libs/LibForeverTrinketData-1.0/Data/RelicSimValues.lua
                                                                 Libs/LibForeverTrinketData-1.0/Data/SetSimValues.lua
                                                                 Libs/LibForeverTrinketData-1.0/Data/EnchantSimValues.lua
```

Results and generated files are committed together in one pull request. CI
runs `update.js --check`, which fails when a generated file is not what the
results give. Hand-made numbers have one home each and no copy: profiles in
`Weights/Profiles_<armor>.lua`, overrides of items and set bonuses in
`Weights/Overrides.lua`, racials in `Weights/RaceBonus.lua`.

At load `Profiles_Sim.lua` calls `GSI_Config:ApplySimWeights`: each simmed stat
replaces the hand-made weight of its profile, and the points measured for hit
and expertise are placed on the profile's caps. Healer profiles are simmed on
a fork of wowsims with healing sims, twice: with their mana paced and with mana
to spare, and their weights mix the two (`tools/simweights/README.md`). Tank
survival profiles and AoE profiles without a rotation stay hand-made.

## Other generated data

| File | Made by | From |
|---|---|---|
| `Libs/LibForeverItemData-1.0/Data/Sets.lua`, `Data/Locales/Sets_*.lua` | `tools/forever-data/build.js` | Wowhead tooltips (cache filled by `fetch.js`); the procs' rates from `wowsims-sets.json` (`build.js --wowsims <db.json>`) and `manual.js` |
| `Libs/LibForeverTrinketData-1.0/Data/Trinkets.lua`, `Data/Locales/Trinkets_*.lua` | `tools/forever-data/build.js` | Wowhead tooltips, `wowsims-trinkets.json` (`build.js --wowsims <db.json>`), `manual.js` |
| `Libs/LibForeverTrinketData-1.0/Data/Gear.lua` | `tools/forever-data/build.js` | the English Wowhead tooltips of the items in `gear-ids.txt` (from the catalog: `build.js --gear-ids`), `wowsims-gear.json` (`build.js --wowsims <db.json>`), `manual.js` |
| `Libs/LibForeverItemData-1.0/Data/Items.lua` | `tools/forever-data/items.js` | wowsims/forever `db.json` |
| `Libs/LibForeverItemData-1.0/Data/Enchants.lua` | `tools/forever-data/enchants.js` | wowsims/forever `db.json` (what each enchantment gives and goes on, where its formula or item comes from; the temporary enchantments of weapons among its consumables); LibForeverProfessions' `dataset/forever-professions.json` (a release tag of https://github.com/Danpiel/LibForeverProfessions: the recipes, their reagents, trainers' and vendors' prices); `enchant-sources.json` (what the quests that give an arcanum or a mantle ask for, what vendors ask for the mantles, and the level and item level the armor kits, scopes and other items ask for: Wowhead's WoW Forever pages) |
| `Libs/LibForeverItemData-1.0/Data/Catalog.lua` | `tools/forever-data/catalog.js` | wowsims/forever `db.json`; the open raids' bosses and their drops from LibForeverLoot's `dataset/forever-loot.json` (a release tag of https://github.com/Danpiel/LibForeverLoot); the gear Forever's professions make that `db.json` has not (its own new recipes, low level crafts) from LibForeverProfessions' `dataset/forever-professions.json` and the items' English Wowhead tooltips (`catalog.js --craft-ids` writes `craft-ids.txt`, `fetch.js items craft-ids.txt enUS` caches them) |
| `Libs/LibForeverTrinketData-1.0/Data/BiS.lua` | `tools/forever-data/bis.js` | Wowhead Best in Slot guides |
| `Weights/ScoreScale.lua` | simbot's `go run ./cmd/gsiscale -addon <this checkout>` (under two minutes, sims nothing) | the addon itself: its weights, item values and gear catalog, run outside the game. Again when these change much; a few points move no colour |
| `Libs/LibForeverLoot/` (the whole folder) | `tools/forever-data/loot.js` | a release tag of [LibForeverLoot](https://github.com/Danpiel/LibForeverLoot), whose CI rebuilds it every day from the game's tables, EG Link and AllTheThings |
| `Locales/<locale>/Strings.lua` (new keys) | `tools/l10n.js` | `L["..."]` in the code |
| `tools/luacheck/wow_forever.lua` | `tools/luacheck-globals.js` | `/gsi dumpapi` in game |

A generated file is changed by changing its generator or its input and running
it again.

`LibForeverLoot` is a LibStub library that other addons embed too: the newest
copy any addon loads is the one every addon reads (`## OptionalDeps` loads a
standalone copy first). Gear to get takes where an item drops from it (the
boss, the dungeon or raid, the chance players saw) and keeps the catalog's drops
for the items it does not know. Its instances also tell the source filter a
raid's drop from a dungeon's; a catalog zone counts as the instance whose
bosses drop something in it, and the other drops as the open world's. Its copy
here is updated with a release of it, not by hand:
`node tools/forever-data/loot.js <LibForeverLoot checkout> [tag]`.

Gear to get lists only what the character can get. Beside the other
faction's vendors, quests and reputations (the catalog's sides), it leaves out
the other side's PvP rewards (LibForeverLoot's `GetItemSide`) and crafted gear
that binds when picked up, of a profession the character has not (the client's
`bindType`, once the item's data is in, against `GetProfessions` and the skill
lines). "Show unavailable" lists those too, their sources in red with why; the
best set is always made of what the character can get.

## Checks

`bash tools/check/all.sh` runs everything CI runs:

| Check | What it catches |
|---|---|
| `luac5.1 -p` on every Lua file | syntax the game's Lua 5.1 rejects |
| `luacheck .` | undefined globals, typos, unknown client API |
| `tools/check/load.lua` | the TOC for each language: missing files, libraries not filled, a language loaded on the wrong client, the catalog built at load, simmed profiles that do not apply, bad weights |
| `tools/check/ui.lua` | a Lua error while the window opens: every tab and every page of the Settings tab is built, filled, its buttons clicked and its sliders moved against a stand-in for the client, in English and Russian, and the Clean-up list once more with old gear in the bags (no merchant, at a merchant, with Disenchant). The window hides such errors in game (it runs the tabs in `pcall`) |
| `tools/check/layers.js` | a new reference from a layer to one above it |
| `tools/weights/update.js --check` | generated weights that differ from the sim results |
| line endings | CR in any text file |
| `tools/release_curseforge.py --dry-run` | what a release would hold: unlisted code, missing files, unused assets |

None of them runs the game. The window check knows nothing about what the
window looks like: sizes, anchors, overlaps and fonts, like everything else
only the client can show (events, taint, the TOC's own parsing), are tested
in game before a release.

## Release

A tag `v*` starts `.github/workflows/release.yml`: the checks above, then
`tools/release_curseforge.py` packs `GearSetImprover/` with the TOC, every
file it loads (and the files the libraries' XML includes), the assets and the
licences of the libraries it loads (`LICENSE`, `NOTICE.md` in their folders), and
uploads the ZIP to CurseForge and to a GitHub release; the notes are the
version's section of `CHANGELOG.md`. The release changes nothing in the
repository and takes nothing from outside it: weights and the copy of
LibForeverLoot are the ones committed.
