# GearSetImprover Forever v2.7.2

### Each Spec Compared With Its Own Talents And Set

* **The same answer whatever you wear:** a tooltip line that compares an item with a spec's set counts the hit, defense, expertise, weapon skill, set bonuses and weapon type of **that set**. Before, the item itself was scored in the gear you had on: a cat's legs with hit looked like an upgrade while you wore healing gear, and a loss once the cat set was on.
* **Talents of the spec's own group:** with two talent groups, the hit, defense and expertise from talents come from the group that plays the spec, not the one active now. The "assumes talent" notes on tooltips follow it too.
* **Nature's Reach for every druid:** its 2/4% hit counts for Cat, Bear and Restoration, not only for Balance, so hit above the cap is no longer overrated for them.
* **Anticipation** of warriors and paladins counts toward the defense cap of the spec that has it.

### Russian Names On An English Client

* **No more empty boxes:** a set named in Russian shows its letters whatever the client's language and font, and tooltip lines GSI draws bold keep the letters of every alphabet for the game's own texts after them.

### Trinkets Compared With Both Worn

* **The second trinket counts:** a trinket is compared with both trinkets you wear, as a ring is with both rings, and goes where it adds most: in the weaker one's place, or in an empty slot, where it adds its whole score. Before, it was compared with the first trinket only, so an upgrade over the second one could show as a loss. This holds for the tooltip, *Gear to get*, the upgrade notices, the bag arrows and *Clean-up*.
* **Every enchantment for an item:** click a row of *Gear to get -> Enchants* to list everything that goes on that item: enchantments, leatherworkers' armor kits, scopes, spikes, arcanums and mantles, oils, stones and poisons, each with what it gives, what it adds to your score, its price and its source. Those the score has nothing for (faster boots, mining) are there too, and those of raids that are not open yet, marked so.
* **The best armor kit and scope were hidden:** *Wild Leather Armor Kit* and *SAF-T Ultra Precision Scope* ask for level 60, but GSI took their item level, 65, for it until the client had loaded them. The other armor kits and scopes now show from the level they really ask for, and armor kits only for items of the level they can go on.
* **One rule for enchants:** every score GSI shows treats enchants alike: item tooltips and icons, the total in the window and the score of another player's gear on their tooltip. *Ignore item enchants* (*Settings -> General*) leaves them out of all of these, or counts them in all of these when off.
* **The score's color:** the total in the window, on the minimap button and side tab, and on another player's tooltip is colored like item quality, gray to orange, by how high it is **for the spec**. Purple starts where the spec's best set of rare items ends, orange near the best set there is. Scores of two specs cannot be compared by the number; the color can. Your own weights have no color.

---

# GearSetImprover Forever v2.7.1

### Melee & Ranged Hit Cap Fix (8%)

* **Raid boss melee & ranged hit cap updated to 8%:** WoW Forever (1.60.1) removed the legacy Classic 1% hit suppression penalty against level 63 raid bosses. Updated `MeleeHitCap`, scoring/UI fallbacks, and all melee/ranged spec profiles (including Enhancement Shaman, Warriors, Paladins, Rogues, Feral Druids, and Hunters) from 9% to 8%.

---

# GearSetImprover Forever v2.7.0

### Only What You Can Get

* **Your side's PvP gear only:** *Gear to get* leaves out the other side's PvP rewards: rank rewards, what honor buys and the other side's battleground faction. LibForeverLoot 2026.12.21 marks each PvP reward the Alliance's, the Horde's or both sides', and GSI takes the side from it. The other faction's vendors, quests and reputations were left out already.
* **Crafts you can use:** crafted gear that binds when picked up is left out unless you have the profession that makes it: an enchanter's idols are not for a druid to buy. Gear that binds when equipped stays, since crafters can sell it.
* **Show unavailable:** a new box beside *Hide raids not open yet* lists what your character cannot get too, its sources in red with the reason. The best set is always made of what you can get.
* **Forever's new crafted gear:** the gear Forever's professions make that wowsims's database lacks is in the catalog now, 347 items: the Azure and Cloudy sets, the engineers' belts (Gizmo Girdle, Clanking Cord) and the low level crafts, with their stats from Wowhead. Before, *Gear to get* never offered them.
* **Gear score in the header:** the score at the top right is no longer cut in Russian or with a larger text size: its box grows to fit.
* **Raid drops** from LibForeverLoot 2026.12.21, which also knows the creatures and chests that drop an item.
* **What's new** has a row for it.
* **Localization:** every new text in all 9 languages.

---

# GearSetImprover Forever v2.6.0

### Druid Forms Put On Their Own Set

* **Druid forms:** Cat, Bear and Moonkin Form can each put on a set of their own when you shift. *Settings -> General -> Spec and gear* turns it on. It is off by default, and only druids see it.
* **Choosing the sets:** a new *Druid forms* card at the bottom of *Macros & Sets -> Sets* picks each form's set:
  * *Auto*, the default: the set of the form's spec (Feral Cat, Feral Bear, Balance) for the weights it is scored with now;
  * *None*: the form leaves your gear as it is;
  * any of your sets.
* **In combat** the gear cannot change. When the combat ends, the set of the form you are in then goes on. Caster, travel and aquatic form change nothing.
* **Spec and weights:** with *A set you put on turns its spec and weights on*, a form's set turns its spec on too, so Bear Form scores your gear as Feral Bear.
* **What's new** has a row for the druid forms.
* **Localization:** every new text in all 9 languages.

---

# GearSetImprover Forever v2.5.0

### Other Players' Gear, Text Size, Lighter Armor by Default

* **Other players' gear on their tooltip:** rest the cursor on another player for a second and GSI scores the gear they wear for the spec their talents play, the same total its window shows for your own gear. It asks the game for their gear as the inspect window does, without opening it: not in combat, not while the inspect window is open, only for players close enough to inspect, and at most once every 2 seconds. A score is kept for 5 minutes. *Settings -> General -> Other players* turns it off.
* **Text size:** *Settings -> General -> Window* has a slider from 90% to 140% for the text in GSI's window, the Clean-up list, the upgrade toasts and the set chooser, one for all your characters. The text follows while you drag it. Item tooltips keep the game's size, and the ratings on bag items keep their own *Number size*.
* **Lighter armor is offered by default:** Best in Bag, upgrade toasts, tooltip comparisons and Recommendations also offer armor lighter than your class's main type when its stats make it better, such as leather for a warrior. The switch now says so: *Also suggest lighter armor, such as leather for a warrior*. If you had turned it off, it stays off.
* **Poisons and oils for each hand:** each weapon's Temporary row in *Gear to get -> Enchants* is scored by that hand's simmed value. A Combat rogue's main hand takes Instant Poison VI (203 attack power) and the off hand Deadly Poison V (335), where both hands used to get the main hand's pick.
* **What's new** shows the main changes since 2.0, and its rows grow with a larger text size.
* **Localization:** every new text in all 9 languages.

---

# GearSetImprover Forever v2.4.0

### Simmed Enchantments, Gear for a Level Range, a Resizable Window

* **Resizable window:** drag its bottom right corner to make it bigger, up to the whole screen. Its size and place are the same for all your characters and kept between sessions; *Settings -> General -> Window* resets them. Lists grow with the window, and the macro cards take more columns.
* **Gear for a level range:** two boxes in *Gear to get* take a range of levels, such as a battleground's 10-19 (the brackets are in the level menu too). The lists and *Best set* then show what to have at the range's top level, scored as a character of that level with the armor it wears then.
* **Stat goal:** pick a stat and how much of it you want, such as 440 defense. Items that bring you closer to it come first in each slot, and *Best set* reaches the goal before it looks at the score, giving up as little of it as it can. Goals are kept per character and spec.
* **Enchantments scored by sim:** proc enchantments (Crusader, Fiery Weapon, Lifestealing, Icy Chill, Revelation, the Grand Crusader and Grand Inquisitor, shield spikes, ...) are now worth what simbot's sims on the wowsims of 18 December give each spec, feral druids in their gear included, instead of one hand-made guess for every spec.
* **Enchant scores by role:** healing counts only for healers, and melee, ranged or spell haste, crit and hit only for the specs whose attacks they are. A dozen enchantments have the stats the game gives them (Deflection, Striking, Greater Defense, ...), health counts 15 to a point of Stamina, and Survival hunters score scopes as the melee build they are.
* **More in Enchants:** the weapons' temporary enchantments (sharpening stones, weightstones, oils, firestones, spellstones, scrolls of imbue), the best one for your spec with what it adds over the one on now and what it costs. Shadow Oil, Frost Oil and the rogue's poisons are worth what the sims give them (Instant Poison VI 203 attack power to a Combat rogue, Shadow Oil 135 to a Retribution paladin). An arcanum shows what its quest asks for, the Mantles of the Dawn their price.
* **Stat weights simmed again** on the wowsims of 18 December, after the class tuning of 16 December, with a Mana weight for healers: the Lesser Arcanum of Rumination counts now, and Holy paladins and priests take the Lesser Arcanum of Voracity over the Arcanum of Focus.
* **Trinkets, relics and set bonuses simmed again** on the same wowsims. Feral druids are simmed in their gear now, so the Idol of Primal Attraction, Hand of Justice and the Grovekeeper sets are worth more to them.
* **Stats:** health per 5 sec is weighed (1.8 Stamina for each point), and hit with ranged weapons counts only for hunters. Clients in other languages than English, German and Russian read health per 5 sec, weapon skills and ranged hit and crit from the item data.
* **Item data** from the wowsims of 18 December: the stats of about 230 items follow the server's hotfixes, and six weapons' proc rates changed slightly.
* **Loot:** LibForeverLoot 2026.12.17.2. Gyth's loot is Warchief Rend Blackhand's, Jed Runewatcher is in Lower Blackrock Spire, the Shadowcraft and Wildheart belts drop from Quartermaster Zigris, Darlissa joins The Barrow Deeps, and 304 drop chances are updated from players' drops.
* **Fixed:** the switches of the source filter in *Gear to get* take the click, not only the sources' names.
* **Localization:** every new text in all 9 languages.

---

# GearSetImprover Forever v2.3.0

### Merchant DE Filter, BetterBags & XLoot Overlays, Custom Tooltip Order

* **Merchant Sell All skips disenchantable items:** By default, selling all obsolete gear at a merchant skips items that should be disenchanted instead (`not ShouldWarnBeforeDisenchant`). Hold **Shift** when clicking *Sell All* or confirming the dialog to sell all listed items anyway. Can be toggled off under *Settings -> Cleanup*.
* **Disenchant & Macro priority:** The *Disenchant next* button and `GSI: DE Clean` macro now always process allowed (non-warned) disenchantable items first before touching warned items.
* **BetterBags support:** Item rating overlays (percentages, arrows, chevrons, glow) now render on BetterBags item buttons and persist across bag reopen/collapse.
* **Loot Roll & XLoot support:** Item rating overlays now appear on Blizzard `GroupLootFrame1..4` and `XLoot_Group` roll icons (anchored top-left on XLoot roll icons).
* **Custom Tooltip Order:** Added a *Tooltip Order* sub-page under *Macros & Sets* to arrange the order of tooltip spec lines, with *Auto (active spec first)* enabled by default.
* **Localization:** Updated all 9 supported locales (`deDE`, `esES`, `frFR`, `itIT`, `koKR`, `ptBR`, `ruRU`, `zhCN`, `zhTW`).

---

# GearSetImprover Forever v2.2.0

### Wish List, Best Set & Enchant Picks

* **A wish list in Gear to get:** the star on each row puts the item on the character's wish list, with where it comes from. The Wish list entry shows its items with their gain over what you wear. The list can also stay on screen: it is movable, a right-click takes an item off, and `/gsi wish` shows or hides it. A wished item glows and pulses in the loot window and the Need/Greed window when it drops, and leaves the list with a message once it is in your bags, the bank or worn. At the auction house one button searches the items that can be bought in Auctionator.
* **Best set:** a new entry in Gear to get plans the whole set to get out of every slot's candidates with the tab's filters, scored as one set. Hit, defense and weapon-skill caps and set bonuses count; rings, trinkets and the hands are tried in pairs and set pieces together. The plan never ends below what you wear. A lock keeps a slot's item through the next plan, one button puts the set on the wish list, another shows it as wowsims gear JSON.
* **Enchant picks:** the new Enchants entry in Gear to get lists, for every worn item that takes an enchantment, the best one for your spec, what it adds over the current one, where the formula or item comes from and what it costs: the reagents at the lower of Auctionator's last price and a vendor's, or the auction price for kits, scopes and arcanums. Scores now know every enchantment in wowsims' data, not only a hand-made list.
* **Insight for healers:** Enchant Weapon - Insight was worth nothing. It is now worth 78 healing power to a Holy priest and a Restoration druid, 54 to a Restoration shaman, 42 to a Discipline priest and 26 to a Holy paladin, from simbot sims of raid healing (2H Mighty Healing Power is 100, Healing Power 55). Other specs still get nothing from it.
* **Rating on item icons:** a glow around the icon is the new default mark; chevrons, arrows or no mark are the other choices. The number is a setting of its own: none (the default), the difference in percent, in score, or the item's own score. Upgrades come in three sizes, small, medium and big (from 5% and 15%, adjustable), each with its own colour; the glow brightens with the size and a big upgrade pulses. Marks now sit at the top right and the number at the bottom right, so they no longer cover the item level that bag addons write at the top left. Saved settings keep their look.
* **Set bonuses from the game's own data:** every set's bonuses come from LibForeverItemData by the item's set ID. The hand-made table gave many dungeon and crafted sets bonuses the client does not have, and mixed up original sets with their Forever reworks. Crafted sets such as Devilsaur, Bloodvine and Black Dragonscale are no longer limited to one piece.
* **Set bonuses without stats count:** where wowsims has the bonus, its value comes from a sim: simbot's set sweep on wowsims of 15 December, each bonus simmed in the spec's gear against the same gear without it, 1097 values for 18 specs. A bonus the sim saw no change from, or that wowsims does not have, counts by its procs, from the set data, or, for about 60 bonuses that change a class ability (a cooldown, a cost, one spell's damage or healing), by a value set by hand for each spec. Whole sets, partial sets, the next piece's tooltip line and Gear to get's first pick all count them.
* **Use and proc effects of all gear:** not only trinkets. 38 epic items with a Use or proc effect that has a number, such as Destiny, Alcor's Sunrazor, Headmaster's Charge and Robe of the Archmage, now score it for the specs that trigger it. A `[GSI Effect: +x]` tooltip line shows what the effect averages to.
* **Taldramir, the Whispering Wood:** its wisp is worth 63 healing power to healers, so it ranks above Branch of the Tree of Life, which has the same stats.
* **Gear to get keeps its order:** items with equal scores no longer swap rows, and the list draws once its scores are in instead of every frame while they come.
* **Sell All with a controller:** Sell All confirms in the addon's own dialog instead of a Blizzard popup. With the gamepad interface the popup made the game report an ADDON_ACTION_FORBIDDEN error for GearSetImprover when a radial menu opened.
* **LibForeverLoot of 15 December** (v2026.12.15): 381 more drops, filled in from AtlasLoot Forever's loot lists, with named creatures and rares as sources of their own. Items such as Astraea's Promise now show their boss.

# GearSetImprover Forever v2.1.2

### Where Items Drop

* **Where items drop, in Gear to get:** an item's source now comes from [LibForeverLoot](https://github.com/Danpiel/LibForeverLoot), which the addon carries: the boss, the dungeon or raid in your client's language, and how often players saw the item drop, e.g. "Drop: Baron Rivendare — Stratholme (Service Gate) (37.5%)". Loot that several bosses share reads "Several bosses", trash loot "Trash mobs", and no chance is shown where nobody has seen the item drop. The row's tooltip lists every source. Many items that had no known source now show where they drop; items the library does not know keep the source they had.
* **LibForeverLoot of 14 December** (v2026.12.14.4): Dire Maul's tribute run and more boss loot of Lower Blackrock Spire and Scholomance. If another addon loads a newer copy of the library, Gear to get reads that one.
* **Credits:** the release ZIP holds the licence and notice of each library it loads.

# GearSetImprover Forever v2.1.1

### The Open Raids' Loot, New Sims & Simmed Healers

* **The open raids in Gear to get:** Onyxia's Lair, Hyjal Summit and The Barrow Deeps opened on 9 December, so their loot no longer waits for an opening date. Which boss drops what now comes from [LibForeverLoot](https://github.com/Danpiel/LibForeverLoot) (built from the game's own tables, EG Link and AllTheThings) instead of a Wowhead export. 38 more epics show the boss that drops them, among them the loot of Hyjal Summit's last bosses. Every boss is the game's own creature, and each tier token's boss lists the tier 1 pieces its tokens buy.
* **Gear data from wowsims of 14 December:** item stats and sources come from the newest wowsims database. The new raids have drop lists of their own, Molten Core's drops are gone, and Gear to get has 22 more items.
* **Stat weights simmed again on raid gear:** with wowsims of 14 December. Warriors (Arms, Fury, Protection), mages and hunters are simmed in the raid sets of the wowsims site; the other specs keep their pre-raid sets. Arms and Subtlety use the site's current talents.
* **Healers simmed:** the stat weights of Restoration druid and shaman, Holy paladin and Holy and Discipline priest come from a sim now instead of being hand-made: a 4-minute fight healing a raid on the mana they have, so spirit and MP5 count for the mana it costs. Haste is worth little to a Restoration druid, since it does not speed up heals over time. The healing sims are in a fork of wowsims (Danpiel/forever) until wowsims has them.
* **Trinket and relic values simmed again** with wowsims of 14 December. Prism of Duality has a value now.
* **Defense for tanks:** worth what it avoids. Past 440, where raid bosses no longer crit, it counts the miss, dodge, parry and block it adds at the spec's own weights for them; below 440 twice that. Up to 440 a point of defense now counts about 3.6 stamina for a Protection warrior or paladin (was 1.45) and 2.2 for a bear (was 1.55). Defense rating read from the item API counts 1 per point, as in Forever.
* **Natural Instinct:** no current druid build takes it, so Restoration's intellect and Feral's crit no longer count it, and the tooltip note about it is gone.
* **Weight files:** no profile sets a stat twice any more (30 did; the value the addon read is the one kept), and the checks fail on one that does.

# GearSetImprover Forever v2.1.0

### Reliable Item Locks and Gear List

* **Locks stay with the item:** build-specific and all-build locks are tied to the exact item in a slot. Switching specializations restores the pinned item for that build, even when it scores lower than the currently equipped item.
* **The gear list is interactive:** click a worn or suggested item to open its slot picker, and click the same item again to close it. Clicking another slot switches the picker; clicking outside closes it.
* **Lock controls match the character view:** the gear list uses the same three-state lock button, and equipping a different item no longer transfers a lock to that replacement.

# GearSetImprover Forever v2.0.4

### Tooltip Scores From the Gear You Have Now

* **Tooltip differences are worked out each time a tooltip opens:** every score line compares the item with the items you wear and the items of your saved sets as they are at that moment. Before, finished lines were kept, and a line could show a difference against gear you had already changed.
* **Saved sets are read where their items are now:** a set's items are looked up in your gear, your bags and the bank as last seen whenever the set is compared with, instead of being remembered from an earlier tooltip.

# GearSetImprover Forever v2.0.3

### Safer Clean-up for Saved Equipment Sets

* **Clean-up respects your gear profiles:** items are compared against relevant active and alternate specializations and saved equipment sets, so useful off-spec gear is less likely to be offered for sale or disenchanting.
* **Saved set items are matched precisely:** random-suffix variants sharing a base item ID are distinguished when their location is available. If it cannot be resolved, protection falls back conservatively to the shared item ID.
* **Current item checks before action:** Clean-up rechecks an item before selling or disenchanting it, avoiding actions on stale bag-slot results.
* **Set comparisons in tooltips:** named saved-set comparisons are shown for the active specialization as well.

# GearSetImprover Forever v2.0.2

### A More Useful Gear Tab

* **A live stat radar replaces the character model:** its fill animates when Gear opens and when the active specialization changes. Hit chance and critical immunity show their current values, with targets and details in their tooltips.
* **Slot locks have three scopes:** unlocked, locked for this build, and locked for every build. Upgrade suggestions appear beside their equipped slots, and item-quality borders are clearer.
* **A cleaner window:** the redundant right sidebar and its What's New button are gone. The `/gsi whatsnew` command remains available.
* **Credits modal fixed:** corrected the `SetWordWrap` calls that caused a Lua error.
* **Translations updated** for all nine supported locales.

# GearSetImprover Forever v2.0.1

### The New Raids in Gear to Get, Hotfixed Tier Sets & New Sims

* **Gear to get knows the new raids:** the loot of Onyxia's Lair, Hyjal Summit and The Barrow Deeps shows with the boss that drops it, 200 items in all, and so do the tier 1 pieces the tokens buy: helms from Onyxia, pauldrons from Kathris the Haunted, chestguards from The Wild King, boots from Tracker Stillwind. Before, most of that loot was missing or said "World drop".
* **Tier 1 set bonuses after the 9 December hotfix:** the damage sets' second 4-piece bonus (+14 spell power or +24 attack power) counts in scores, and the changed 3- and 5-piece bonuses read as the game now shows them.
* **Stat weights simmed again** with wowsims of 11 December, all 41 simmed profiles. Most move by less than 1%. Protection Paladin threat, Enhancement (wowsims' new default build) and the mages move most.
* **Trinket and relic values simmed again.** Arcanite Dragonling now counts, Cannonball Runner counts for melee damage specs. The trinkets of the new raids are known with their effects, 270 trinkets in all.
* **Item data** for 4407 items, the new raids' gear included.

---

# GearSetImprover Forever v2.0.0

### A Window in Six Tabs, Settings Inside It, a Lighter Load & No False Gains in Tooltips

* **One tab per question:** the window has six tabs with plain names.
  * **Gear** takes the place of Overview, Gear Slots and Best Available and is laid out like the character window: your worn items stand in their slots around your character's model, each with its score. A green arrow marks a slot with something better in your bags or the open bank, with what it adds under the score. The panel on the right holds Equip All, Check again and Save as set, the slot you click (what you wear there, the better item, Equip and a Lock tick) and the list of everything better. **Gear tab layout** under Settings > General shows it as a list instead, a row per slot with the better item, Equip and Lock. The bags are checked when the window opens, so the Optimize Gear button is gone.
  * **Gear to get** is the old Recommendations. The labels of its source list no longer hide under their switches.
  * **Stat Weights** names the spec and mode whose numbers it edits, hides the stats worth nothing to that spec until you tick Show all stats, and asks before it deletes a profile.
  * **Macros & Sets** has two pages, Macros and Sets. The two buttons that both said Equip now say what each does, and the page keeps up with your macros without a Refresh Status button.
  * **Clean-up** folds its filters behind a button, says why each item is listed and why a row cannot be sold here, and keeps up with your worn gear and sets without a Refresh button.
  * **Settings**, below.
  * A **Help** button at the bottom of the sidebar opens the quick guide, rewritten for these tabs.
* **Settings in the window:** every setting is on the window's Settings tab, in five pages: General, Window look, Rating display, Upgrade Toasts and Clean-up. The panel in the game's Options window, the EllesmereUI section and the gear button in the header are gone. `/gsi options` and `/gsi rating` open the tab.
* **Flat or Blizzard look:** Window look switches between GSI's own flat style and the game's buttons, check boxes, slider, scroll bars and border, in greys and gold instead of your class colour, with a sample of each. The look you pick shows after a `/reload` or at the next login.
* **Gear from the bank:** while the bank is open, Gear counts the gear in your character bank too and marks it "(Bank)". The warband bank is left out: its gear is often kept for another character, and equipping BoE gear binds it. Equip takes such an item straight from its bank slot and puts the replaced one there; with the bank closed, chat asks you to open it.
* **Less memory:** at login the addon's data took about 11 MB on every client. Now it is 3.1 MB on an English client and 3.3 to 3.9 MB on the others (Russian 3.7 MB): texts of other languages are no longer loaded, and the catalog of obtainable gear is built when Gear to get first needs it (7.8 to 8.6 MB from then on).
* **Effects against one kind of foe no longer count:** Seal of the Dawn, Rune of the Dawn and Dragon's Blood Necklace scored 40 to 65 for bonuses that work only against Undead or Dragonkin, which ranked them above trinkets that help in every fight. They score 0 now and keep the Situational badge in the tooltip, like every other trinket with such a bonus. Seal of the Dawn's text says +78, its value on WoW Forever. Include situational effects now covers only the raid effects (Annihilator, Nightfall).
* **Tooltips on the first hover:** when an item of the gear a line compares with (worn, or a set kept in your bags or bank) had no data in the client yet, its slot counted as empty, and the item you hovered showed a gain of its whole score; the second hover showed the real loss. The line now shows a grey `(...)` until the data arrives, then the real difference.
* **Texts** of the new window are in all nine languages: Russian translated by hand, the others by machine. The disenchant warning (its window, tooltip lines and settings), which showed in English on French, Spanish, Portuguese, Italian, Korean and Chinese clients, is translated too.
* **The download holds only the addon:** no READMEs, changelog, tools or sim data.

**After updating, restart the game:** the addon's file list changed, so `/reload` is not enough.

---

# GearSetImprover Forever v1.6.6

### UI Modernization & Quality-of-Life
* **Open-Glass Design & Smooth Animations:** Refined the main window, sidebar, overview, and modals with an open hairline-divider layout, `PopIn` fade transitions, `GlassSheen` hover sweeps, breathing ambient mesh glows, and animated sliding toggle switches.
* **Material-Style Sidebar Icons:** Replaced legacy WoW icons in the sidebar and header (`Settings`, `Close`) with crisp 32x32 monochrome Material-style vector icons (`Textures/Icons/ic_*.tga`) and a smoothly gliding active indicator.
* **Macros & Sets 2-Column Grid:** Redesigned the Macro Manager into a clean 2-column grid with created macros grouped at the top and uncreated macros tucked into a collapsible section.
* **Merchant Bottom Tab `GSI(N)`:** Moved the merchant clean-up toggle to a bottom tab next to the vendor tabs showing the live item count `GSI(N)`, and made the panel auto-collapse when empty.
* **Layout & Flicker Fixes:** Fixed button text overflows in Macros & Clean-up, moved the Recommendations raid filter to a second row, fixed the 3D character model pedestal glow, and eliminated refresh flickering.

# GearSetImprover Forever v1.6.5

### Weights for the December Hotfixes, Two-Hander Comparisons, Sets in the Bank & Dual Spec Talents

* **Stat weights simmed again (`Profiles_Sim.lua`):** with wowsims/forever `874b518`, which has items and hotfixes up to December 4 (client 1.60.1.71139). That includes the December 4 hunter hotfix: Volley has a 30 s cooldown, Arcane Shot does 30% less damage, and Hunter's Mark, Trueshot Aura and the hawk are weaker. The sims also take wowsims's other changes since December 1, such as 150–350 ms reactions for every spec and the rotation's timing of major cooldowns. The biggest moves:
  * Hunter AoE profiles no longer run out of mana, so Intellect and MP5 drop to almost nothing and ranged weapon DPS weighs about 50% more.
  * Protection Paladin threat Haste halves (21.2 → 10.9), and Retribution's drops 22%.
  * Fury AoE Crit, Haste and Agility rise 45–70%, and Arms Haste rises 30%.

  All 40 simmed profiles apply.
* **Two-hander vs main hand + off-hand:** a one-hander or an off-hand that would take a two-hander's place is now compared together with the best item you have for the other hand (bags or worn), the way a two-hander is compared with both hands it frees. Before, the dagger and the off-hand that beat a two-hander together each showed as a big downgrade. This works for every class: Dual Wield classes pair a second weapon, an off-hand item or a shield and try the one-hander in either hand. Shield tanks pair a shield only. Cat and Bear Form pair nothing, since no off-hand counts there.
* **Sets kept in the bank:** a tooltip line against a set that is not worn scored the set's bank items as plain items, without their random stats ("... of the Bear") or bonuses. An item compared with that set looked better than it is: +3 in a dungeon, −5 once the set was put on. GSI now remembers your bank's gear each time the bank is open, so a set in the bank scores as it does worn. Open the bank once after updating.
* **Talents of the talent group not active:** with dual spec, the spec whose group was not active was scored with no talents. Restoration lost Natural Instinct while the Feral group was active, so an item's Restoration score changed with the spec switch. Talents now read the ranks bought, the same from either group.

---

# GearSetImprover Forever v1.6.4

### Simmed Stat Weights, Every Client Language, Combat-Safe Windows, Relics & Dual Spec Fixes

* **Stat weights from wowsims sims (`Profiles_Sim.lua`):** 40 damage and tank threat profiles now take weights simmed with wowsims/forever over the hand-made ones. Weapon DPS was weighted 1.6-4x too high in every melee and hunter profile, so high-DPS weapons beat better stat and proc weapons; hit and expertise follow each profile's caps. Healers, tank survival and a few AoE profiles stay hand-made.
* **Recommendations tab:** every slot is ranked by GSI's own score with the weights in use and ranked again when they change. The source filter takes any set of sources (checkboxes; the button shows "Sources: 3 of 7" when they do not fit).
* **Item stats the same in every client language (`TooltipScanner.lua`):** stats are read with WoW Forever's own stat formats first. German, French, Spanish, Italian and Russian clients now read items the same as English; resistance names and Defense fixed.
* **GSI's windows in combat:** the Clean-up and merchant panel Disenchant buttons no longer make GSI's window protected ("Interface action failed"). They leave the window when combat starts and come back after it.
* **Main armor type only:** Best in Bag, upgrade toasts, tooltip comparisons and Recommendations offer the class's main armor type: plate (warriors, paladins) or mail (hunters, shamans) from level 40, leather for druids and rogues. The new option **Offer lighter armor types** (off by default) brings the lighter types back.
* **Relics:** librams, idols and totems are wearable by their class (Clean-up no longer calls a paladin's libram junk) and are scored from wowsims/simbot sims, healers included.
* **Dual spec weights:** each spec's weights take the talents of its own talent group. Putting on the Restoration set while the Feral group was active scored Restoration with the Feral build, so an item's score changed with the outfit worn.
* **Tooltips:** lines against an Equipment Set always name the set, and the spec played no longer shows the same comparison twice. Arrows on item icons score with the weights of the GSI set worn.
* **Upgrade toasts** skip gear above your level; a level up toasts the best upgrade per slot it lets you wear.
* **Clean-up** keeps profession tools, fishing poles and quest items.
* **Set bonus preview:** a set piece that can only replace a piece of the same set no longer counts as one more piece.

---

# GearSetImprover Forever v1.6.3

### Bugfixes, Recommendations Dropdowns & New Icon

* **Fixed `C stack overflow` in `SkinButton` / Recommendations tab (`UI_Shared.lua`, `UI_Tab_Recs.lua`):** `GSI_UI:SkinButton` now installs `HookScript` handlers only once per button instead of stacking duplicate wrappers on repeated refreshes.
* **Fixed `ItemOverlay` texture sublevel error (`ItemOverlay.lua`):** Tier arrows now use sublevels `4..6` (clamped to `<= 7`) so `CreateTexture` never exceeds WoW's valid `-8..7` sublevel range when rendering 3 upgrade arrows.
* **Recommendations filter dropdowns (`UI_Tab_Recs.lua`):** Replaced the source and level cycle buttons with proper dropdown menus matching GSI's header dropdown style.
* **New addon icon (`icon.png`, `Textures/icon.png`):** Updated to the new crisp 256×256 emblem with adjusted `TexCoord` margins across the header and Character Frame tab.

---

# GearSetImprover Forever v1.6.2

### Adaptive Character Frame Tab for EllesmereUI & Custom UIs

* **Automatic horizontal / vertical Character Frame tab layout (`SideTab.lua`):**
  - Automatically detects whether `CharacterFrame.ModeTabs` are arranged horizontally along the bottom (EllesmereUI default bottom tabs, ChonkyCharacterSheet `skinchartabs`) or vertically along the right side (Blizzard default, ElvUI, EllesmereUI "Use Side Tabs", CCS unskinned).
  - Styles the GSI tab as a matching 30px flat dark bottom tab (with icon, `GSI` label, sibling font, hover highlight, active underline, and top-anchored tooltip) when EllesmereUI bottom mode tabs are active.
  - Matches sibling tab scale (e.g. `0.9` in EllesmereUI "Use Side Tabs") and exact tab spacing in both orientations, and re-syncs automatically when `ModeTabs` is shown or resized.

---

# GearSetImprover Forever v1.6.1

### Disenchant Guard on WoW Forever, Dropdown and Taint Fixes

* **Disenchant Value Warning:** the guard against a Disenchant click on a bag item works on WoW Forever. It asked the global `IsCurrentSpell`, which the Forever client does not have (it has `C_Spell.IsCurrentSpell`), so it never noticed a Disenchant cursor.
* **Spec and mode dropdowns** close when you click beside them.
* **Disenchant warning window** no longer writes the global `_`, which can taint Blizzard code.

---

# GearSetImprover Forever v1.6.0

### Recommendations, Ratings on Item Icons, Every Language, Trinkets Scored

Built on v1.5.4: everything in 1.5.2-1.5.4 (Disenchant Value Warning, German language pack) is included.

* **Recommendations tab:** per slot, the gear you can get in WoW Forever that beats what you wear, scored by GSI for your spec (gain and %), with where it comes from: boss and dungeon, quest, vendor, crafting, reputation standing, PvP. Filters for the source and the required level (yours, up to 5 above, any). Only what Forever has: the classic raids it has not opened (Molten Core, Blackwing Lair, Zul'Gurub, Ahn'Qiraj, Naxxramas) are left out; loot of the raids opening on 9 December 2026 is marked with the date and can be hidden. Hover for the item and all its sources; Shift-click links it, Ctrl-click tries it on. The catalog (LibForeverItemData `Data/Catalog.lua`) comes from wowsims/forever.
  - Trinkets are ranked by Wowhead's WoW Forever Best in Slot guide of the spec GSI scores for: the guide's trinkets first, by tier (BiS, Great, Good, situational) and in its order, then the rest by GSI gain; the row shows the tier, the tooltip the place in the guide. The lists (all 28 guides, Feral DPS and tank apart) are in LibForeverTrinketData `Data/BiS.lua`, built by `tools/forever-data/bis.js`.

* **Rating on item icons (`ItemOverlay.lua`):** an arrow, a number or both over gear that is better (optionally also worse) than what you wear, in the bags, the bank, at merchants, in the loot window, in **EllesmereUI Bags** (grid and list view, via its overlay API) and in Baganator.
  - Every element has its settings on a new page **Rating display** (Options > AddOns > GearSetImprover, the EllesmereUI panel, `/gsi rating`): tooltip score lines on/off; icon marks on/off; arrow, number or both; difference, percent or the item's own score; minimum difference; worse gear too; green/red or custom-coloured arrows; colours; arrow and number size; position on the icon and shift; which windows. Two sample icons show the look.
  - Quest rewards too: the choices and rewards at the quest giver, in the quest log and on the map. Any upgrade is marked by default (the minimum difference starts at 0; whole items score a point or two at low levels), and filling an empty slot always counts. The EllesmereUI page shows the sample icons as well, so a change of look shows at once.
  - One, two or three arrows by the size of the difference in percent of what you wear (steps 5% and 15% by default, both adjustable; gear for an empty slot gets three); on by default, can be turned off. The sample icons show all three.
* **One place for settings:** the GSI window has no Settings tab any more. The spec cards (tooltip lines, Equipment Sets and their weights, talent group) are on the **Macros & Sets** tab under the macros, with the Clean-up disenchant macro beside "Create All Macros"; the switches are in the settings (the gear in the window header, Options > AddOns, the EllesmereUI panel), which now also has the spec and set switches in Options > AddOns.
* **Every language of the WoW Forever client:** German, French, Spanish (and Mexican Spanish), Brazilian Portuguese, Italian, Korean, Simplified and Traditional Chinese next to English and Russian.
  - Item stats no longer depend on the client language: stats the game's API leaves out (spell power, hit, crit, MP5, resistances, ...) come by item ID from LibForeverItemData (wowsims data) where the tooltip text cannot be read.
* **Trinkets are scored:** their Equip stats plus Use and proc effects (stats, damage, healing, absorbs, mana, extra attacks), from the new LibForeverTrinketData library; where wowsims has simmed a trinket for your spec, its simmed DPS is used.
* **Feral Combat skill** ("Increased Feral Combat +1", Shaper's Terrace gear) counts as weapon skill for Feral Cat and Bear.

---

# GearSetImprover Forever v1.5.4

### Full German (`deDE`) Language Pack

* **German (`deDE`) Localization (`Locales/deDE/`):**
  - Added complete German translations across `Bags.lua`, `Macros.lua`, `Scores.lua`, `Settings.lua`, and `Window.lua`, covering the main window, tabs, tooltips, stat & specialization names, macro manager, settings (GSI, Blizzard Options, EllesmereUI), upgrade toasts, and Disenchant Value Warnings.
  - Added localized `Notes-deDE` metadata in `GearSetImprover.toc`.

---

# GearSetImprover Forever v1.5.3

### English Consistency & Localization Cleanup

* **Consistent English Default UI (`Locales/Locales.lua`):** Removed partial `deDE` translation overrides so all new Disenchant Value Warning strings remain in English on non-Russian clients until a complete `deDE` language pack is added.
* **Complete Russian (`ruRU`) Settings & Changelog (`Locales/ruRU/Settings.lua`, `Locales/ruRU/Window.lua`):** Added Russian translations for the new Disenchant Value Warning settings and changelog entries.

---

# GearSetImprover Forever v1.5.2

### Disenchant Value Warning, Multi-Database AH Pricing & Bag Protection

* **Disenchant Value Protection & Confirmation Modal (`JunkTab.lua`):**
  - Prevents accidentally disenchanting items whose expected material value is lower than their **Vendor sell price** or **Auction House price**.
  - Displays a side-by-side price comparison popup (`GSI_DEWarningModal`) with 1-click **Disenchant Anyway** (`SecureActionButtonTemplate`), **Skip Item**, and **Lock Item** actions.
* **Simple Disenchant Tooltip & Multi-Database Price Support:**
  - Integrates with **Simple Disenchant Tooltip** for expected disenchant outcomes (including locale-safe numeric `classID` armor/weapon classification for non-English clients).
  - Automatically queries **TradeSkillMaster (TSM)**, **Auctionizer**, **Auctionator**, and **Blackthornes Tradeskills (`Blackthornes_TS`)** (with random-suffix item link support and WoW Forever tooltip vendor sell price resolution).
* **Every Disenchant Workflow Covered (`JunkTab.lua`, `TooltipHook.lua`):**
  - Protects Clean-up per-item buttons (`! Disenchant` visual badge), batch Clean-up & Merchant `DE` buttons, the `GSI: DE Clean` action bar macro, and **direct Spellbook/Actionbar Disenchant clicks in bags** (`GSI_BagDisenchantGuard`).
  - Appends a live **`! Do not disenchant`** value-loss indicator to item tooltips when hovering affected items.
* **Configurable Settings & Localization (`UI_Tab_Settings.lua`, `UI_BlizzardOptions.lua`, `EllesmereUI.lua`, `Locales/`):**
  - Toggleable in GSI Settings, Blizzard AddOn Options, and EllesmereUI (including optional AH price comparison on Soulbound items), with English default text and Russian (`ruRU`) localization.

---

# GearSetImprover Forever v1.5.1

### Russian Translation, Spec Cards, Sets & Weights in Sync, EllesmereUI

Built on v1.5.0: everything in it is included.

* **Russian translation (`Locales/`):** windows, tabs, tooltips, upgrade toasts, settings and chat lines are in Russian on Russian clients.
  - The Equipment Sets GSI saves get names in the client's language without the `GSI:` prefix (`Кошка`, `Исцеление АоЕ`); sets with the older `GSI: ...` names are renamed by themselves, with their spec links and weights.
  - Further languages can be added as a folder in `Locales/`.
* **Specs, Equipment Sets & Weights (Settings tab):** one card per spec with its tooltip lines, its sets and the weights each set turns on (Single Target / AoE, Survival / Threat, or keep), adding and removing sets, back to Auto, and its talent group.
* **Sets and weights follow each other (on by default, both can be turned off):**
  - Putting on a set (GSI, the Equipment Manager, other addons) makes its spec the one scored and turns its weights on.
  - Picking a mode or a spec in GSI's header (or `/gsi mode`, `/gsi spec`) puts on that spec's set for those weights.
* **"Which set?" prompt** in the upgrade toast's look, with each set's weights.
* **Tooltips:** one two-column line per score (spec and mode left, score right), the spec you play first in its class colour, the other specs after an empty line, a spec icon on every line.
* **Upgrade toasts** wait 3 seconds after a spec change, and while the set prompt is open, then are scored against the gear you wear.
* **Dual spec:** an interrupted talent group switch no longer blocks the next press of the macro.
* **EllesmereUI:** a GearSetImprover section in the EllesmereUI options panel; GSI's text uses EllesmereUI's font and outline.

---

# GearSetImprover Forever v1.5.0

### Build 1.60.1.71091 Stat Audit, Live `C_Traits` Talent Integration & Modularization

* **WoW: Forever Hotfixes (Nov 19–25, 2026):**
  - **Balance Druid (`druide_gleichgewicht` & `_aoe`):** Updated for *Moonkin Form* (+10% Arcane/Nature dmg), *Dreamstate* replacing *Moonfury* (Spirit sustain), *Eclipse* (+7/13/20% permanent Wrath Crit), *Starlight Wrath* (-0.5s Starfire cast), and *Hurricane* final-tick + *Genesis* scaling.
  - **Beast Mastery Hunter (`j_ger_tierherrschaft` & `_aoe`):** Recalibrated `Crit` (`12.65`), `AP`/`RAP` (`0.44`), `Hit`, `Haste`, and `RangedDPS` following the pet 0%-melee-crit and *Summoned Hawks* fixes.
  - **Paladin / Shadow Priest / Resto Shaman / Combat Rogue AoE:** Updated for *Exorcism* crits, *Dark Inspiration* Mind Flay Spirit fix, *Riptide* HoT-only SP scaling, and *Blade Flurry* + *Shank* cleave.
  - **Set Bonuses (`SetBonus.lua`):** Updated *Feralheart Raiment* 4pc (4 Energy/s for 5s proc) and *Stormshroud Armor* 3pc (nerfed to 3% / 18 Energy).
* **Critical Bug Fixes:**
  - **Live `C_Traits` Talent Integration (`TalentIntegration.lua`):** Rewrote talent reader to use WoW Forever's live `C_ClassTalents` / `C_Traits` API via exact `nodeID`s & `spellID`s (with event-cached snapshots and legacy `GetTalentInfo` fallback), plus `TRAIT_NODE_CHANGED`, `TRAIT_CONFIG_UPDATED`, and `ACTIVE_TALENT_GROUP_CHANGED` event hooks.
  - **Off-Spec Talent Bleed Fix (`StatWeights.lua`):** Off-spec scoring no longer applies active-spec 0-rank talent overrides.
  - **GUID-Safe Spec Sets (`SpecSets.lua`):** Replaced `Name-Realm` character keys with `UnitGUID("player")` + automatic legacy migration (fixes Nov 20 surname/empty-realm update).
  - **Rogue 1H Axes (`ClassicData.lua`, `JunkTab.lua`):** Fixed Clean-up falsely flagging 1H Axes as unusable on Rogues.
* **Modern Flat Material UI Redesign (`UI_Shared.lua`, `UI.lua`, `UI_Tab_Overview.lua`, `UI_Tab_Gear.lua`, `UI_Tab_Macros.lua`, `UI_Tab_BiB.lua`, `JunkTab.lua`, `MerchantOverlay.lua`, `UI_Tab_Weights.lua`, `UI_Tab_Settings.lua`, `UI_Modals.lua`):**
  - **Frameless Hero Header & Liquid Stat Bars:** Replaced boxed Hero cards with a frameless 3D portrait + 3 hairline-separated KPI columns, and widened Overview stat bars (`365x14`) with a class-colored flowing liquid wave animation and `1.0s` left-to-right fill on open.
  - **2-Column Character-Window Gear Slots:** Redesigned `Gear Slots` into a borderless 2-column `PaperDoll` layout with per-slot empty silhouettes, quality micro-borders, and tonal status pills.
  - **Homogeneous Flat Controls:** Replaced row backgrounds with `1px` hairline dividers across all tabs, added flat Material vector dropdown chevrons (`∨` / `∧`), stripped native Blizzard checkbox frames for clean vector checkmarks, and added async `GET_ITEM_INFO_RECEIVED` name/score resolution for uncached items.
* **Modularization & Performance:**
  - Split `Profiles_v2_2.lua` into `modules/profiles/` (`Profiles_Core`, `Plate`, `Mail`, `Leather`, `Cloth`) with memoized weight normalization.
  - Extracted `TooltipScanner.lua`, `CapMath.lua`, `EquipManager.lua`, `SpecSets.lua`, and `MacroPresets.lua`, and added revision-based weight caching (`GetWeightsReadOnly`).

---

# GearSetImprover Forever v1.4.6

### Cleaner Tooltip Lines & Active Spec Highlight

* **Tooltip Score Lines (`TooltipHook.lua`, `TooltipCache.lua`):**
  - Score lines name only the spec, the mode and the set: `Restoration AoE vs Resto AoE: 11.19 (+4.05)` instead of `GSI Score (Restoration AoE vs GSI: Resto AoE): 11.19 (+4.05)`.
  - Lines of the spec you play start with its specialization icon and use a slightly larger, outlined font instead of the green `*` marker.
* **Missing Set Lines for the Active Spec (`TooltipHook.lua`):**
  - A fully equipped set of the spec you play no longer hides its line when the set's mode is not ticked in Tooltip Orientations (e.g. Restoration with *Single* ticked and `GSI: Resto AoE` worn now keeps the AoE line), so the tooltip shows the same lines whichever spec you play.

---

# GearSetImprover Forever v1.4.5

### Dual Spec Macro, Equipment Sets per Spec & Set Comparison Tooltips

* **Dual Spec Switching (`UI.lua`, `UI_Tab_Macros.lua`, `StatWeights.lua`):**
  - New **GSI Dual Spec** macro (`/gsi toggle`, also `/gsi go` alone): switches to the other talent group and, once it is active, equips the gear of the spec that group plays.
  - `/gsi go <spec> [mode]` (e.g. `/gsi go bear`, `/gsi go cat aoe`) switches to the talent group of that spec, sets the Feral Cat/Bear role and equips the spec's set (or the best bag gear when it has none).
  - Each spec is tied to a talent group: **Auto** (the group whose most-used tree is the spec's) or chosen in Settings, e.g. separate Cat and Bear builds.
  - The macro icon shows the specialization it switches to and updates after every switch or talent change (outside combat). The Dual Spec row has no Equip button and saves no Equipment Set of its own.
* **Equipment Sets per Spec (`UI_Tab_Settings.lua`, `UI_Tab_Macros.lua`):**
  - By default a spec uses the sets GSI saved for it from the Macros tab (`GSI: Cat ST`, `GSI: Resto AoE`, ...); one or more Equipment Manager sets can be ticked in Settings instead.
  - When a spec has several sets, a window asks which one to put on (Esc keeps the current gear). After a talent group switch the Feral group offers both the Cat and the Bear sets; picking one sets the Feral role.
* **Set Comparison in Tooltips (`TooltipHook.lua`, `CompareEngine.lua`):**
  - **Compare with every spec's sets** (Settings, on by default): every spec of your class gets one tooltip line per Equipment Set it has (`vs <set>`), ticked in Tooltip Orientations or not. A set GSI saved for a mode is scored with that mode's weights. Lines are grouped spec by spec.
  - The active spec keeps its lines against the gear you wear and adds its sets that are not fully equipped.
* **Official Specialization Icons (`ClassicData.lua`, `UI_Tab_Macros.lua`):**
  - All 28 specs use the game's official specialization icons (Rogue Combat takes Outlaw's, Feral Bear and Cat take Guardian's and Feral's). Fixes Feral Cat showing the Travel Form icon.
  - The main macro preset of each spec uses the same icon; press **Update** on an existing macro to refresh it.

---

# GearSetImprover Forever v1.4.4

### Forever Auto-Spec, Per-Spec Equipment Sets, Live Rescoring & Russian (`ruRU`) Client Support

*Thanks to **Danpiel** for the community contributions integrated into this release.*

* **Automatic WoW Forever Spec Detection (`StatWeights.lua`, `UI.lua`, `UI_Tab_Macros.lua`):**
  - Reads active WoW Forever talent trees via `C_ClassTalents` / `C_Traits` trait groups (`C_Traits.GetGroupDisplayInfoByTreeID`, `C_Traits.GetGroupCurrencyInfo`) instead of relying on single-spec `C_SpecializationInfo`, picking the tree with the most points spent.
  - Added **Auto** mode to the header spec dropdown (`Auto: <Spec>`) and `/gsi spec auto` (default), keeping Feral Druid Cat/Bear role selection in Auto mode and guarding against transient login/talent-reload states (`traitTreesSeen`).
* **Equipment Set per Specialization (`UI_Tab_Settings.lua`, `UI_Tab_Macros.lua`, `UI.lua`):**
  - Added a **Specialization & Equipment Set per Spec** section in the Settings tab to bind a Blizzard Equipment Manager set to each specialization (stored per character).
  - Automatically equips the bound set when the detected specialization changes (queued until combat ends if needed, toggleable in Settings), or manually via `/gsi set`.
* **Live Rescoring & Chat-Spam Fix (`GearSetImprover.lua`, `TooltipHook.lua`, `UI_Tab_BiB.lua`, `UI_Tab_Overview.lua`, `UpgradeToast.lua`):**
  - Open item tooltips (`RefreshShownTooltips`), shown/queued upgrade toasts (`ReevaluatePending`), and Best in Bag results (`MarkScanStale`) now rescore automatically on spec and talent changes.
  - Deduplicated `"Upgrade(s) found"` chat output so it prints once per scan, and only when results change after automatic rescans.
* **Weapon DPS/Speed, API Stat Mappings, Russian (`ruRU`) Client Support & Diagnostics (`ItemScore.lua`, `Config.lua`, `SetBonus.lua`, `UI.lua`):**
  - Weapon DPS now reads directly from `GetItemStats` (`ITEM_MOD_DAMAGE_PER_SECOND*`) with tooltip fallback, and weapon speed scans both left and right tooltip columns (`TextRight`) across all locales.
  - Added `RESISTANCE0_NAME` (`Armor`), `RESISTANCE2..6_NAME` (Resistances), `ITEM_MOD_FERAL_ATTACK_POWER*`, and `ITEM_MOD_EXPERTISE_RATING*` (`AvoidanceReduction`) to `GSI_Config.StatMap`, with double-count guards in EN/DE parsing.
  - Added Cyrillic UTF-8 tooltip parsing (`ParseRussianLine` / `LowerUTF8`) and automatic tooltip-based set bonus learning (`GearSetImproverDB.learnedSets`) for clients whose set names are not in the EN/DE table (`ruRU`).
  - Added `/gsi dump` (and `/gsi dump clear`) to save item/tooltip/spec diagnostics to `GearSetImproverDB._dump`.

---

# GearSetImprover Forever v1.4.3

### Cross-Class Rating Fix, Tank & Caster Audit

* **Critical Rating-vs-Percent API Fix (`ItemScore.lua`, `Config.lua`):**
  - Fixed `C_Item.GetItemStats()` returning internal Level-60 combat ratings (e.g., `14` rating per `1%` Crit) for `ITEM_MOD_*_RATING*` stats instead of flat percentages, which previously inflated Crit, Hit, Haste, Dodge, Parry, Block, and Defense scores and broke hit caps across all 9 classes.
  - Tooltip flat percentages now take priority, with Level-60 converted API fallbacks (`Crit /14`, `Hit /10`, `Haste /10`, `Dodge /12`, `Parry /15`, `Block /5`, `Defense /1.5`, `Expertise /10`; Armor Penetration remains flat).
  - Added `ITEM_MOD_POWER_REGEN0_SHORT` MP5 mapping to `GSI_Config.StatMap`.
* **Caster, Hybrid & Healer Scoring & Per-Threshold Set Bonuses (`ItemScore.lua`, `SetBonus.lua`, `OptimizationEngine.lua`, `EnchantBonus.lua`, `Profiles_v2_2.lua`, `Config.lua`):**
  - Fixed +33% / +88% `SpellPower` + `HealingPower` double-counting for non-healers on universal spell power items and Forever dual-stat healing items.
  - Fixed German pure-healing (`Heilung um bis zu X`) and school-damage (`Schattenzauberschaden`) tooltip parsing so pure healing never leaks into `SpellPower` or `hasUniversalSP` and school damage is not double-counted; added symmetric English reversed dual-stat damage/healing patterns.
  - Switched set bonus `SpellPower`/`HealingPower` scoring to per-threshold evaluation in `SetBonus.lua` and `OptimizationEngine.lua`, fixing +100% healer and +33% non-healer set bonus double-counting without breaking multi-threshold sets (e.g., *Soulforge*, *Devout*).
  - Zeroed out Priest healer `HOLY`/`SHADOW` damage weights (`priester_heilig`, `priester_disziplin`, ST & AoE) to match `healer_spell_damage_weight = 0`.
  - Extended healer universal spell power routing in `EnchantBonus.lua` to ZG/Naxxramas enchants (`2587`, `2588`, `2589`, `2605`, `2721`).
* **Cross-Class Weight, Cap & AoE Calibration (`Profiles_v2_2.lua`, `Config.lua`, `TalentIntegration.lua`, `ItemScore.lua`, `OptimizationEngine.lua`):**
  - Closed the `TertiaryWeights.Spirit = 0.2` leak (`Spirit = 0.0` fallback + explicit `SPI` across all 56 profiles and `Config.DefaultWeights`).
  - Calibrated Feral Bear Survival/Threat (`AGI`, `WEAPON_DPS_MH = 1.35 / 5.50`, `SPELL_DMG/NATURE = 0.00`), Protection Warrior (`WEAPON_DPS_MH = 1.15 / 4.20`, `AP/ARP`, corrected Shield Slam / Devastate notes), and Protection Paladin (`WEAPON_DPS_MH = 1.05`, `INT/MP5/AP/WEAPON_SKILL/ARP`) stats and caps (`DEFENSE`, `AVOID_RED`, `WEAPON_SKILL`).
  - Added missing `ARP` weights and missing `WEAPON_SKILL` (`305/308` ST, `305` AoE) and `AVOID_RED` (`5.6%` ST, `4.5%` AoE) caps across all physical ST & AoE profiles, zeroed Cat `INT`/`SPI`, and fixed AoE primary-stat inversions (Rogue, Hunter, Feral Cat, Enhancement Shaman, Retribution Paladin).
  - Updated WoW Forever Feral Druid talent rules (`Thick Hide -> Defense`, `Natural Reaction -> Dodge`, `Blood Frenzy -> Crit`).
* **Tooltip Parser & Engine Parity (`ItemScore.lua`, `OptimizationEngine.lua`):**
  - Excluded `Enchanted:` / `Verzaubert:` lines from base tooltip stat parsing so enchants respect `ignoreEnchants` and never double-count with `EnchantBonus.lua`.
  - Normalized UTF-8 German uppercase umlauts (`Ä/Ö/Ü`) and expanded DE/EN Dodge, Parry, Defense (`Increased Defense +X`), and Weapon Skill parsing (including `WAND`/`Zauberstäbe`, `CROSSBOW`/`Armbrüste`, `THROWN`/`Wurfwaffen`, profession skill exclusion, and self-weapon skill matching such as *Maladath*).
  - Aligned Shaman `Tidal Focus` hit detection in `ItemScore.lua` and `GetBaselineCapStats` (`UnitDefenseSkill`, `GetRangedHitModifier`, `CR_HIT_*`, Caster `SpellHitCap` guard) in `OptimizationEngine.lua`.

---

# GearSetImprover Forever v1.4.2

### TooltipHook Login Error Hotfix

* **Fixed `Module TooltipHook error` on Login (`TooltipHook.lua`):**
  - Guarded legacy `OnTooltipSetItem` script hooking in `HookTip()` with `tip.HasScript and tip:HasScript("OnTooltipSetItem")`.
  - Prevents `bad argument #2 to '?' (Usage: self:HookScript(...))` on the WoW Forever client, which uses `TooltipDataProcessor` and does not expose `OnTooltipSetItem` on `GameTooltip`.
  - Ensures `GSI_TooltipHook:Initialize()` completes cleanly so `SetHyperlink` hooks, profile/equipment/talent cache invalidation hooks, and the tooltip cache event frame are always registered.

---

# GearSetImprover Forever v1.4.1

### Shield-Tank Weapon Rule Fix (Protection Warrior & Protection Paladin)

* **Strict 1H + Shield Enforcement for Shield-Tank Specs:**
  - Fixed an issue reported on CurseForge (`Gray989`) where Two-Handed (`INVTYPE_2HWEAPON`) or Dual-Wield Off-Hand weapons could outscore 1H + Shield setups for Protection Warriors (`WARRIOR` Spec 3) and Protection Paladins (`PALADIN` Spec 2) in both `Survival` and `Threat/DMG` modes.
  - Updated `ItemScore.lua`, `OptimizationEngine.lua`, `CompareEngine.lua`, and `Overrides.lua` to score incompatible off-spec weapons (`INVTYPE_2HWEAPON`, `INVTYPE_WEAPONOFFHAND`, `INVTYPE_HOLDABLE`, and non-shield items evaluated for `INVSLOT_OFFHAND`) as `0`, disable slow-2H `speedMultiplier` scaling for Shield-Tank specs, exclude 2H/DW combinations in bag scans and weapon-pair optimization, and suppress 2H/DW/Holdable proc overrides and upgrade tooltip recommendations in Prot specs.
  - Zeroed out lingering `WEAPON_DPS_OH` / `WeaponDamageOH` (`2.80` -> `0.00`) on Protection Warrior Threat in `Profiles_v2_2.lua` (`krieger_schutz_threat`) and `Config.lua`.
  - Updated **Clean-up (`JunkTab.lua`)** so off-spec 2H weapons, Dual-Wield off-hands, and Holdables in Shield-Tank specs (as well as Holdables in Feral Druid specs) are protected from being flagged as obsolete junk when scoring `0`.

---

# GearSetImprover Forever v1.4.0

### Post-Launch Hotfix Audit (Build 1.60.1.70755 / Stand 2026-11-19), Enchant DPS Fix & Set/Proc Expansion
- **Klassen- & Spec-Feintuning (`Profiles_v2_2.lua`, `Config.lua`, `ItemScore.lua`)**:
  - **Druide**: Feral Cat `WeaponDamage` in `Profiles_v2_2.lua`, `Config.lua` und `ItemScore.lua` einheitlich auf `8.30 EP` synchronisiert (`CRIT: 13.20`) und Notizen an *Primal Bite*, *Shifting Power*, *Blood Frenzy*, *Natural Instinct* sowie +115 % Bären-Bedrohung angepasst (ohne entferntes *Berserk*).
  - **Krieger**: Furor an entferntes *Raging Blows* angepasst (MH-only Wirbelwind, *Reckless Swings*, *Improved Whirlwind*, 3-Rang *Flurry*: `WEAPON_DPS_MH: 8.80` ST / `10.80` AoE, `WEAPON_DPS_OH: 4.40` ST / `4.80` AoE, `HASTE: 11.40`); Waffen `WEAPON_DPS_MH: 12.20` (15s Slam CD); Schutz `BLOCK_VALUE: 0.95` / `1.05` (2-Ladungen Shield Block, 20 % Defiance).
  - **Schurke**: Meucheln `WEAPON_DPS_OH: 5.40` ST / `6.40` AoE und `WEAPON_DPS_MH: 9.10` (*Mutilate* 90 % MH+OH Waffenschaden); Täuschung `STR: 0.58`, `AP: 0.54`, `CRIT: 12.90` (*Death Mark*, *Boot Knife*).
  - **Schamane**: Verstärker `INT: 0.90`, `SPELL_DMG: 0.48`, `NATURE: 0.52`, `HEAL: 0.16` (*Mental Dexterity* 100 % INT->AP, *Maelstrom Weapon* 10 PPM); Elementar `NATURE: 1.12`, `FIRE: 0.25`, `FROST: 0.20`, `SPELL_CRIT: 13.60` (71.4 % SP Blitzschlag/Kettenblitz, 30 % *Lightning Overload*).
  - **Hexenmeister, Paladin, Jäger & Magier**: Gebrechen (`SHADOW: 1.05`, `SPELL_CRIT: 12.40`, `SPELL_HASTE: 12.90` für *Wrack*, *Soul Siphon* 36 %, *Pandemic*), Vergelter (`INT: 0.32`, `WEAPON_DPS_MH: 11.80`), Schutz-Paladin (`SPELL_DMG/HOLY: 0.95`), Heilig-Paladin (`SPI: 0.35`), Treffsicherheit/Überleben (`INT: 0.35`, `CRIT: 13.85`, `WEAPON_DPS_OH: 4.65`, `j_ger_ueberleben_aoe` vervollständigt), Frost-Magier (`SPELL_CRIT: 12.60`), Feuer-Magier (`FROST: 0.15` für *Frostfire Bolt*) und Arkan-Magier (`INT: 0.60`).
- **Talent- & Rassen-Feintuning (`TalentIntegration.lua`, `RaceBonus.lua`)**:
  - `GetShamanEnhancementIntWeight()` auf max. `0.90 EP` kalibriert (`0.20 + rMD * 0.17 + rMQ * 0.095`).
  - Fehlerhafte `Defiance -> Defense` Regel entfernt und durch `Thick Hide -> Armor` sowie 12 neue Crit-/Primärstat-Talentregeln (*Pandemic*, *Impale*, *Mortal Shots*, *Predator's Edge*, *Ice Shards*, *Elemental Fury*, *Vengeance*, *Heart of the Wild*, *Demonic Embrace*, *Survivalist*, *Arcane Mind*) ersetzt.
  - Gnom *Eureka!* um `RangedAttackPower = 1.01` ergänzt.
- **Waffen-/Zielfernrohr-Enchant-Fix & Neue Verzauberungen (`EnchantBonus.lua`)**:
  - Flache Waffenschadens- und Scope-Verzauberungen in korrekte DPS-Äquivalente umgerechnet (verhindert 4x Überbewertung von *Superior Impact* / *Superior Striking* / *Sniper Scope*) und Naxxramas-Schulterverzauberungen (`2715`-`2721`), Schild-Verzauberungen (`926`, `1890`, `2653`-`2655`) sowie Mithrilsporen (`464`) ergänzt.
- **Dungeon Sets 2 (T0.5), Scholomance-Sets & Waffen/Rüstungs-Overrides (`SetBonus.lua`, `Overrides.lua`, `overrides.json`)**:
  - Alle 9 Tier-0.5-Sets (inkl. deutscher Aliase), `"Vestments of the Devout"` Alias, *Dal'Rend's Arms*, *Black Dragonscale* (`maxEquipped = 1`) und 4 Scholomance-Sets ergänzt.
  - 13 bekannte Nicht-Trinket-Procs/On-Use-Items in `Overrides.lua` & `overrides.json` aufgenommen (*Felstriker*, *Bonereaver's Edge*, *Annihilator*, *Nightfall*, *Deathbringer*, *Vis'kag*, *Perdition's Blade*, *Flurry Axe*, *Thrash Blade*, *Runeblade of Baron Rivendare*, *Manual Crowd Pummeler*, *Storm Gauntlets*, *Cloudkeeper Legplates*).
- **Core-Engine, Dual-Wield & Set-Bonus-Optimierungen (`SetBonus.lua`, `Overrides.lua`, `ItemScore.lua`, `OptimizationEngine.lua`, `JunkTab.lua`, `TooltipHook.lua`, `MinimapButton.lua`, `UI_Tab_Overview.lua`)**:
  - Event-basiertes Set-Bonus-Tracking mit Alias-Normalisierung (`GetSetDefinition`) und doppelzählungsfreier Schwellen-Berechnung; `GetSetBonusScore` berücksichtigt nun das aktive `weights`-Profil.
  - Spec-/rollenspezifische Override-Filterung (`meleeHitProc`, `physicalOnly`, `casterOnly`), sodass Caster/Heiler oder Ranged-Hunter keine Nahkampf-Procs mehr angerechnet bekommen.
  - Off-Hand-/Dolch-Waffenparität zwischen `ItemScore.lua` und `OptimizationEngine.lua`, `RangedDPS`-Support für benutzerdefinierte Gewichte sowie vollständige 43-Stat-Aggregation (inkl. passiver Trinket-Stats) in `CalculateStats()`.
  - Slot-spezifischer Dual-Wield-/Multi-Slot-Vergleich und `NUM_BAG_SLOTS`-Unterstützung im Clean-up-Scanner (`JunkTab.lua`).
  - Mode-gescopte Cache-/Profil-Lookups (`CLASS-SPEC:MODE`) in `TooltipHook.lua` und `MinimapButton.lua` sowie korrigierte Weakest-Slot-Erkennung im Overview-Tab.

# GearSetImprover Forever v1.3.9

### Dediziertes AoE-System, Klassen- & Cap-Re-Audit, Caster Spell-Hit-Fix & UI-Harmonisierung
- **25 Dedizierte AoE- & Trash-Profile (`Profiles_v2_2.lua`)**:
  - Vollständige mathematische Entkopplung aller 9 Klassen im `AoE / Trash`-Modus (zuvor spiegelten `:AOE` Aufrufe meist das Single-Target-Profil).
  - Angepasste Trash-Hit-Caps (6.0 % Nah-/Fernkampf, 10.0 % Zauber) und Cleave-Gewichtungen für alle Spezialisierungen (Sweeping Strikes, Blade Flurry, Hurricane, Flamestrike, Rain of Fire, Multi-Dotting, Chain Heal, etc.).
- **Caster Spell-Hit-Cap Bypass behoben (`ItemScore.lua`)**:
  - `ItemScore.lua` prüfte Hit-Caps ausschließlich auf `caps.HIT`. Da Caster-Profile `caps.SPELL_HIT` definieren, wurde Spell-Hit über das 16 % Cap hinaus ungebremst linear weitergewertet. Durch die Prüfung auf `caps.HIT or caps.SPELL_HIT` greift die Deckelung nun für alle Zauberklassen fehlerfrei.
- **Beseitigung der AP/STR-Inversion im AoE (`StatWeights.lua`)**:
  - Im AoE-Modus wird Stärke (`Strength * 1.20`) nun synchron zu Angriffskraft skaliert, um zu verhindern, dass 10 AP mehr Punkte liefern als 5 STR.
  - Schulspezifische Zaubermächte (`FireSpellPower`, `FrostSpellPower`, etc.) werden im generischen AoE-Modus ebenfalls um 20 % skaliert.
  - Dedizierte AoE-Profile (`isAoEProfile`) verhindern Mehrfach-Multiplikationen.
- **Klassen- & Cap-Korrekturen (`Profiles_v2_2.lua`)**:
  - **Krieger**: Fehlende `caps.WEAPON_SKILL` (Soft-Cap 308) in `krieger_waffen`, `krieger_schutz` und `krieger_schutz_threat` ergänzt. `caps.DEFENSE` (Cap 440) in `krieger_schutz_threat` nachgetragen. Furor Offhand-DPS auf 5.20 EP und Haste auf 11.20 EP angepasst.
  - **Paladin**: Rüstungsgewicht in `paladin_schutz` (0.045 EP) und `paladin_schutz_threat` (0.035 EP) nachgetragen. Heilig MP5 auf 2.30 EP aufgewertet (Illumination Nerf auf 50 % Refund).
  - **Schurke**: Täuschung (`schurke_taeuschung`) Hit-Tiers nachgetragen (0–9 % Gelb-Cap mit 13.80 EP, 9–27 % DW-White-Cap mit 4.60 EP).
  - **Hexenmeister**: Zerstörung Feuer-Zaubermacht (`FIRE: 1.02`) über generische Zaubermacht gestellt (`SHADOW: 0.75`), passend zur Incinerate-Mechanik in WoW Forever.
  - **Druide**: Bär Verteidigungswertung auf 1.55 EP und `above_w` auf 0.85 EP angehoben (Thick Hide Rüstungsskalierung über 300 Verteidigung).
- **Talent-Integration (`TalentIntegration.lua`)**:
  - Priester: *Schattenfokus* (+1 % Zaubertrefferchance je Rang bis zu 5 %) integriert.
  - Paladin: *Präzision* (+1 % Hit/Rang bis 3 %) und *Göttliche Präzision* (+4 % Zauber-Hit/Rang bis 8 %) integriert.
  - Schamane: *Geistige Gewandtheit* (Mental Dexterity) Cap auf 0.90 EP angehoben (100 % Int zu AP).
  - Paladin: *Ehrfurcht* auf 2 Ränge (max. 0.60 EP) und *Champion des Lichts* auf 5 Ränge (max. 0.39 EP) korrigiert.
- **GUI-, UX- & Typografie-Optimierungen (`UI_*.lua`, `UI_Shared.lua`)**:
  - **Zweihandwaffen Weakest-Slot Fix (`UI_Tab_Overview.lua`)**: Bei ausgerüsteter 2H-Waffe wird der leere Nebenhand-Slot bei der Schwachstellenanalyse ignoriert (verhindert fälschliche "Weakest Slot: Off Hand" Meldung).
  - **Hover-Highlight Card Skinning Schutz**: Destruktive `SetScript("OnEnter")` Aufrufe in `UI_Tab_Overview.lua` und `UI_Tab_Gear.lua` durch sauberes `HookScript` ersetzt, um Obsidian-Glass Randglühen und Farbverläufe beim Hover zu bewahren.
  - **100 % Font Expressway Konsistenz**: Alle Schaltflächen der Blizzard Interface Options sowie sekundäre Action-Buttons (Toast Anchor Lock, Log Export) wurden mit `SkinButton` und `Expressway.ttf` harmonisiert.
  - **Makro-Presets**: `GSI: Arms AoE`, `GSI: Holy AoE` und `GSI: Ret AoE` hinzugefügt.

# GearSetImprover Forever v1.3.8

### WoW 12.1 (TOC 16001) Hardware-Secure Toast Equip & ItemGUID Auto-Dismiss (UpgradeToast.lua, UI_Tab_BiB.lua, GearSetImprover.lua)
- **Fixed Silent ADDON_ACTION_FORBIDDEN False-Positive in UseContainerItem**:
  - On the WoW Forever 12.1 (Interface: 16001) client engine, calling C_Container.UseContainerItem(bag, slot) from addon Lua to equip gear is protected (ADDON_ACTION_FORBIDDEN), but returns 
il silently without raising a Lua error in pcall(). Previously, if ok and not CursorHasItem() evaluated to 	rue, immediately skipping EquipItemByName and PickupContainerItem + EquipCursorItem, blacklisting the item, and closing the Toast while the item remained in the bag.
  - Removed UseContainerItem completely from all gear-equip paths (UpgradeToast.lua and UI_Tab_BiB.lua).
- **Native InsecureActionButtonTemplate Hardware-Event Overlay (UpgradeToast.lua & UI_Tab_BiB.lua)**:
  - Added GSI_UpgradeToastActionOverlay (InsecureActionButtonTemplate with useOnKeyDown = false) across the Upgrade Toast card: Right-clicking anywhere on the Toast or Left-clicking [R] Equip executes /equipslot <slotID> item:<itemID> natively for single-slots (Neck, Head, Chest, etc.) and exact (bag, slot) cursor placement for multi-slots (Rings 11/12, Weapons 16/17), without combat taint.
  - Added asynchronous equipment verification (ScheduleEquipVerification): Toasts are only marked dismissed and closed **after** WoW confirms the item is actually equipped (IsToastItemEquipped), never prematurely on the click frame.
- **Instant Auto-Dismiss on Manual Equip & ItemGUID Tracking (UpgradeToast.lua)**:
  - Tracks persistent ItemGUID (C_Item.GetItemGUID / C_Container.GetContainerItemInfo) alongside GetInventoryItemID across PLAYER_EQUIPMENT_CHANGED, EQUIPMENT_SWAP_FINISHED, UNIT_INVENTORY_CHANGED, and BAG_UPDATE_DELAYED. Immune to WoW 12.1 hyperlink mutations (creator GUIDs) and duplicate ring/weapon itemIDs.
  - Added equippedSnapshot / recentlyUnequipped swap-back guard so previously worn items moving into bags never trigger false upgrade toasts, and auto-dismisses ghost toasts if an item is sold, banked, or destroyed.
  - /gsi toast (/gsi testtoast) now automatically displays any real upgrade currently in the player's bags before falling back to the Thunderfury demo.
# GearSetImprover Forever v1.3.7

### Single-Slot Empty Slot Equip Fix & Auto-Dismiss on Manual Equip (`UpgradeToast.lua`, `UI_Tab_BiB.lua`)
- **Fixed Equip Failure into Empty Single-Slots (e.g. First Neck / Quest Reward)**:
  - In WoW Forever (`16001`), calling `PickupContainerItem(bag, slot)` + `EquipCursorItem(targetSlotID)` into an **empty** equipment slot (such as the Neck slot when equipping *Angelaufenes Medaillon* for the first time) leaves the item still reported on `GetCursorInfo()` during the same synchronous frame tick (`cItemID == idNum`). Previously, the synchronous check saw `cItemID == idNum` and called `ClearCursor()`, which immediately cancelled the equip action and put the item back into the bag!
  - Single-slots (Neck, Head, Shoulder, Chest, Back, Wrist, Hands, Waist, Legs, Feet, Ranged) now use `UseContainerItem` / `EquipItemByName` first (when no vendor/bank window is open), and `EquipCursorItem` cursor-cleanup no longer calls `ClearCursor()` synchronously when `cItemID == idNum`.
- **Auto-Dismiss Toast When Item Is Equipped Manually (`UpgradeToast.lua`)**:
  - Added `IsToastItemEquipped`, `GSI_UpgradeToast:CheckIfCurrentEquipped()`, and event listeners for `PLAYER_EQUIPMENT_CHANGED` and `UNIT_INVENTORY_CHANGED` (plus bag update checks). Whenever the player manually equips the displayed (or queued) upgrade item from their bags, the Upgrade Toast immediately marks the item as handled and dismisses itself automatically.

# GearSetImprover Forever v1.3.6

### Upgrade Toast Right-Click Equip & BoE Fix (`UpgradeToast.lua`, `UI_Tab_BiB.lua`, `GearSetImprover.lua`)
- **Fixed `EQUIP_BIND` Event Registration Crash in `UI_Tab_BiB.lua`**:
  - Wrapped `EQUIP_BIND_CONFIRM`, `AUTOEQUIP_BIND_CONFIRM`, `EQUIP_BIND`, and `AUTOEQUIP_BIND` registrations in `pcall`. Previously, registering `"EQUIP_BIND"` without `pcall` threw a fatal Lua error on WoW Forever (`Attempt to register unknown event "EQUIP_BIND"`), aborting `UI_Tab_BiB.lua` before `gsi_equipListener` and `GSI_UI:EquipUpgradeItem` could load.
- **Fixed Premature Cursor Cancellation on Right-Click Equip (`UpgradeToast.lua` & `UI_Tab_BiB.lua`)**:
  - When equipping Bind-on-Equip (BoE) or standard items via `PickupBagItem` + `EquipCursorItem(targetSlotID)`, `ConfirmPendingBind(targetSlotID)` now runs **before** any cursor cleanup. Previously, `PickupBagItem(bag, slot)` and `ClearCursor()` ran before `EquipPendingItem(targetSlotID)`, which immediately placed the BoE item back into the bag and cancelled the pending equip while still dismissing and blacklisting the toast!
  - Added `GetCursorInfo()` verification so that if the new item is still on the cursor after `EquipCursorItem`, it cleanly falls back to `UseContainerItem` / `EquipItemByName` for single-slots instead of falsely reporting `equipped = true`.
- **Keycap Badge & Frame Strata Improvements (`UpgradeToast.lua`)**:
  - Right-clicking anywhere on the Toast—including over the `[L] Dismiss` keycap badge—now triggers `EquipPendingItem()`. Clicking `[R] Equip` works with both Left-Click and Right-Click.
  - Elevated `GSI_UpgradeToastFrame` to `FULLSCREEN_DIALOG` strata (`FrameLevel 150`, `SetToplevel(true)`) so custom UI unitframes/actionbars never intercept clicks.
  - Added visual confirmation and sound feedback when right-clicking the `/gsi testtoast` demo notification.
  - Reset stale `toastDismissedItems` entries from v1.3.4/v1.3.5 once (`toastDismissedResetV136`) so previously affected items can trigger toasts again.

# GearSetImprover Forever v1.3.5 (Launch Candidate Audit 1.60.1.70707)

### Vollständiges Theorycrafting-Audit für WoW Forever Release (Launch 4. November 2026)
- **Erforscht & modelliert mit Gemini 4 Argon über die lokale Headless-Bridge**:
  - Alle 9 Klassen, 28 Spezialisierungen und 3 dedizierten Tank-Threat-Profile (31 Profile insgesamt) wurden mathematisch auf den finalen Client-Patchstand 1.60.1.70707 geprüft und nachjustiert.
- **Kritische Klassen- & Mechanik-Korrekturen**:
  - **Jäger (Überleben - Dual-Wield Melee)**: Profil `j_ger_ueberleben` von fehlerhafter Ranged-Klassifizierung auf reinen Dual-Wield Melee-Spek umgestellt (`WEAPON_DPS_MH: 8.50`, `WEAPON_DPS_OH: 4.20`, `AVOID_RED: 12.90`, gelber Hit-Cap 9 %, DW-White-Cap 27 %). Mongoose Bite via Expose Prey, Raptor Strike, Strider Kick und AP-skalierende Fallen voll abgebildet.
  - **Schamane (Verstärker - 2H Melee Bereinigung)**: Profil `schamane_verstaerker` bereinigt: In WoW Forever existiert kein Dual-Wield für Schamanen; `WEAPON_DPS_OH` auf 0.00 gesetzt, `WEAPON_DPS_MH` auf 11.40 erhöht. Intelligenz via Mental Dexterity (Int zu AP) und Mental Quickness (Int zu SP) auf 0.87 EP aufgewertet; Zaubermacht (0.42 EP) via Maelstrom Weapon Sofortzauber-Weaving integriert.
  - **Hexenmeister (Gebrechen - DoT-Crits & Pandemic)**: In WoW Forever können periodische Zauber und Drains kritisch treffen. Mit dem Talent Pandemic skaliert kritischer Schadensbonus massiv; Zauberkrit von 9.80 auf **12.15 EP** korrigiert.
  - **Paladin (Schutz - Shieldsworn & Righteous Fury)**: Integration des 31P Capstones *Shieldsworn* (Holy Strike 6s CD löst gratis Holy Shield & Shield Spec aus mit 6s Zauberblock-Uptime). `BLOCK_CHANCE` auf 9.50 EP und `BLOCK_VALUE` auf 1.20 EP (Survival) bzw. 0.95 EP (Threat) erhöht. Righteous Fury (+90 % Heilig-Bedrohung) hebt `HOLY` auf 1.35 EP und `SPELL_DMG` auf 1.25 EP in Threat-Mode.
  - **Druide (Bär - Lacerate Bleeds & Berserk Baseline)**: Lacerate (Aufschlitzen) als stapelbarer Blutungseffekt löst Single-Target TPS-Probleme; `WEAPON_DPS_MH: 7.25` und AP im Threat-Profil optimiert. Rudelführer gewährt universell +3 % Crit auf alle Angriffe und Zauber.
  - **Magier (Feuer & Arkan)**: Feuer profitiert von *Heating Up* (Crit = 14.50 EP); Arkan skaliert massiv mit Manapool und Tempo durch *Arcane Blast* und *Missile Barrage* (`INT: 0.52`, `HASTE: 13.60`).
  - **Priester & Heiler**: Sühne (Penance) für Disziplin, Gebet der Besserung (Prayer of Mending) für Heilig, Wasserschild & Springflut (Riptide) für Wiederherstellungs-Schamane sowie Bloom & Wildwuchs für Druiden voll mathematisch harmonisiert.

# GearSetImprover Forever v1.3.4

### Dual-Ring Pair Optimization & Explicit Slot Equip Fix (OptimizationEngine.lua, UI_Tab_BiB.lua, UpgradeToast.lua, CompareEngine.lua)
- **Fix Dual Ring Equip & Loop Elimination**:
  - **Replaced EquipItemByName with Deterministic Slot Cursor Swap**: In the WoW client, EquipItemByName ignores the second parameter (slotID) and defaults rings unconditionally to Slot 12. Because previous logic executed EquipItemByName first, equipping a ring targeted for Slot 11 was silently forced into Slot 12, swapping back and forth indefinitely.
  - **Cursor Swap Primary Order**: For all multi-slots (Finger 11/12, Trinket 13/14, Weapon 16/17), the addon now strictly uses PickupContainerItem(bag, slot) + EquipCursorItem(targetSlotID), safely placing the displaced item back into the vacated bag slot. EquipItemByName and UseContainerItem are disabled for multi-slots.
  - **Joint Ring Pair Optimization (OptimizeRingPair)**: Both ring slots are solved jointly. The weaker ring slot is replaced first with the best bag candidate, and if a second bag candidate beats the stronger ring, it is assigned to the other slot. This allows equipping both superior rings simultaneously in one step via 'Equip All' or sequentially.
  - **HUD Upgrade Toast Right-Click Fix**: Fixed unclickable 0-width keycap container and removed blocking level restriction so that right-clicking the upgrade notification reliably equips the upgrade into the weaker slot.

# GearSetImprover Forever v1.3.3

### Weaker Ring Prioritization & BoE Equip Robustness (`CompareEngine.lua`, `TooltipHook.lua`, `OptimizationEngine.lua`, `UI_Tab_BiB.lua`, `UpgradeToast.lua`)
- **Always Compare & Replace the Weaker Ring ("Ringe immer gegen den schlechteren Ring vergleichen")**:
  - **Prioritized Slot Comparison in `CompareEngine.lua`**: In `INVTYPE_FINGER`, the engine now measures both equipped ring scores (`INVSLOT_FINGER1` vs `INVSLOT_FINGER2`) and evaluates the weaker ring first. Upgrades and downgrades strictly prioritize displacing the lower-scored ring, so you never accidentally replace your best ring when obtaining an intermediate upgrade.
  - **Explicit Tooltip Slot Delta Badges (`TooltipHook.lua`)**: Ring tooltips now explicitly display which finger is being compared (`+11.8 vs Finger 1` or `+11.8 vs Finger 2`), making comparison context completely clear alongside the Blizzard comparison shopping tooltips.
  - **Robust BoE Item Binding (`EQUIP_BIND`)**:
    - Eliminated premature cursor cancellation: When equipping Bind-on-Equip rings (e.g. `Ring der Zaubermacht`, `Ring des rasanten Schlags`), the engine no longer attempts a synchronous bag pickup or cursor clear before the bind dialog is accepted.
    - Added `gsi_equipListener` to seamlessly handle `EQUIP_BIND` and safely deposit the replaced item into the vacating bag slot upon `UNIT_INVENTORY_CHANGED`.
  - **Safe Sequential Multi-Ring Equipping in "Equip All"**:
    - `StepEquip` now verifies `IsBagSlotLocked` and `IsInventoryItemLocked` before attempting the next item swap, preventing server packet collisions and item lock rejections when equipping two rings in the same batch.
    - Increased delay between consecutive swaps to 0.30s, allowing the WoW server to confirm each slot before starting the next.
  - **Asynchronous Optimization Refresh on Equip**: Single-item `Equip` button now waits for server-confirmed `UNIT_INVENTORY_CHANGED` before refreshing the BiB list and saving the equipment set, preventing premature re-scans while items are still binding.

# GearSetImprover Forever v1.3.2

### Multi-Slot Equipment Architecture & Ring Pair Optimization (`OptimizationEngine.lua`, `UI_Tab_BiB.lua`, `UpgradeToast.lua`)
- **Resolved Ring Replacement Ping-Pong Loop ("Es wechselt immer nur den einen Ring")**:
  - **Explicit Multi-Slot Targeting (Slots 11, 12, 13, 14, 16, 17)**: Re-architected item equipping so that all multi-slots use dedicated `PickupContainerItem` + `EquipCursorItem(targetSlotID)` instead of relying on `UseContainerItem`. `UseContainerItem` in WoW Classic unconditionally forces rings into Finger 1 (Slot 11) whenever both rings are occupied, making it impossible to equip into Finger 2 and causing two good rings to endlessly overwrite Finger 1.
  - **Preserved `slotID` across Engine & UI**: Added explicit `slotID = slotID` persistence to all upgrade candidate objects in `OptimizationEngine.lua`. Previously, `up.slotID` was undefined, causing the UI to lose target slot context and fall back to `UseContainerItem`.
  - **BoE Confirmation Dialogue Protection (`EQUIP_BIND`)**: Prevented `ClearCursor()` from running immediately after `EquipCursorItem` when a Bind-on-Equip dialog is open. `ClearCursor()` was previously cancelling the pending BoE state, preventing BoE rings (like `Ring des rasanten Schlags`) from being equipped.
  - **Clean Inventory Swapping**: When swapping items via cursor without a BoE prompt, the previous ring from Slot 11/12 is now cleanly placed back into the source bag slot (`PickupContainerItem(bag, slot)`) instead of being reverted by `ClearCursor()`.
  - **Independent Pair Evaluation**: Added `EnsureLowerScoreSlotFirst` for both Rings (`INVSLOT_FINGER1`, `INVSLOT_FINGER2`) and Trinkets (`INVSLOT_TRINKET1`, `INVSLOT_TRINKET2`), ensuring upgrades consistently replace the weaker item first.
  - **Dynamic Bag Slot Resolution (`ResolveUpgradeBagSlot`)**: Dynamically re-verifies bag coordinates before equipping, allowing multiple rings to be equipped in sequence without stale slot coordinates.

# GearSetImprover Forever v1.3.1

### Upgrade Toast Notification & Interaction Fixes (`modules/UpgradeToast.lua`)
- **Resolved Right-Click Failures on HUD Upgrade Toast**:
  - **Multi-Slot Item Targeting**: `targetSlotID` / `bestSlotID` is now explicitly passed from `EvaluateNewItem` to the toast. Secondary equipment slots (Finger 2 / Slot 12, Trinket 2 / Slot 14, Off-Hand / Slot 17) now use `PickupContainerItem` + `EquipCursorItem(targetSlotID)` instead of `UseContainerItem` (which always defaulted to Main Hand and Finger 1, causing unique-equipped conflicts or replacing the wrong item).
  - **Interaction Protection**: When speaking with vendors, bank, mail, trade, or auction NPCs, items are safely equipped via cursor without risking accidental item sale through `UseContainerItem`.
  - **InCombatLockdown Deferral**: Swapping armor in combat is blocked by the WoW engine. Right-clicking a toast while in combat now queues the item (`pendingCombatToast`) and automatically equips it upon leaving combat (`PLAYER_REGEN_ENABLED`) instead of failing silently.
  - **Level Requirement Guard**: Preview upgrades up to 3 levels above character level no longer trigger a failed equip, instant dismissal, and permanent blacklisting. Clicking now clearly warns the player with required level while keeping the item available for future level-ups.
  - **Bag Slot Lock Handling**: Detects transient `isLocked` bag state immediately after looting and automatically retries after 0.25s.
  - **Mouse Propagation & Keycap Wiring**: Mouse clicks and hovers on the item icon and `[R] Equip` / `[L] Dismiss` keycap badges are fully forwarded and interactive, ensuring clicks anywhere on the badge or card reliably trigger the intended action.
  - **Safe Dismissal Timing**: Items are only marked dismissed (`MarkItemDismissed`) on manual left-click dismissal or after successfully initiating the equipment command, never prematurely before validation.

# GearSetImprover Forever v1.3.0

### Theorycrafting Recalibration & Argon 4 Synchronization
- **Complete 28-Spec Mathematical Recalibration (`modules/Profiles_v2_2.lua`, `Config.lua`, `StatWeights.lua`)**:
  - Validated and synchronized exact stat weights across all 9 classes and 28 specs based on Gemini 4 Argon theorycrafting research for WoW Forever (Client 1.60.1).
  - **Feral Druid Weapon Damage Scaling**:
    - Feral auto-attack DPS equals weapon DPS (normalized to 1.0s Cat, 2.5s Bear).
    - Feral Cat WeaponDamage recalibrated to **8.30 EP** (scaling auto-attacks, 225% Shred, and Primal Bite).
    - Feral Bear WeaponDamage set to **1.80 EP** in Survival mode and **7.25 EP** in Threat/DMG mode.
  - **Protection Paladin Spell Power Threat**:
    - Righteous Fury (+60%–90% Holy threat multiplier), Consecration (33% SP), Holy Shield (20% SP/block), Judgement, and Holy Strike.
    - Prot Paladin Threat weights configured to **0.85 EP** SpellPower and **0.95 EP** HolySpellPower.
    - Prot Paladin Survival weights configured to **0.25 EP** SpellPower and **0.30 EP** HolySpellPower.
  - **Spell Piercing (Zauberdurchdringung) for Offensive Casters**:
    - In WoW Forever 1.60.1, Spell Piercing reduces resistances below 0 to generate bonus **Spell Vulnerability** damage.
    - Integrated specific SpellPenetration weights for all offensive casters: Elemental Shaman (**1.65 EP**), Balance Druid (**1.55 EP**), Shadow Priest (**1.50 EP**), Affliction Warlock (**1.45 EP**), Frost Mage (**1.40 EP**), Destruction Warlock (**1.35 EP**), Fire Mage (**1.30 EP**), Demonology Warlock (**1.25 EP**), Arcane Mage (**1.25 EP**).
  - **Dedicated Tank Threat Profiles**:
    - Created distinct Threat/DMG profiles for all tanks: `krieger_schutz_threat`, `paladin_schutz_threat`, and `druide_baer_threat`.
    - Wired `SpecModeToProfileID_v2_2` to dynamically load Threat profiles when Threat/DMG mode is selected.
  - **Full Engine Wiring (`modules/StatWeights.lua`)**:
    - Wired `GSI_StatWeights:GetWeights()` to prioritize `Profiles_v2_2.lua` (`GSI_Config:GetProfileWeights`) with seamless fallback to `Config.lua`.
- **UI Dropdown & Window Architecture Fix (`modules/UI.lua`, `ClassicData.lua`, `StatWeights.lua`)**:
  - Re-architected frame stratas and parenting: Main window set to `HIGH` strata (level 100), header buttons (`specBtn`, `modeBtn`, `settingsBtn`, `close`) set to `HIGH` (level 120), and dropdown menus (`GSI_SpecDropdownMenu`, `GSI_ModeDropdownMenu`) set to `FULLSCREEN_DIALOG` (level 500) over `UIParent`.
  - Fixed issue where the main window canvas captured all mouse clicks and prevented Specialization and Mode dropdown menus from opening.
  - Window dragging is now cleanly anchored to the header bar, avoiding accidental drag triggers when clicking buttons.
  - Added robust multilingual class resolution (`GSI_ClassicData:GetPlayerClass()` and `GetPlayerClassKey()`) so German clients ("Druidin", "Krieger", etc.) cleanly map to the 4 Druid specs and Tank/DPS modes without falling back to default Warrior.

# GearSetImprover Forever v1.2.9

### Features & QoL
- **Attached Merchant Clean-up Panel & "Sell All" (`modules/MerchantOverlay.lua`, `JunkTab.lua`)**:
  - Automatically docks a compact Clean-up Panel directly to the side of the default `MerchantFrame` whenever speaking to any vendor.
  - Displays a clear safety notice: *"Bedenkenlos verkaufbar: Diese Items sind nach deinen aktuellen GSI-Einstellungen schwächer als angelegtes Gear."* (Safe to sell based on your configured GSI thresholds and character gear).
  - Lists all obsolete gear in bags with item icons, quality borders, full tooltips on hover, and individual Sell buttons.
  - Shows total accumulated vendor value across all junk gear and features a prominent **"Sell All"** button protected with a confirmation dialog.
  - Dynamically updates as bags change (`BAG_UPDATE_DELAYED`) or items are sold, and safely hides upon closing the vendor window or pressing the panel's close button.
  - Can be enabled or disabled via Settings / Blizzard Interface Options (`merchantOverlayEnabled`).
- **Disenchant Spam Macro (`DE Macro`)**:
  - Dynamically offered in Clean-up tab and Merchant panel exclusively when the player has learned Enchanting (`HasDisenchantSpell`).
  - Creates and attaches a sequential spam macro to cursor (`GSI: DE Clean`) that casts `/cast Disenchant` and loops through all obsolete green/blue/epic items in bags upon repeated key presses.

# GearSetImprover Forever v1.2.8

### Features & WoW Forever Mechanics
- **Spell Piercing Stat Integration (`modules/ItemScore.lua`, `Config.lua`, `UI_Tab_Weights.lua`)**:
  - Implemented comprehensive detection and scoring for WoW Forever's **Spell Piercing** stat (formerly Spell Penetration).
  - In WoW Forever (Client 1.60.1), Spell Piercing can reduce target resistances below 0 into negative territory, granting bonus **Spell Vulnerability** damage in both PvE and PvP.
  - Added full bilingual pattern parsing for gear and enchants (`Increases spell piercing by X`, `Your spells pierce X Magical Resistance`, `+X Spell Piercing`, `Erhöht die Zauberdurchdringung um X`, `Zauber durchdringen X Magiewiderstand`, etc.) plus classic fallbacks.
  - Configured baseline default weight of **0.85** for all offensive caster specializations (Mage, Warlock, Shadow Priest, Elemental Shaman, Balance Druid).
  - Added dedicated **"Spell Piercing"** stat slider in the Stat Weights configuration tab with full Pawn import/export alias support (`spellpiercing`, `spellpierce`, `spellpenetration`, `spellpen`).

# GearSetImprover Forever v1.2.7

### Bug Fixes & Polish
- **Frame Strata & Layer Elevation (`modules/UI.lua`, `UI_Modals.lua`, `JunkTab.lua`)**:
  - Elevated `GSI_MainFrame` frame strata to `FULLSCREEN_DIALOG` with `FrameLevel 200` and `SetToplevel(true)`.
  - Added dynamic `:Raise()` hook on show to prevent player and target unit frames (e.g. EllesmereUI, ElvUI, custom unitframes) from rendering on top of the GearSetImprover main window.
  - Aligned modal popups (`Credits`, `Tutorial`, `Changelog`, `Locked Items`, `Profile Import/Prompt`) to `FULLSCREEN_DIALOG` with frame levels 500-600.
  - Dropdown menus and menu backdrop elevated to `FULLSCREEN_DIALOG` (levels 450-510) for seamless layering.

# GearSetImprover Forever v1.2.6

### Features & Polish
- **Zero-Allocation LRU Tooltip-Cache (`modules/TooltipCache.lua`)**:
  - Implemented high-performance LRU cache (300-entry capacity) utilizing a doubly linked list with an O(1) hash map.
  - 100% Zero-Garbage-Collection design: pre-allocated node, container, and line pools recycle tables upon eviction or invalidation.
  - Caches formatted score strings and tooltip lines, dropping lookup latency to ~1.4µs per tooltip hover (over 10,000 hits tested).
  - Fast-exit empty container caching for non-equippable items (reagents, potions, quest items), completely eliminating repeated slot and item parsing during bag browsing.
  - Cache key prefixes (`N:` normal vs `S:` shopping) eliminate collisions during shift/alt item comparison.
  - Full automatic state-revision invalidation on equipment changes, talent resets, spec switching, level-ups, or stat weight recalibration.
- **Direct Settings Navigation & Header Button**:
  - **Header Cog Button**: Added a clean 26x26 settings button (`Interface\WorldMap\Gear_64`) to the main application header between the close button and the live score widget. Provides 1-click access to addon configuration.
  - **Sidebar Workspace Tab**: Added the `Settings` tab directly to the main sidebar navigation with icon and sub-title.
  - **Robust Settings Opener (`GSI_UI:OpenSettings`)**: Fully supports modern `Settings.OpenToCategory` as well as classic `InterfaceOptionsFrame_OpenToCategory` with Blizzard Classic category focus workaround.
  - Slash command `/gsi settings`, `/gsi options`, and `/gsi config` routed directly through `GSI_UI:OpenSettings()`.
- **Modern WoW Secret Number Taint Protection (`modules/ItemScore.lua`)**:
  - Fixed hard crash (`attempt to perform arithmetic on local 'currentHit' (a secret number value, while execution tainted by 'GearSetImprover')`) occurring in modern WoW clients (11.0+/12.0+ engine) during bag scans and tooltip comparisons.
  - Implemented safe arithmetic probing (`GetSafeNumber`) via `pcall` and `issecretvalue()` to detect and sanitize opaque `<secret number>` values returned by protected combat APIs (`GetHitModifier`, `GetSpellHitModifier`, `UnitDefense`).
  - Added deterministic fallback engine (`GSI_ItemScore:GetEquippedHit`) that calculates equipped Hit directly by summing parsed gear stats across inventory slots 1..18 when the Blizzard API returns a secret number or nil in tainted execution contexts.
  - Hardened Defense and Weapon Skill calculations against secret value returns.
- **ESC-Key Window Closing & LIFO Dialog Stacking (`modules/UI.lua`)**:
  - Integrated `GSI_EscProxy` with Blizzard's `UISpecialFrames` system, enabling instant, natural closing of the addon window upon pressing ESC.
  - Implemented intelligent LIFO (Last-In, First-Out) stack hierarchy: when drop-downs (Spec, Mode) or modal sub-dialogs (Tutorial, Changelog, Credits, Profile Export/Import) are open, the 1st ESC closes the active dialog/menu, while the 2nd ESC closes the main window.
  - 100% Taint-Free and combat-safe across all WoW versions (Classic, Forever, Retail) without hooking protected keyboard input handlers.
- **Silent Mode / Disable Chat Output (`disableChatOutput`)**:
  - Added "Disable Chat Output (Silent Mode)" checkbox in both the in-window Settings workspace and Blizzard Interface Options.
  - Completely suppresses all chat messages generated by the addon (login welcome message, auto-equip notifications, optimization results, equipment set save confirmations, and macro updates).
  - Explicit manual help requests (`/gsi help`) remain available.
- **WoW Forever CharacterFrame Side-Tab (`modules/SideTab.lua`)**:
  - Seamlessly integrates a native-styled vertical side tab (`CharacterFrameModeTabGSI`) into the character pane (`CharacterFrame.ModeTabs`), using WoW Forever's native `"LargeSideTabButtonTemplate"` (octagonal bronze frame, octagonal `Mask` with `SetFillToInterior(true, 50)`, `SelectedTexture`, and `HighlightTexture`).
  - **Automatic Addon Tab Chaining**: Dynamically detects and chains below third-party side-tabs such as `TalentsForeverBookCharacterTab` (from *TalentsForeverBook*) with native `-2px` spacing and `UpdateTabLayout` / `SetPoint` hooks so tabs never overlap.
  - **ChonkyCharacterSheet (CCS) Compatibility**: Automatically detects active CCS tab skinning (`skinchartabs`) and applies the CCS beveled frame (`charbuttons1.png`) and mask (`buttonmask1.blp`) when CCS is active.
  - Interactive tooltip with real-time gear score preview and one-click toggle for GearSetImprover (`SOUNDKIT.IG_CHARACTER_INFO_TAB`).
  - Bidirectional state synchronization: side-tab automatically reflects active checked state (`SelectedTexture`) when GearSetImprover is opened or closed via slash commands, minimap button, header buttons, or ESC.

# GearSetImprover Forever v1.2.5

### Features & Polish
- **Rebranding to "Best Available"**:
  - Renamed all UI tabs, headers, macros, and tooltips from "Best in Bag" to "Best Available".
- **Automatic Optimization on Open & Equip**:
  - Automatically executes a background gear optimization scan when opening the addon window.
  - Automatically invalidates caches and executes a debounced re-optimization whenever equipment changes (`PLAYER_EQUIPMENT_CHANGED`, `EQUIPMENT_SWAP_FINISHED`).
  - Active panels and KPI cards immediately refresh with real-time score updates and upgrade badges without requiring manual clicks.
- **UI Refinement & Cleaner Scores**:
  - Removed "EP" suffix from gear scores, upgrade pills, and KPI metrics.
  - Removed legacy "Classic", "Pro Engine", and "Phase-Optimized" labels.
  - Fixed Macro Manager button layout and margins to fit comfortably within the window.
- **WoW Forever Patch 1.60.1 Theorycrafting Updates**:
  - **Racial Reworks**: Integrated Tauren *Endurance* (+2% Crit damage/healing), Dwarf *Earth Fury* (+2% Crit damage/healing), Human *Ruthless* (+2% Crit), Orc *Savage* (+1% Crit), Skyborne *Wind Blessed* (+3% Haste), Troll *Regeneration* (+20% HP5).
  - **Class & Talent Updates**: Recalibrated Arcane Mage with *Arcane Blast* 15% Int scaling and Mana weight, Retribution Paladin *Champion of the Light* adjustment, and Priest *Mental Strength* tier scaling.

# GearSetImprover Forever v1.2.4

### Theorycrafting Fusion: Argon 4 All-Spec Research Integration
- **Complete 28-Spec Theorycrafting Synchronization (`Profiles_v2_2.lua`)**:
  - Integrated research from Gemini 4 Argon across all 28 specializations and 9 classes.
  - **Mathematical Normalization**: Fused raw rating outputs into canonical WoW Classic +1% stat budget equivalents (~10–15 EP per +1% Hit/Crit), preserving gear evaluation integrity.
  - **Weapon Damage & Scaling**: Injected precise weapon scaling (Arms Mortal Strike MH-DPS `13.2`, Retribution 2H-DPS `8.4`, Combat Rogue MH-DPS `15.2` and OH-DPS `8.2`, MM Hunter Ranged-DPS `7.0`, Survival Hunter Ranged-DPS `12.5`).
  - **Thresholds & Hard Caps**:
    - **Melee Yellow Hit-Cap**: Enforced 9.0% style cap with reduced white hit scaling up to dual-wield caps (24.6%–27.0%).
    - **Spell Hit-Caps**: Configured 16.0% raid boss caps with talent reduction tiers (Fire/Frost Mage 10%, Shadow Priest 6%, Affliction Warlock 6%, Balance Druid 12%).
    - **Weapon Skill & Avoidance**: Soft cap at 305/308 for glancing blow penalty reduction and 5.6% boss dodge cap (`AVOID_RED`).
    - **Tank Crit Immunity**: 440 Defense cap for level 63 raid bosses with diminished return brackets above 440.
  - **Spec Aliases & Compatibility**: Added backward-compatible aliases for all internal and research identifiers (`jaeger_*`, `schamane_verstaerkung`).

# GearSetImprover Forever v1.2.3

### Automated Optimization & Usability Fixes
- **Automated Re-Scan & Re-Optimization**:
  - Automatically triggers "Optimize Gear" immediately after clicking "Equip All" in the Best-in-Bag panel or when equipping any item manually (`PLAYER_EQUIPMENT_CHANGED`).
  - Implemented debounced execution to keep UI performance smooth and prevent combat lockouts.
- **Multi-Slot Automated Swapping**:
  - Enhanced sequential equipping for multi-slot equipment (Ring 2, Trinket 2, and Off-Hand/Shield) via cursor pickup and slot placement.
- **Shield Usability & Tank Scoring Fix**:
  - Resolved an issue where shields (such as *Soldier's Shield of the Falcon*, etc.) were prematurely rejected by armor subclass checks for Paladins, Warriors, and Shamans, resulting in a score of `0.00 (+0.0)`.
  - Shields now properly receive accurate GSI scores reflecting spec stat weights (Armor, Stamina, Block Chance, Spell Damage).
- **Unusable Item Tooltip Cleanup**:
  - Items that cannot be equipped by the player's class no longer display misleading `0.00 (+0.0)` delta scores on tooltips.

# GearSetImprover Forever v1.2.2

### EllesmereUI Visual Overhaul
- **Dark Obsidian Aesthetics**:
  - Full redesign inspired by **EllesmereUI (EUI)** featuring deep matte obsidian backgrounds (`#0b0b0e`), elevated card elements (`#14141a`), and crisp 1px borders (`#21212a`).
- **Dynamic Class-Color Accents**:
  - Top window frame accent line (2px strip) dynamically colored to the player's class (`RAID_CLASS_COLORS`).
  - Active navigation tab indicator (3px vertical accent bar on the active tab's left edge).
  - Primary action buttons ("Equip All", "Optimize Bags", "Save Weights", "Create All Macros") glow with class-color outlines and smooth hover states.
- **Modern Minimalist Scrollbars**:
  - Replaced bulky Blizzard Classic brass scrollbars across all 8 panels with sleek 6px dark tracks and flat thumbs with class-colored hover highlights.
- **Pixel-Perfect Item Quality Borders**:
  - Square-cropped icons with crisp 1px borders colored by item quality (Common gray `#333`, Uncommon green, Rare blue, Epic purple, Legendary orange).
- **Refined Typography & Micro-Interactions**:
  - Uppercase slate labels (`#808094`), emerald upgrade indicators (`#2ecc71`), and subtle row hover highlights across Gear, Best-in-Bag, Trinkets, Macros, and Clean-up lists.
- **Header & Visual Fixes**:
  - Resolved an issue where 8-character class hex strings resulted in color prefix spillover in the title header (`0aGearSetImprover`).
  - Replaced missing Unicode glyph `✕` with clean ASCII `X` on window close buttons to ensure compatibility across all game client fonts.

# GearSetImprover Forever v1.2.1

### Performance & Engine Refinements
- **Zero-Allocation Compare Engine (`CompareEngine.lua`)**:
  - Replaced repetitive `CopyTable` memory allocations on tooltip hover events with lightweight in-place slot mutations and instant rollback, dramatically reducing garbage collection spikes during rapid item inspection.
- **Cap Evaluation Accuracy for Equipped Items (`ItemScore.lua`)**:
  - Implemented `IsItemCurrentlyEquipped` logic in Hit and Defense marginal threshold calculations. When evaluating an already equipped item, its own stats are subtracted from the character sheet's total before computing tier brackets, preventing equipped gear from self-inflating into diminished return tiers.
- **Context-Aware Slot Scoring (`targetSlotID`)**:
  - One-Handed weapons (`INVTYPE_WEAPON`) evaluated in or tested against the Off-Hand slot (`INVSLOT_OFFHAND`) now correctly use `WeaponDamageOH` weights instead of Main-Hand values.
  - Off-Hand comparisons in tooltips now accurately display `(+X.X vs OH)` with slot-specific item scores.
- **Enchantment Weight Context (`EnchantBonus.lua`)**:
  - `GetEnchantScore` now accepts spec and mode overrides to query the exact active weight set.
  - Corrected Classic weapon Spirit enchant spell ID mapping (`[1896] = { Spirit = 9 }`).
- **Optimization & Clean-up Accuracy (`OptimizationEngine.lua`, `JunkTab.lua`)**:
  - `OptimizeBagGearAsync` now passes target slot context for every candidate item and computes accurate gain deltas reflecting set bonuses and caps.
  - `JunkTab` now calculates equipped scores with exact slot context, properly evaluating off-hand items.
- **TOC & Entry Point Cleanup (`GearSetImprover.toc`, `GearSetImprover.lua`)**:
  - Removed obsolete `Profiles_v2_1.lua` from TOC loading order.
  - Dynamically read addon version from TOC metadata with fallback.
  - Automatically invalidate item score cache on `PLAYER_EQUIPMENT_CHANGED`.

# GearSetImprover Forever v1.2.0

### Major Update: WoW Forever v2.2 Theorycrafting & Scaling Engine
- **Stat Profiles v2.2 (Stand: 13.10.2026 / Client Build 1.60.1.70338)**:
  - Fully upgraded all 28 spec stat weight profiles and scoring logic to WoW Forever v2.2 specification.
  - **Fury Warrior**: Off-hand weapon damage (`WEAPON_DPS_OH`) boosted to `5.5` (reflecting *Raging Blows* Whirlwind hitting with both weapons). Multi-tier Hit-Cap implemented (0–9% yellow cap `w=11`, 9–17% dual-wield white cap `w=5.5` with *Dual Wield Specialization*, 17–27% main-hand cap `w=2.8`).
  - **Assassination Rogue**: Off-hand weapon damage (`WEAPON_DPS_OH`) increased to `6.2` (*Mutilate* hits with both weapons and scales with talents). Multi-tier Hit-Cap implemented (0–9% `w=13`, 9–16% poison/spell cap `w=6.5` with *Toxin*, 16–27% dual-wield white cap `w=4.5`).
  - **Holy Paladin**: Fixed Spirit (`SPI`) calculation error from v2.1 to `0.60` based on *Reverence* (30% in-combat mana regeneration).
  - **Retribution Paladin**: Intellect (`INT`) increased to `0.39` reflecting *Champion of the Light* converting 60% Intellect to Spell Damage.
  - **Protection Paladin**: Spell Damage (`SPELL_DMG`) tuned to `0.38` (*Righteous Fury* threat tuning); 2-tier Hit-Cap implemented (0–9% melee cap `w=2.5`, 9–16% spell cap `w=1.2` for Consecration).
  - **Protection Warrior**: Shield Block Chance (`BLOCK_CHANCE`) tuned to `2.33` following Beta patch block value scaling.
  - **Enhancement Shaman**: Intellect (`INT`) upgraded to `0.81` (*Mental Dexterity* + *Mental Quickness*); Spell Damage (`SPELL_DMG`) increased to `0.45` (*Stormstrike* 8s cooldown & *Maelstrom Weapon* instant casts).
  - **Restoration Shaman**: Crit (`CRIT`) adjusted to `5.5` following Water Shield cooldown removal.
  - **Priest**: Discipline mana stats updated (+8% to INT `0.76`, MP5 `3.24`, SPI `0.97` following Penance scaling adjustment); Holy Spirit updated to `1.15`.
  - **Caster Crit Explosion**: Affliction Warlock Crit boosted to `10.5` (*Pandemic* +100% crit damage bonus on DoTs & channels); Arcane Mage Crit boosted to `8.5` (*Arcane Mind*); Frost Mage Crit boosted to `7.5` (*Fingers of Frost* + *Ice Lance* + *Ice Shards*).
  - **Feral Bear Druid**: Defense cap above 440 tuned to `0.9` (*Thick Hide* armor bonus preservation).
- **Multi-Tier Hit & Defense Cap Engine**:
  - Rebuilt marginal scoring loop to smoothly evaluate gear across arbitrary multiple threshold tiers (e.g., 0–9%, 9–17%, 17–27%) without discontinuities.
- **Racial Trait & Weapon Synergy Integration**:
  - **Tauren**: Automatic permanent -1% reduction on all required gear Hit caps (*Endurance* trait).
  - **Weapon Crit Racials**: Humans (+2% Crit with Swords), Orcs (+1% Crit with Axes), and Dwarves (+1% Crit with Maces) now receive their racial Crit bonus directly when evaluating matching weapons.
  - **Skyborne (Himmelsgeborene)**: Integrated passive +1% Haste (*Wind Blessed*).
- **Parser & Scoring Precision**:
  - Added support for `FlatWeaponDamage` (e.g. revised *Edgemaster's Handguards* with `+1 Weapon Damage`) dynamically weighted by weapon swing speed.
  - Weapon skill items (`WEAPON_SKILL`) now strictly require the player to wield the matching weapon type.
  - Enforced clean Spell Power separation: Healer profiles strictly evaluate Spell Power as Healing without double-counting.

# GearSetImprover Forever v1.1.7

### Bug Fixes
- **Shaman Weapon Comparison & Dual Wield Logic Fix:**
  - Resolved an issue where One-Handed weapons (`INVTYPE_WEAPON`, such as *Dolchzahns Dolchzahn*) were tested against the Off-Hand slot for Shamans in WoW Forever, resulting in misleading positive upgrade recommendations (`+105.2`).
  - Corrected `GSI_ClassicData:CanDualWield()` to strictly enforce WoW Forever / Classic class rules: Shamans cannot dual-wield weapons and can only equip Shields (`INVTYPE_SHIELD`) or Off-hand items (`INVTYPE_HOLDABLE`) in the secondary hand.
  - One-Handed weapons on Shamans and other non-dual-wielding classes (Paladin, Druid, Priest, Mage, Warlock) are now strictly compared against the Main Hand (`INVSLOT_MAINHAND`), properly displaying negative score deltas in red when the equipped main-hand weapon has a higher score.
  - Added `GSI_ClassicData:GetEquipSlots(equipLoc)` helper method to ensure slot lookups across all comparison and notification engines respect character dual-wield capabilities.

# GearSetImprover Forever v1.1.0

### New Features & Improvements
- **Multi-Orientation Tooltip Scoring (ST, AoE, Tank Survival & Threat)**:
  - Users can now select and display multiple orientations/specs simultaneously in item tooltips (e.g. Cat ST & AoE, Bear Survival & Threat, Fury ST & AoE).
  - Added granular checkboxes per orientation in both the in-addon **Settings** tab and Blizzard's **Interface Options**.
  - Dynamic AoE mode stat weight scaling: hit requirement scaling tuned for trash mobs (-45%), burst/cleave AP & SP scaling (+20%), and Crit (+15%).
  - Active specialization is marked with an asterisk `*` in the tooltip display line.

# GearSetImprover Forever v1.0.1

### Bug Fixes
- **Vanity & Off-Hand (Holdable) Item Scoring Fix**:
  - Excluded statless Off-Hand items (`INVTYPE_HOLDABLE`), vanity rewards (e.g. *Bouquet of Scarlet Begonias*), and items lacking Armor from the white/grey item-level fallback score.
  - Cosmetic or decorative off-hands with zero combat stats now consistently evaluate to `0 Score` and will not trigger false upgrade recommendations.

# GearSetImprover Forever v1.0.0 (Official Release)

### Major Highlights & Official Release
- **Official 1.0.0 Release**: Transitioned out of Beta into official full release with finalized stat weights, complete Classic Forever item databases, and rock-solid HUD integration.
- **Two-Handed vs One-Hand + Off-Hand Tooltip Comparison Fix**:
  - Fixed an issue where comparing a 2H weapon only evaluated the difference against the Main-Hand slot instead of taking the replacement of the equipped Off-Hand item into account.
  - Tooltips and upgrade calculations now accurately use the simulated setup delta (`bestDelta`), correctly accounting for both hands when swapping between 2H and MH + OH setups.
- **HUD Upgrade Toast Notification Bugfix**:
  - Resolved root cause where non-existent table references (`EQUIP_LOC_TO_SLOTS` and `SLOT_NAMES`) aborted toast alert evaluations on 100% of looted items.
  - Fully wired `EvaluateNewItem` into `GSI_CompareEngine:Compare` and `GSI_ClassicData.EquipLocToSlots`.
  - Rebuilt bag snapshot tracking (`TakeBagSnapshot`) with `itemCounts` to accurately detect newly looted gear across all bags without false triggers when sorting inventory.
  - Implemented asynchronous cache queue (`pendingCacheQueue`) hooked into `GET_ITEM_INFO_RECEIVED` to seamlessly evaluate newly dropped items that were not yet cached by the game client.
  - Added `BAG_UPDATE_DELAYED` event processing for batched loot updates.
  - Added level requirement awareness: If an item requires 1–3 levels above player level, it displays `"UPGRADE (REQ LVL X)"` and hides the `[R] Equip` button.
- **Unusable Gear Support in Clean-up / Junk Tab (Guns, Unwearable Weapons & Armor)**:
  - Added full support for items that the player's class can never equip (e.g. Guns, Bows, Crossbows, Wands, Swords, Axes, Shields, or Plate/Mail on a Druid):
    - Automatically identifies unwearable weapon classes, armor types exceeding the character's maximum armor tier, shields, and class-restricted gear.
    - Added dedicated toggle checkbox: **"Include unusable gear"** (`junkIncludeUnusableGear`, enabled by default) in both the Junk tab and Blizzard Settings panel.
    - Unusable gear is highlighted with distinct category tags (`[Weapon]`, `[Armor]`, `[Shield]`, `[Relic]`, `[Class]`) in the list.
    - All unusable items are fully available to **Sell** (when visiting a vendor) or **Disenchant** (for uncommon/rare/epic items if an enchanter).
  - Maintained all existing safety protections: locked items, equipment sets, and tier sets remain fully protected.

# GearSetImprover Forever v0.9.15-beta

### Improvements & Fixes
- **Expanded Stat Weights Slider Range (0 to 50)**:
  - Extended all Stat Weights sliders (Standard Stats, Magic Schools, and Resistances) from 0–10 to **0–50** (with Weapon Speed ranging from -50 to +50).
  - Cleanly supports imported Pawn strings with higher stat multipliers (e.g. Weapon Damage, Crit, Hit, Attack Power) without clamping the slider handle to 10.
  - Enhanced numeric precision: `FormatWeight` now preserves up to 3 decimal places without rounding off Pawn fractions (e.g., `Agility=0.663` remains exact).
- **Localization Polish**:
  - Removed remaining German parenthetical terms in `STAT_DISPLAY_NAMES` for pure English interface consistency.

# GearSetImprover Forever v0.9.13-beta

### Improvements & Fixes
- **100% English Localization Enforcement**:
  - Replaced all remaining German user-facing strings, prompts, dialogs, button labels, placeholders, and error messages in the Import/Export modal with professional English text.
  - Enforced strict addon rule: All in-game UI components and notifications must always be in English.

# GearSetImprover Forever v0.9.12-beta

### Improvements & Fixes
- **Stat Weights Import: Profile Target Dialog (Overwrite vs. New Profile)**:
  - Added interactive profile choice dialog (`GSI_ImportProfileChoiceDialog`) when clicking **Import**:
    - **Overwrite Active Profile**: Overwrites the currently selected profile (or saves as custom profile if baseline).
    - **Create as New Profile**: Allows entering a new profile name, saves it, and adds it to the Profile dropdown.
  - **Automatic Pawn/GSI Profile Name Detection**: Parses the profile name directly from Pawn strings (e.g. `( Pawn: v1: "Feral Tank": ... )`) or GSI strings and automatically preselects "Create as New Profile" with the extracted name prefilled.
  - Interactive radio buttons with linked editbox focus, enter-to-confirm, and escape-to-cancel shortcuts.

# GearSetImprover Forever v0.9.11-beta

### Improvements & Fixes
- **Stat Weights Import/Export Modal Redesign & Usability**:
  - **Visible Input Inset Box**: Added a distinct dark inset container frame (`GSI_WeightsIOInputBg`) with a crisp border and glowing gold active-focus state so the text input field is immediately recognizable.
  - **Click-to-Focus Anywhere**: Clicking anywhere inside the inset box or scroll area now immediately focuses the text field with an active blinking cursor.
  - **Placeholder Prompt**: Added informative placeholder text explaining accepted string formats (GSI and Pawn strings) that automatically hides when text is typed or pasted.
  - **Auto-Focus on Import**: Opening the Import modal now automatically focuses the text area and sets the cursor so pressing `Ctrl+V` pastes the string immediately without hunting for a click target.
  - **Dynamic Height**: Auto-expands the EditBox scroll area smoothly based on content lines.

# GearSetImprover Forever v0.9.10-beta

### Improvements & Fixes
- **Clean-up (Aussortierer) Common (White) Gear Support**:
  - Added full support for including obsolete Common (White, Quality 1) equippable gear in the Clean-up scanner (such as leveling boots, chests, weapons outgrown by green items).
  - Built-in safety rules:
    - Only white items with a vendor sell price (`sellPrice > 0`) are scanned; 0-value items like shirts and starter clothes are protected.
    - Shirts (`INVTYPE_BODY`), Tabards (`INVTYPE_TABARD`), and Bags are explicitly excluded.
    - White items never show the Disenchant button (since WoW only permits disenchanting green+ items) and are sold directly when a merchant is open.
  - Added `Include Common (White) gear` toggle checkbox in both the Clean-up tab and the Interface Options panel (enabled by default).

# GearSetImprover Forever v0.9.9-beta

### Improvements & Fixes
- **Stat Weights Export Modal Fix**:
  - Resolved `bad argument #2 to 'insert' (number expected, got string)` in `GetWeightsExportString` (`UI.lua:2213`).
  - Fixed multi-return values from `string.gsub` being passed directly to `table.insert(formatted, ...)`, which caused `table.insert` to interpret the string as a numeric position argument.
  - Exporting stat weights via `GSI_WeightsIOFrame` now functions smoothly without Lua errors.

# GearSetImprover Forever v0.9.8-beta

### Improvements & Fixes
- **Bag Scan & Upgrade Toast Nil Fix**:
  - Resolved `attempt to call a nil value` in `EvaluateNewItem` when evaluating newly looted items (e.g. Hearthstone or items with non-standard equip locations) by correctly calling `GSI_ItemScore:Calculate(...)`.
  - Added backward-compatible alias `GSI_ItemScore.CalculateItemScore = GSI_ItemScore.Calculate`.

# GearSetImprover Forever v0.9.7-beta

### Improvements & Fixes
- **Multi-Toast Lifecycle & Re-Trigger Fixes**:
  - **Fixed Frozen Toast Bug**: Resolved a critical timer issue where the 60-second countdown continuously triggered `Dismiss()` every frame after expiry, keeping `toastFrame:IsShown()` true at alpha 0 and preventing any subsequent toasts from ever displaying.
  - **Isolated Animation Frame**: Moved fade-out logic to an independent `fadeHelper` frame, preventing the card's native breathing pulse `OnUpdate` script from being wiped out.
  - **Re-entrant Dismiss Guard**: Added `isDismissing` state flag to prevent overlapping dismiss requests or race conditions when clicking or timing out.
  - **Instant Reset on TestToast**: `/gsi testtoast` now instantly resets any active or queued toast so the demo alert can be tested repeatedly without delay.
  - **Non-Permanent Bag Loot Notification**: Replaced permanent session item lockouts with an 8-second re-scan throttle (`recentNotified`), allowing repeatedly looted items or bag rearrangements to trigger alerts normally.

# GearSetImprover Forever v0.9.6-beta

### Improvements & Fixes
- **Keycap Layout & Ergonomics Refinement**:
  - **Zero Overlap**: Solved font string bounding measurement timing by directly anchoring the separator dot (`·`) and `[R] Equip` badge to the actual rendered right edge of `[L] Dismiss` (`keyDismiss.lbl`), with fallback string length measurement.
  - **Intuitive Left-to-Right Ordering**:
    - `[L] Dismiss` is now positioned on the **Left** (matching mouse Left-Click).
    - `[R] Equip` is now positioned on the **Right** (matching mouse Right-Click).

# GearSetImprover Forever v0.9.5-beta

### Improvements & Fixes
- **Authentic Plumber HUD Architecture**:
  - Re-engineered the Upgrade Toast alert using Plumber's actual LootUI assets, textures, and typography:
    - Slate textured card background directly using `Textures/LootUI.png`.
    - Plumber's authentic 6px quality accent lines with tapered right and bottom ends (`TopLineEnd`, `LeftLineEnd`) tinted dynamically to the item's quality.
    - Embedded `Fonts/Lato-Bold.ttf` for modern, crisp sans-serif typography across all toast titles, badges, and subtitles.
    - Authentic Plumber keycap action badges (`[R] Equip` in vibrant green, `[L] Dismiss` in soft silver).
    - Authentic Plumber square close button widget with hover states.
    - Ambient radial glow (`IconOverlay.png`) and razor-sharp square icon border (`IconBorder-Square.png`).
    - Smooth card hover highlight slice and breathing quality pulse.
  - Synchronized the on-screen Anchor frame (`/gsi anchor`) with the exact same Plumber slate HUD card design (390×86px).

# GearSetImprover Forever v0.9.3-beta

### Improvements & Fixes
- **Scrollable Interface Options**:
  - Embedded a full `UIPanelScrollFrameTemplate` with smooth mouse wheel scrolling in the Blizzard Options panel (`/gsi config` or Game Menu -> Interface -> AddOns -> GearSetImprover).
  - All controls, sliders, and anchor settings now cleanly stay bounded inside the window without overflowing or spilling over action bars.
  - Dynamically displays the current TOC version in the panel header.
- **Modern Borderless Upgrade Toast**:
  - Completely removed the bulky tooltip border (`UI-Tooltip-Border`) in favor of a sleek, borderless dark obsidian glass HUD design (`BACKDROP_BORDERLESS`).
  - Added 2.5px quality-colored top accent line and 3px left glow strip (vibrant purple for Epic, blue for Rare, green for Uncommon, gold for Legendary).
  - Cleaned up icon styling with 1px quality outline and dropped the old chunky quickslot frame.
  - Smooth breathing pulse effect on the accent lines and score badge instead of flashing borders.
  - Streamlined minimalist close button (`×`).
  - Modernized the on-screen Anchor frame to match the borderless aesthetic.

# GearSetImprover Forever v0.9.2-beta

### Improvements & Fixes
- **Dedicated Anchor Mode in Interface Options**:
  - Added a dedicated "Toast Notification Position & Anchor" section in the official WoW Interface Options panel (`/gsi config` or Game Menu -> Interface -> AddOns -> GearSetImprover).
  - Includes a direct mode checkbox `Show movable Anchor on screen (Unlock to reposition)` and an interactive toggle button `[Unlock Anchor]` / `[Lock Anchor]`.
  - Live two-way synchronization: Locking the anchor from the floating on-screen box (`Lock & Save` button) or via `/gsi anchor` instantly updates the options panel button, checkbox, and status text (`Status: Locked in place`).
  - Added dedicated `[Reset Position]` button to quickly return to the default screen position.

# GearSetImprover Forever v0.9.1-beta

### Improvements & Fixes
- **Refined Upgrade Toast Layout**: Re-engineered on-screen upgrade alert layout with fixed coordinate baselines. Prevents text overlap between Score Gain badges and click instructions.
- **Enhanced Item Previews**: Added robust fallback handlers, color formatting, and authentic texture icons so demo toasts (`/gsi testtoast`) and newly looted items never display placeholder red question marks or raw item strings.
- **Movable Anchor Frame**: Integrated `/gsi anchor` and options panel controls to position and lock the toast anywhere on the screen.
- **Asynchronous Item Cache Hook**: Registered `GET_ITEM_INFO_RECEIVED` to seamlessly update toast labels and textures the moment uncached item info arrives from the server.

# GearSetImprover Forever v0.9.0-beta

### Highlights
- **Rebranded to GearSetImprover Forever**: Tailored specifically for WoW Forever / Classic itemization and stat mechanics.
- **New Addon & Minimap Icon**: Crisp dark medallion with a sword, shield, and upgrade arrow.
- **Dedicated Resistances Category**:
  - Organized under a clean Resistenzen section header in the Stat Weights tab.
  - Individual checkboxes for Fire, Nature, Frost, Shadow, and Arcane.
  - Default weight set to 5.0.
  - Inactive resistances are disabled and grayed out (effective score weight = 0.0).
  - Redundant checkboxes removed from the Best Available Gear tab.
- **Interactive Stat Weight Sliders**: Smooth 0.0 to 10.0 range sliders with live two-way synchronization.
- **Tier Set Thresholds & Limits**: Automatic 2, 3, 4, 5, 6, and 8-piece bonus tracking, plus crafted set limits.
- **Item Effect Overrides**: Proc and on-use ratings (overrides.json) factored into item scores.
- **Animated Upgrade Toast Alerts**: Real-time on-screen toast popup with pulsing/blinking glow when looting gear upgrades. Right-click to equip immediately, left-click to dismiss, 60s auto-dismiss timer, and full Blizzard options panel configuration.
- **Full English Localization**: 100% fluent English interface, options, tooltips, and documentation.
