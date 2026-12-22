# LibForeverItemData-1.0

WoW Forever item data as a standalone library:

- every item set with its bonuses, from Wowhead (wowhead.com/forever). Names
  and bonus texts in every language of the Forever client (enUS, deDE, ruRU,
  frFR, esES, esMX, ptBR, itIT, koKR, zhCN, zhTW; English where Wowhead has no
  translation); bonuses are also read into stat tables where the text allows;
- each item's stats beyond the primary stats and armor (spell power, hit,
  crit, MP5, resistances, Feral Combat skill, ...) by item ID, from
  wowsims/forever's item database (MIT): what `GetItemStats` leaves out, the
  same in any client language.

- a catalog of all gear that can be had in WoW Forever (`lib.Catalog`), with
  slot, level, stats, item set and sources (drop: boss and zone, quest,
  vendor, craft, reputation, PvP), from wowsims/forever: the classic raids
  Forever has not opened are left out, loot of raids that open on a date
  carries the date. The gear Forever's professions make that wowsims has not
  (its own new recipes, low level crafts) is added from LibForeverProfessions'
  recipes and the items' Wowhead tooltips.

- WoW Forever's enchantments (those of raids it has not opened marked `ph = 2`):
  what each gives, in the
  stat keys above (`lib.EnchantStats`, tables from load), and (`lib.Enchants`,
  text until first read, like the catalog) what each goes on, its enchanting
  recipe or the item that puts it on, the reagents, a trainer's price and where
  the formula comes from, from wowsims/forever and LibForeverProfessions (MIT);
  with the prices vendors ask for reagents.

Trinkets live in the sibling library LibForeverTrinketData-1.0.

## Use in another addon

Copy `Libs/LibStub` and `Libs/LibForeverItemData-1.0` into the addon and list
in its TOC (or include the XML):

```
Libs\LibStub\LibStub.lua
Libs\LibForeverItemData-1.0\LibForeverItemData-1.0.xml
Libs\LibForeverItemData-1.0\Data\Locales\Sets_deDE.lua [AllowLoadTextLocale deDE]
Libs\LibForeverItemData-1.0\Data\Locales\Sets_esES.lua [AllowLoadTextLocale esES, esMX]
...
```

The XML loads the library with its English texts. Each other language is one
file in `Data\Locales`, listed in the TOC after the XML so that it loads only
on a client of that language (`[AllowLoadTextLocale ...]`; the lines for every
language are in GearSetImprover.toc). A language whose file is not loaded reads
English.

The gear catalog is kept as text and becomes tables the first time something
reads `lib.Catalog` (about 5 MB then, nothing before): read it when the player
asks for it, not at load.

```lua
local LFID = LibStub("LibForeverItemData-1.0")
local setID = select(16, C_Item.GetItemInfo(link))
local name  = LFID:GetSetName(setID)               -- client language, else English
local stats = LFID:GetSetBonusStats(setID, 4)       -- bonuses active at 4 pieces
local bonuses = LFID:GetSetBonuses(setID)          -- { pieces, stats, effects (procs), text } each
local extra = LFID:GetItemStats(itemID)             -- { SpellPower = 34, Hit = 1, ... } or nil
```

API and data layout: see the header of `LibForeverItemData-1.0.lua`.

## Updating the data

Generated, not edited by hand. With Node.js, in the addon's
`tools/forever-data`:

```
node fetch.js sets  set-ids.txt
node build.js --report
```

`fetch.js` asks Wowhead's tooltip service one request at a time and keeps a
cache (a third argument picks locales: `node fetch.js sets set-ids.txt
frFR,esES`); `build.js` writes `Data/Sets.lua` with the English texts and one
`Data/Locales/Sets_<locale>.lua` per other language (and the same for the
trinket library), and `--report` lists the texts it could not read into stats.

A bonus that procs ("chance on hit to ...", "your spellcasts have a chance
to ...") gets `effects` in the trinket library's model instead of stats. Its
rate comes from the text, else from wowsims' `setBonusProcRates`
(`wowsims-sets.json`, written by `node build.js --wowsims <db.json>` with
`wowsims-gear.json`), else one per minute; `manual.js` (`sets`) corrects
what the text gets wrong, each with its reason.

`Data/Items.lua` comes from a wowsims/forever checkout (simbot-hive keeps one
in `third_party/wowsims`):

```
node items.js <wowsims>/assets/database/db.json
node catalog.js <wowsims>/assets/database/db.json
node enchants.js <wowsims>/assets/database/db.json <LibForeverProfessions>/dataset/forever-professions.json
```

`catalog.js` writes `Data/Catalog.lua`; its list of raids not in Forever and
of raid opening dates is at the top of the script.
