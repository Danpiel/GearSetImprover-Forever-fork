# GearSetImprover Forever

**GearSetImprover Forever** is a gear scoring and Best-in-Bag optimizer built exclusively for **WoW Forever (Client 1.60.1 / Interface 16001)**.

> **Fork** of [GearSetImprover Forever](https://www.curseforge.com/wow/addons/gearsetimprover) by Yakilo. Yakilo's v1.5.0 is built on this fork's v1.4.6; this repository is merged with v1.5.0 and is the source of the fork's CurseForge releases. Changes:
>
> - Item stats: combat ratings from `GetItemStats` are converted to percent (crit 14, hit/haste/expertise 10, dodge 12, parry 15, block 5 rating per 1%), armor/resistances/weapon DPS come from the API, weapon speed is read on every client, and Russian tooltips are parsed.
> - Set bonuses on clients whose set names are not in the English/German table (ruRU) are learned from the item tooltips and kept in SavedVariables.
> - Spec: follows the talent tree with the most points by default (on Forever the three trees are trait groups of one talent tree); the header dropdown has an **Auto** entry, `/gsi spec auto` returns to it. Feral druids pick Cat or Bear once.
> - On a spec or talent change, open item tooltips, upgrade toasts and the Best in Bag list are scored again with the new weights; the "Upgrade(s) found" chat line is printed once per scan instead of on every talent event.
> - Equipment Sets per spec: by default the sets GSI saved for the spec ("Cat ST", "Resto AoE", ...; on a Russian client "Кошка", "Исцеление АоЕ"), or one or more sets added on the spec cards of the Macros & Sets tab. Put on when the spec changes; with several sets a window asks which one. `/gsi set` does it by hand.
> - Item tooltips compare with each spec's saved sets, including the active spec. Each set uses its assigned weights, or the spec's tooltip modes when the set leaves the weights as they are. Set comparisons are enabled by default in Settings.
> - Dual spec: the "GSI Dual Spec" macro (`/gsi toggle`) switches to the other talent group and, once it is active, puts on the gear of the spec it plays; its icon is the spec it switches to. `/gsi go <spec> [mode]` goes to a given spec's group (Auto from the group builds, or chosen in Settings).
> - Login error "Module TooltipHook error: bad argument #2" fixed.
> - `/gsi dump` writes item/tooltip/spec diagnostics to SavedVariables.
>
> - Since v1.4.6: one settings card per spec (sets, the weights each set turns on, tooltip lines, talent group); a set put on turns its spec and weights on, weights picked in GSI put on their set; compact two-column tooltip lines; upgrade toasts wait 3 s after a spec change; a GearSetImprover section in the EllesmereUI panel and EllesmereUI's font; Russian translation; any language can be added as a folder in `Locales/` (see `Locales/README.md`, `tools/l10n.js`).

---

### Why this addon?

If you play on **WoW Forever**, standard stat weight addons like Pawn don't give you accurate numbers. WoW Forever has custom class mechanics and formulas—such as 1/3 bonus healing converting to spell damage for hybrid specs, dedicated Feral AP scaling, Avoidance Reduction, and progressive Dungeon Set bonuses.

On top of that, raw stat calculators fail on items with strong procs or on-use effects (like *Hand of Justice*, *Ironfoe*, or *Darkmoon Cards*).

**GearSetImprover Forever** was made to fix this. It uses the official WoW Forever v2 stat weights, factors in procs and set bonuses, and lets you optimize and equip your best gear from your bags with one click.

---

### What it does

* **Tooltip Item Scores (GSI Score):**
  Hover over any equippable item to see its calculated score for your current class and talent spec. If it's in your bags, you'll see the exact upgrade delta (e.g. `+14.2 GSI Score`) compared to what you're currently wearing.

* **Gear: what you wear and what is better:**
  The **Gear** tab shows what you wear the way the character window does: each item in its slot around your character's model, with its score and a border in the item's quality color. An upgrade icon and its score appear beside the slot. Click a slot to open its bag-items dropdown beside the icon; each item shows its quality-colored name and score, and clicking it equips it. **Equip All** equips every available upgrade (outside of combat). Prefer a list? **Gear tab layout** under Settings > General keeps the list of slots.

* **Wish list:**
  Click the star of an item in **Gear to get** to put it on your wish list. The list stays on screen with where each item comes from until you have it (`/gsi wish` shows or hides it). When a wished item drops, its button glows in the loot window or the Need/Greed window, and once it is in your bags, bank or worn, a message says so and it leaves the list. At the auction house, **Search in Auctionator** looks up the items you can buy.

* **Best set to get:**
  **Best set** in **Gear to get** plans the whole set you can get with the sources ticked: every slot together, with hit and defense caps and set bonuses, and each item where it comes from. Lock a slot to keep its item and plan the rest around it, put the whole set on your wish list with one click, or copy it as JSON for [wowsims](https://github.com/wowsims/forever) (Import > JSON).

* **Gear for a level range:**
  Two boxes in **Gear to get** take a range of levels, such as a battleground's 10-19 (the brackets are in the level menu too). The lists and **Best set** then show what to have at the range's top level: gear up to that level, scored as a character of that level, with the armor it wears then. Gear for levels under the range is listed only where it beats the gear of the range. Talents count as they are now.

* **Stat goal:**
  Pick a stat and type how much of it you want, such as 440 defense. Items that bring you closer to it come first in each slot, and **Best set** reaches the goal before it looks at the score, giving up as little of it as it can. Defense and hit count with what you have without gear, the other stats (resistances among them) from gear alone. Where no set reaches the goal, the one with the most of the stat is shown. Goals are kept per character and spec.

* **Enchants:**
  **Enchants** in **Gear to get** shows, for each item you wear that takes an enchantment, the best one for your spec: how much it adds over what is on it now, where the formula comes from (trainer, vendor, drop, quest, reputation) and what its reagents cost. Prices come from Auctionator's last scan of the auction house (reagents vendors sell are priced without it). The tooltip lists each reagent with its price and the next best enchantments. A click on a row lists everything that goes on the item: enchantments, armor kits, scopes, spikes, arcanums, mantles, oils, stones and poisons, with what each gives, those the score has nothing for (faster boots, mining) and those of raids that are not open yet.

* **Slot Locking:**
  Both layouts have a lock icon for each slot. Click it to cycle between unlocked (gray), locked for the current build (orange), and locked for all builds (red). A lock is bound to the item in the slot when it is set; a build lock keeps targeting that same item when you switch specializations and suggests it again when available, even if it scores lower for the newly active build. It does not silently transfer to a different item equipped later. The specific locked-item suggestion can be equipped directly; other locked slots are not changed by **Equip All**. In the list layout, click the item to open or close its bag-items dropdown, and click a listed item to equip it.

* **Proc & Special Effect Overrides:**
  Items with procs, on-use effects, or special bonuses (Hand of Justice, Ironfoe, Darkmoon Card: Maelstrom, Blackhand's Breadth, etc.) are scored using calculated uptime values (Effect x Uptime). Tooltips display `[GSI Override: +X.X]` with the explanation. Situational bonuses (like extra damage vs Undead) are clearly flagged.

* **Dungeon & Tier Set Bonuses:**
  Tracks set pieces dynamically (2, 3, 4, 5, 6, and 8-piece thresholds for Dungeon Sets). Tooltips tell you your active piece count and the score gain for reaching the next threshold. GSI also enforces the 1-piece limit on crafted tier sets.

* **Dedicated Resistances Section:**
  In the **Stat Weights** tab, there is a dedicated **"Resistenzen"** category with individual checkboxes for **Fire**, **Nature**, **Frost**, **Shadow**, and **Arcane**.
  - When checked, resistances default to **5.0**, ensuring resistance pieces are strongly prioritized for encounters like Molten Core (Fire) or AQ40 (Nature).
  - When unchecked, resistances are grayed out with **0.0** weight, so they won't interfere with your normal DPS or Tank gear.

* **Bag Clean-up (Aussortieren):**
  Finds obsolete gear in your bags using the active and alternate specs and any linked equipment sets. The configured score threshold applies to each comparison.
  - **Does NOT vendor gray trash loot** (this is an equipment evaluator, not a junk seller).
  - Items saved in any Blizzard Equipment Set are completely protected.
  - Profession tools that are weapons (Mining Pick, Blacksmith Hammer, Skinning Knife, Arclight Spanner, Pip's Skinner), fishing poles and quest items are never listed.
  - You can permanently lock specific items so they never appear on the sell list.

* **Custom Stat Weights & Pawn String Support:**
  Fine-tune any stat weight using smooth sliders (0.0 to 10.0, step 0.1). You can export and import custom strings, fully compatible with standard Pawn strings.

* **1-Click Action Bar Macros:**
  The **Macros & Sets** tab makes ready-to-use equip macros for your class (e.g. Tank Survival vs Threat, DPS Single-Target vs AoE) that you can drag straight onto your action bars.

* **Settings in the window:**
  The addon's settings are the **Settings** tab of the GSI window, on five pages: General, Window look, Rating display, Upgrade Toasts and Clean-up.

---

### Slash Commands

* `/gsi` – Open or close the main window
* `/gsi equip` (or `/gsibib`) – Optimize and equip best available gear
* `/gsi options` (or `/gsi settings`) – Open the Settings tab of the window
* `/gsi gear` – Open the Gear tab (what you wear and what is better in your bags)
* `/gsi macros` – Open the Macros & Sets tab
* `/gsi help` – Display available commands in chat

**Role shortcuts for macros:**
* **Warriors & Paladins:** `/gsi equip prot survival` or `/gsi equip prot threat`
* **Druids:** `/gsi equip bear` or `/gsi equip cat`
* **DPS:** `/gsi equip fury st` or `/gsi equip fury aoe`

---

### Versioning & Release Status

* **Current Version:** `1.5.0` (Official Release - Build 1.60.1.71091 Stat Audit, Live `C_Traits` Talent Integration & Flat Material UI)
* GearSetImprover Forever is in official release with full support for WoW Forever (Client 1.60.1 / Interface 16001), featuring audited theorycrafting values across all 28 specs (Build 71091 hotfixes), live `C_ClassTalents` / `C_Traits` talent integration, Dual Spec macros, and a modern Flat Material UI.

---

### Credits & Special Thanks

* Special thanks to **stroke1611** ([https://www.twitch.tv/stroke1611](https://www.twitch.tv/stroke1611)) and **followpawl** ([https://www.twitch.tv/followpawl](https://www.twitch.tv/followpawl)) for testing, community feedback, and support!
* Thanks to the entire WoW Forever theorycrafting and testing community.
* Where gear drops and how often, in **Gear to get**, comes from [LibForeverLoot](https://github.com/Danpiel/LibForeverLoot) (MIT): built from the game's own tables, data from **EG Link** by Efficient Games ([https://efficient.games](https://efficient.games), CC BY 4.0) and **AllTheThings** (MIT). Its `NOTICE.md` ships with the addon in `Libs/LibForeverLoot`.

---

### Installation

1. Download the latest release zip (`GearSetImprover.zip`).
2. Extract the folder into your World of Warcraft directory:
   `World of Warcraft\_classic_\Interface\AddOns\`
3. Ensure the folder name is `GearSetImprover` (containing `GearSetImprover.toc` directly inside).
4. Launch the game and type `/gsi` in chat.

---

### Development

* [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md): the layout (`Core`, `Weights`, `Scoring`, `Features`, `UI`), load order, what the addon loads and what it costs, where data comes from.
* [`AGENTS.md`](AGENTS.md): the rules for changing the repository, for AI agents and people alike.
* [`tools/weights/README.md`](tools/weights/README.md): the one way to update stat weights and simmed trinket and relic values.
* `bash tools/check/all.sh` runs every check CI runs (on Windows in WSL).
* A release is the addon and the weights committed with it: `tools/` and `docs/` are not in the ZIP.
