# Rules for agents

For every AI agent and person changing this repository. What lives where and
why is in `docs/ARCHITECTURE.md`; read it before a change that adds a file,
moves code between folders or touches data.

GearSetImprover Forever is a World of Warcraft addon for the WoW Forever
client (Interface 16001, Lua 5.1). The repository root is the addon folder.

## Before every commit

```
bash tools/check/all.sh
```

On Windows run it in WSL. It needs `lua5.1`, `luac5.1`, `luacheck`, `node` and
`python3`, and is what CI runs. Do not commit with a failing check, and do not
weaken a check to get past it.

## Structure

1. **A file goes into its layer.** `Core` < `Weights` < `Scoring` <
   `Features`, `UI`. Foundation and metadata in `Core`; numbers that say what
   something is worth in `Weights`; calculation in `Scoring`; what the player
   sees outside the main window in `Features`; the window in `UI`.
2. **A layer uses only the layers below it.** Never add a reference from a
   lower layer to a higher one (`tools/check/layers.js` fails on it, and its
   `KNOWN` list is not to be extended). If lower code must tell higher code
   something, the higher code asks, or registers a callback.
3. **Every loaded file is in `GearSetImprover.toc`, in dependency order,** in
   its layer's block. A Lua file the TOC does not load fails the release
   check: list it or delete it. Paths in the TOC match the files' case exactly.
4. **No new top-level folders** without a row in the layout table of
   `docs/ARCHITECTURE.md`. Development files go under `tools/`, documentation
   under `docs/`. Do not add planning notes, analyses or scratch files to the
   repository.
5. **Module tables are globals named `GSI_<Module>`,** each owned by one
   layer (`GSI_UI` is shared by `UI` and `Features`). Everything else in a
   file is `local`. New SavedVariables keys go under `GearSetImproverDB`.

## Load budget

The client runs every TOC file at login and keeps the result in memory.

6. **Text in a language other than English loads only on that language's
   client.** Its TOC line ends in `[AllowLoadTextLocale xxXX]` (plus the
   clients that fall back to it: `esES, esMX`; `ptBR, ptPT`). This holds for
   `Locales/` and for the libraries' `Data/Locales/`.
7. **Large data that one screen needs is built when the screen opens,** not at
   load. The gear catalog is the model: text in the file, tables on first
   read of `lib.Catalog`. Do not read `lib.Catalog` at load or from code that
   runs for every item.
8. **New code does no work at file scope** beyond defining tables and
   functions and registering data (`GSI_AddTranslations`, `ApplySimWeights`).
   Frames, scans and hooks start from the entry point's events, and a window
   or tab builds its frames when it is first shown.
9. **Assets are named literally in the code** (`"...\\Textures\\UpgradeArrow"`).
   An asset no loaded file names fails the release check: delete it.
10. `tools/check/load.lua` prints the memory each language takes. If a change
    moves it by more than a few hundred KB, say so in the pull request.

## Weights

11. **One way in for simmed numbers:** a sim result goes through
    `node tools/weights/update.js <result.json>`, and the results
    (`tools/weights/results/`) and the files it writes are committed together
    (`tools/weights/README.md`).
12. **Never edit a generated file by hand:** `Weights/Profiles_Sim.lua`,
    `Libs/LibForeverTrinketData-1.0/Data/SimValues.lua`, `RelicSimValues.lua`
    and `SetSimValues.lua`, `Weights/ScoreScale.lua`, and the library data
    listed under "Other generated data" in `docs/ARCHITECTURE.md`. Change the
    generator or its input and run it.
13. **Hand-made numbers have one home and no copy:** profiles in
    `Weights/Profiles_<armor>.lua`, item overrides and set bonuses that change
    a class ability in `Weights/Overrides.lua` (each with its `why`), racials
    in `Weights/RaceBonus.lua`. A simmed stat that must stay hand-made
    is named in the profile's `handMade` in `tools/simweights/config.json`,
    with its `why`.
14. **Sims do not run on a workstation.** Stat weights: the GitHub workflow
    "Sim weights". Trinket and relic values: simbot's Job on hive. Locally
    only `simweights -dry`, which sims nothing.

## Release

15. **A release packs the addon and the weights already committed, nothing
    else.** The ZIP is the TOC, the files it loads, the assets and the
    licences of the libraries it loads; no tools, docs, READMEs or sim
    results. The release workflow runs no sim, fetches no
    run and commits nothing. New weights are merged before the tag.
16. A release is a tag `v<version>` on `main` with the same version in
    `GearSetImprover.toc` and a section `# GearSetImprover Forever v<version>`
    at the top of `CHANGELOG.md`. Do not tag or publish unless asked.
17. **At most one release a day.** Changes merged after the day's release
    (the date of the newest `v*` tag) wait for the next day and go out
    together in one version; do not cut a second version the same day for
    them. If asked for one anyway, say that today's release is already out
    and tag only when the user confirms.

## Text

18. Player-facing text is wrapped: `L["English text"]`, the key a plain
    double-quoted literal. After adding texts run
    `node tools/l10n.js update <locale>` for the languages you translate and
    `node tools/l10n.js check <locale>` (`Locales/README.md`).
19. Comments and documentation are in English and say what the code does and
    why, not what changed.

## Files

20. **LF line endings, UTF-8 without BOM, in every file.** The check fails on
    CR. On Windows do not write files with tools that emit CRLF.
21. Lua 5.1 only: no `goto`, no `//`, no `\z`, no bitwise operators (the
    client has the `bit` library); `loadstring`, not `load` with a string.

## Git

22. Work on a branch off `main` and open a pull request to `main`; do not push
    to `main`. Names: `feat/...`, `fix/...`, `refactor/...`, `docs/...`,
    `data/weights-YYYY-MM-DD` for weights.
23. **Work in the checkout the game loads from.** The client reads the addon
    through a link to this working copy, so the branch checked out here is
    what the game runs after `/reload` (a changed file list in the TOC needs a
    restart). Switch branches in this copy; do not make a separate
    `git worktree` for a change.
24. One concern per pull request. Weights data, a refactoring and a feature do
    not share one.
25. Do not commit build output (`dist/`), caches (`tools/forever-data/cache/`),
    a wowsims checkout or sim output; `.gitignore` lists them.

## What the checks do not cover

Nothing here runs the game. A change to frames, events, hooks, the TOC or
anything the client parses is not verified until someone has logged in with
it: say plainly in the pull request what was tested in game and what was not.
