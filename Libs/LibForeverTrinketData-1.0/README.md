# LibForeverTrinketData-1.0

Every WoW Forever trinket with its Equip, Use and proc effects, as a
standalone library. Mechanics and stat values (durations, cooldowns, proc
chance, PPM, internal cooldowns) come from wowsims/forever (MIT); names and
effect texts in every language of the Forever client (enUS, deDE, ruRU, frFR,
esES, esMX, ptBR, itIT, koKR, zhCN, zhTW; English where Wowhead has no
translation) from Wowhead (wowhead.com/forever).
Effects the sim does not model as stats are read from the text where possible.
Percent, class and pet effects whose text gives no number carry hand-set
estimates from `tools/forever-data/manual.js`, keyed by item ID. All data is
keyed by item ID, so it reads the same in every client language.

## Use in another addon

```
Libs\LibStub\LibStub.lua
Libs\LibForeverTrinketData-1.0\LibForeverTrinketData-1.0.xml
Libs\LibForeverTrinketData-1.0\Data\Locales\Trinkets_deDE.lua [AllowLoadTextLocale deDE]
Libs\LibForeverTrinketData-1.0\Data\Locales\Trinkets_esES.lua [AllowLoadTextLocale esES, esMX]
...
```

The XML loads the library with its English texts. Each other language is one
file in `Data\Locales`, listed in the TOC after the XML so that it loads only
on a client of that language (`[AllowLoadTextLocale ...]`; the lines for every
language are in GearSetImprover.toc). A language whose file is not loaded reads
English.

```lua
local LFTD = LibStub("LibForeverTrinketData-1.0")
local name  = LFTD:GetTrinketName(itemID)           -- client language, else English
local stats = LFTD:GetTrinketStats(itemID)          -- Equip + averaged Use/procs
local t     = LFTD:GetTrinket(itemID)               -- raw entry with every effect
local rates = LFTD:GetTrinketEffectRates(itemID)    -- damage, heal, mana ... per second
-- averaging assumptions can be overridden per call; class = "MAGE" drops the
-- Use/proc part of other classes' class trinkets:
LFTD:GetTrinketStats(itemID, { hitsPerMinute = 40, useEfficiency = 1, class = "MAGE" })
```

API and data layout: see the header of `LibForeverTrinketData-1.0.lua`.

## Updating the data

In the addon's `tools/forever-data`:

```
node fetch.js items trinket-ids.txt
node build.js --report
```

`wowsims-trinkets.json` is the trinket part of wowsims/forever's
`assets/database/db.json`; refresh it from a newer checkout when the sim
updates.

## Effects of other gear

`Data\Gear.lua` (`lib.Gear`, `lib:GetGear`) holds the Use and proc effects of
gear that is not a trinket, in the same form as a trinket's, for epic and
better items of level 50 and up whose effects have a number. It is numbers
only: item names and effect texts are comments. `lib:GetEffectRates` and
`lib:GetEffectStats` average them like a trinket's; `opts.triggers`
(`{ hit = true, cast = true, struck = true }`) picks which procs count.
`lib:GetListRates(effects, opts)` and `lib:GetListStats(effects, opts)` do
the same for a list of effects in this model, such as a set bonus's procs in
LibForeverItemData-1.0.

```
node build.js --gear-ids                    # gear-ids.txt from the gear catalog
node fetch.js items gear-ids.txt enUS
node build.js --wowsims <wowsims>/assets/database/db.json   # wowsims-gear.json
node build.js
```

## Simmed values

`Data\SimValues.lua` holds, per wowsims spec, what each trinket's Use and proc
effects add in DPS, in points of attack power, ranged attack power or spell
power (`lib:GetSimValue`); `Data\RelicSimValues.lua` the same for the Equip
effects of librams, idols and totems. simbot (simbot-hive) sims them in each
spec's template gear: the item against only its own stats, the other trinket
slot empty, the same fights for both; only items whose effects wowsims has
code for; tank specs count only in GSI's damage/threat mode, and GSI does not
use the healer specs' trinket values. `Data\SetSimValues.lua` holds, per wowsims spec, what each bonus
of an item set adds (`lib:GetSetSimValue(setID, pieces, specKey)`): the
bonus's pieces in the template gear against the same with the last piece
taken off and its own stats added instead, so the bonus whole, its stats
included; only sets wowsims has code for whose pieces WoW Forever has, and
only bonuses that changed the spec's DPS at all. `Data\EnchantSimValues.lua`
holds, per wowsims spec, what each enchantment's procs add
(`lib:GetEnchantSimValue(enchantID, specKey)`, by the enchant ID of an item
link): the enchantment on the template item of its slot that takes it (a
weapon's on the main hand), against that item bare with only the
enchantment's own stats, the same fights; only enchantments wowsims has code
for, and Grand Crusader and Grand Inquisitor, which simbot models at
Crusader's rate. The same file holds the temporary enchantments of weapons
that wowsims has code for (Shadow Oil, Frost Oil, the rogues' poisons), by the
enchant ID their item puts on: each on the main hand against that hand
without one of its kind, the whole of it, as they have no stats of their own.
Where the spec's template has an off-hand weapon, each is simmed on the off
hand too (`offHand`); `lib:GetEnchantSimValue(enchantID, specKey, 17)` gives
that value, and the main hand's where there is none.
GSI uses the healer specs' relic and enchantment values, in healing power.

The four files are generated from the results kept in the addon's
`tools/weights/results`. To refresh, sim in simbot-hive (a Job on hive) and
take the result with the addon's one weights command
(`tools/weights/README.md`):

```
scripts/trinkets.sh ids.txt sim-trinkets.json -iterations 5000
node tools/weights/update.js sim-trinkets.json
```

`ids.txt` is every trinket ID with a Use or proc effect in
`Data\Trinkets.lua`.

## Best in Slot guides

`Data\BiS.lua` holds the trinkets of Wowhead's WoW Forever Best in Slot guides
(`wowhead.com/forever/guide/classes/<class>/<spec>/bis-gear`), per guide in its
order with their tier (`lib:GetBiSTrinkets`, `lib:GetBiSRank`). To refresh, in
the addon's `tools/forever-data`:

```
node bis.js --refresh
```
