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
  slot, level, stats and sources (drop: boss and zone, quest, vendor, craft,
  reputation, PvP), from wowsims/forever: the classic raids Forever has not
  opened are left out, loot of raids that open on a date carries the date.

- the pre-raid Best in Slot list of every spec for every slot (`Data/BiS.lua`,
  `lib:GetBiSList`, `lib:GetBiSRank`), from wowtbc.gg's WoW Forever lists: the
  site's BiS picks, then its alternatives with their value against the BiS.

Trinkets live in the sibling library LibForeverTrinketData-1.0.

## Use in another addon

Copy `Libs/LibStub` and `Libs/LibForeverItemData-1.0` into the addon and list
in its TOC (or include the XML):

```
Libs\LibStub\LibStub.lua
Libs\LibForeverItemData-1.0\LibForeverItemData-1.0.xml
```

```lua
local LFID = LibStub("LibForeverItemData-1.0")
local setID = select(16, C_Item.GetItemInfo(link))
local name  = LFID:GetSetName(setID)               -- client language, else English
local stats = LFID:GetSetBonusStats(setID, 4)       -- bonuses active at 4 pieces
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
frFR,esES`); `build.js` writes `Data/Sets.lua` (and the trinket library's
data), and `--report` lists the texts it could not read into stats.

`Data/Items.lua` comes from a wowsims/forever checkout (simbot-hive keeps one
in `third_party/wowsims`):

```
node items.js <wowsims>/assets/database/db.json
node catalog.js <wowsims>/assets/database/db.json
```

`catalog.js` writes `Data/Catalog.lua`; its list of raids not in Forever and
of raid opening dates is at the top of the script.

`Data/BiS.lua` comes from wowtbc.gg (one page per spec, cached; `--refresh`
fetches them again):

```
node bislist.js
```

Why that site, and how the 15 Forever BiS sources compared on 2 December 2026,
is at the top of `bislist.js`.
