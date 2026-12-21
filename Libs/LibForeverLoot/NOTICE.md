# Notice

LibForeverLoot's data is made from the sources below by dLootTable's build
(https://github.com/Danpiel/dLootTable, `tools/build_data.py --no-emulators --no-questie
--no-needroll --atlasloot tools/atlasloot.json --export`) and this
repository's `tools/make_data.py`. Each value in it comes from at least one of them.

## Sources

- **World of Warcraft: Forever's client tables** (Map, GroupFinderActivity, DungeonEncounter,
  ItemSparse and others), read through wago.tools (https://wago.tools), and **the game server's
  hotfixes** to them, read from the hotfix caches raidbots verifies and keeps
  (https://www.raidbots.com/api/dbcache/verified): the dungeons, raids and their wings, the bosses'
  encounters and their names in every language, the items' qualities, the new raids' bosses. The
  names and the game's data are Blizzard Entertainment's.
- **EG Link** output for WoW Forever (https://github.com/JIVESCORP/eg-link-output-wowf): what
  players saw drop and how often (the chances, `seen`), from the bosses and from every other
  creature and object (the drops), the creatures each encounter is, where creatures were fought and
  seen (their places), and the creatures' and objects' names and ranks from the players' game
  caches. Data from Efficient Games (https://efficient.games), licensed under CC BY 4.0
  (https://creativecommons.org/licenses/by/4.0/). Changed: combined per boss with the sources here,
  filtered, rounded.
- **Chain Reaction's players** (the guild Chain Reaction, https://cr.danpiel.net): what they saw in
  WoW Forever themselves, recorded by the addon Chain Reaction Companion
  (https://github.com/Danpiel/ChainReactionCompanion) and gathered by CR Sidekick
  (https://github.com/Danpiel/cr-sidekick) into the guild site's staging database, whose merged export
  (https://cr.danpiel.net/api/gamedata/export.tar.gz) the build reads beside EG Link's: loot windows and
  what was in them, the creatures killed and where, the bosses fought and the creatures each encounter
  is.
  Only WoW Forever's (its client builds and realms). Their own observations, given under the MIT
  licence. Changed: combined with the sources here, filtered, rounded.
- **AllTheThings**' WoW Forever database (https://github.com/ATTWoWAddon/AllTheThings,
  `.contrib/.db/forever`): which items each boss drops, the bosses of the new raids, and where a
  creature or object is when players' sightings don't say (its coordinates). MIT licence:

      Copyright (c) 2026 AllTheThings WoW Addon

      Permission is hereby granted, free of charge, to any person obtaining a copy
      of this software and associated documentation files (the "Software"), to deal
      in the Software without restriction, including without limitation the rights
      to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
      copies of the Software, and to permit persons to whom the Software is
      furnished to do so, subject to the following conditions:

      The above copyright notice and this permission notice shall be included in all
      copies or substantial portions of the Software.

      THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
      IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
      FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
      AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
      LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
      OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
      SOFTWARE.

- **OpenMap**'s dungeon floors (https://github.com/Danpiel/openmap), for which wing a boss is in.
  MIT licence, copyright (c) 2026 OpenMap contributors (the same terms as above).
- **AtlasLoot Forever** (AtlasLoot Classic for WoW: Forever, by Sliccer;
  https://www.curseforge.com/wow/addons/atlasloot-forever), its dungeon and raid loot lists
  (`AtlasLootClassic_DungeonsAndRaids`, as dLootTable's `tools/read_atlasloot.py` reads them into
  its `tools/atlasloot.json`): which items each boss, rare, named creature and the trash of each
  dungeon and raid drop. Only those facts are used (an item ID under a creature; no code, text,
  layout or drop rates), and only to fill gaps: an item none of the other sources puts in that
  dungeon is added without a chance, one they place on another boss stays there, and the items of a
  list AtlasLoot gives no boss for go to the raid's Shared loot, unless the other sources put them
  on a boss. AtlasLoot Forever is licensed under the GNU General Public License, version 2; it is
  credited here, and its facts come out if its author asks (dLootTable's build without
  `--atlasloot`).
- **A few facts checked by hand** (18 December 2026), where the sources above leave a gap. Only
  those facts are used (an item ID under a boss or a creature; no counts, rates, code, text or
  layout), so they add no terms to this data. They are credited here and come out if their authors
  ask (dLootTable's `tools/build_data.py`: `RAID_DROPS`, `OBSERVED_RECIPES`).
  - Which items the bosses of Hyjal Summit, the Barrow Deeps and Onyxia's Lair drop: Method's raid
    loot tables
    (https://www.method.gg/wow-forever/all-wow-forever-phase-1-raid-loot-hyjal-summit-the-barrow-deeps-and-onyxias-lair),
    Umbral Market's guides (https://umbralmarket.com/forever/guides/barrow-deeps/umbrinoth and
    https://umbralmarket.com/forever/guides/barrow-deeps/ravus-and-darlissa: Ravus and Darlissa are
    one encounter, 3485) and Forever Discoveries
    (https://www.curseforge.com/wow/addons/forever-discoveries). Onyxia's quest drop: Zockify
    (https://www.zockify.com/forever/raids/onyxias-lair/) and WoW Forever KB
    (https://github.com/gBlaku/wow-forever-kb). No Classic rates.
  - That creature 3670 drops recipe 252792 and creature 10082 drops recipe 254038, each seen on two
    or more corpses: Forever Drop Tables contributors (https://github.com/valcheffnet/DropTables)
    and Everloot contributors (https://everloot.app; its reports are part of Forever Drop Tables'
    data and are counted once). Their data is licensed under CC BY-SA 4.0
    (https://creativecommons.org/licenses/by-sa/4.0/); only these two facts are taken from it.

## Not used

- Private-server emulators' databases and what is made from them: CMaNGOS, VMaNGOS, TrinityCore
  (ForeverTDB), and so pfQuest's database and forever-db, which carry their values.
- Wowhead and its copies, and anything from fan sites but the few facts above: their tables, text
  and rates.
- QuestieDB's traces and NeedRoll's data (no licence).
