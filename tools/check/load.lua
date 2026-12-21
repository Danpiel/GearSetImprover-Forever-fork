-- Headless load check (Lua 5.1, no game): loads the addon's data files the way the client would for a
-- language and checks what they leave behind.
--   lua5.1 tools/check/load.lua [locale ...]        from the repository root; no locale: every language
--
-- It reads GearSetImprover.toc in order, follows the libraries' XML files and honours
-- "[AllowLoadTextLocale ...]", then loads the files that are pure data: Libs, Locales and the weight
-- profiles (Weights\Profiles_*.lua). The other modules need the game's API and are only syntax-checked
-- (luac -p, luacheck). Checked for each language:
--   * every file the TOC lists for it loads without an error;
--   * the libraries are filled (sets and their bonuses' procs, item stats, trinkets, other gear's effects, simmed values, the bosses'
--     loot) and the gear catalog is still text until something reads lib.Catalog, then becomes tables;
--   * only English and the client's language are in memory (and its fallback: esES for esMX);
--   * every simmed profile (Weights\Profiles_Sim.lua) is a profile the addon has and was applied to it,
--     every spec and mode maps to a profile, and every weight is a number that is not negative;
--   * no hand-made profile sets one stat under two names (HASTE and SPELL_HASTE).
-- It also prints what the data keeps in memory, so a change that loads more shows up in review.

local TOC = "GearSetImprover.toc"
local ALL = { "enUS", "deDE", "ruRU", "frFR", "esES", "esMX", "ptBR", "itIT", "koKR", "zhCN", "zhTW" }
local FALLBACK = { esMX = "esES", ptPT = "ptBR", enGB = "enUS" }

-- The few globals of the client the data files use
strmatch, strfind, strsub, format = string.match, string.find, string.sub, string.format

local failures = 0
local function fail(locale, msg)
    failures = failures + 1
    print(string.format("FAIL [%s] %s", locale, msg))
end

local function memory()
    collectgarbage("collect")
    collectgarbage("collect")
    return collectgarbage("count")
end

-- The files the client loads for a language: { path, ... } in order
local function tocFiles(locale)
    local files = {}
    for line in io.lines(TOC) do
        line = line:gsub("\r$", ""):gsub("^%s+", ""):gsub("%s+$", "")
        if line ~= "" and line:sub(1, 1) ~= "#" then
            local path, cond = line:match("^(.-)%s*%[AllowLoadTextLocale%s+([^%]]+)%]$")
            path = path or line
            local allowed = true
            if cond then
                allowed = false
                for l in cond:gmatch("%a+") do
                    if l == locale then allowed = true end
                end
            end
            if allowed then
                path = path:gsub("\\", "/")
                if path:match("%.xml$") then
                    local dir = path:match("^(.*)/[^/]+$")
                    for xmlLine in io.lines(path) do
                        local script = xmlLine:match('<Script%s+file="([^"]+)"')
                        if script then files[#files + 1] = dir .. "/" .. script:gsub("\\", "/") end
                    end
                else
                    files[#files + 1] = path
                end
            end
        end
    end
    return files
end

-- (Libs/LibDanpielUI is a window, not data: tools/check/ui.lua loads it)
local function isData(path)
    if path:match("^Libs/LibDanpielUI/") then return false end
    return path:match("^Libs/") or path:match("^Locales/") or path:match("^Weights/Profiles_[%w_]+%.lua$")
end

local function finite(v)
    return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

-- A hand-made profile that sets one stat under two of its names (HASTE and SPELL_HASTE both read Haste):
-- which value the addon takes then depends on the order pairs() visits them. Checked on the hand-made
-- profiles, before Profiles_Sim.lua puts the simmed weights over them. A key written twice in one table
-- is luacheck's W314 (.luacheckrc).
local function checkStatNames(locale, cfg)
    local profiles = cfg and cfg.Profiles_v2_2
    if type(profiles) ~= "table" or not cfg.NormalizeProfileWeights then return end
    for id, p in pairs(profiles) do
        local seen = {}
        for raw in pairs(type(p.weights) == "table" and p.weights or {}) do
            local stat = next(cfg:NormalizeProfileWeights({ [raw] = 0 }))
            if seen[stat] then
                local a, b = seen[stat], raw
                if b < a then a, b = b, a end
                fail(locale, "profile " .. id .. " sets " .. stat .. " twice: " .. a .. " and " .. b)
            else
                seen[stat] = raw
            end
        end
    end
end

local function check(locale)
    -- a fresh client
    for _, g in ipairs({ "LibStub", "GSI_Config", "GSI_L", "GSI_LOCALE", "GSI_SET_NAMES", "GSI_AddTranslations", "GSI_AddSetNames" }) do
        _G[g] = nil
    end
    GetLocale = function() return locale end

    local before = memory()
    local loaded, texts = 0, 0
    for _, path in ipairs(tocFiles(locale)) do
        if path == "Weights/Profiles_Sim.lua" then checkStatNames(locale, GSI_Config) end
        if isData(path) then
            local chunk, err = loadfile(path)
            if not chunk then
                fail(locale, err)
            else
                local ok, runErr = pcall(chunk)
                if not ok then fail(locale, path .. ": " .. tostring(runErr)) end
                loaded = loaded + 1
            end
        end
    end
    local kept = memory() - before

    -- libraries
    local items = LibStub and LibStub("LibForeverItemData-1.0", true)
    local trinkets = LibStub and LibStub("LibForeverTrinketData-1.0", true)
    if not (items and trinkets) then
        fail(locale, "the libraries did not register")
        return
    end
    if not next(items.Sets) then fail(locale, "LibForeverItemData: no sets") end
    if not next(items.Items) then fail(locale, "LibForeverItemData: no item stats") end
    if not next(trinkets.Trinkets) then fail(locale, "LibForeverTrinketData: no trinkets") end
    -- Use and proc effects the score reads: a kind and trigger it knows, numbers, no text
    local TRIGGERS = { hit = true, cast = true, struck = true }
    local function checkEffects(where, effects)
        if type(effects) ~= "table" or not effects[1] then fail(locale, where .. " has no effects") end
        for _, e in ipairs(effects or {}) do
            if e.kind ~= "use" and e.kind ~= "proc" then fail(locale, where .. ": kind " .. tostring(e.kind)) end
            if e.kind == "proc" and not TRIGGERS[e.trigger] then fail(locale, where .. ": trigger " .. tostring(e.trigger)) end
            if e.text ~= nil then fail(locale, where .. " holds a text") end
            for k, v in pairs(e) do
                if k == "stats" then
                    for stat, x in pairs(v) do
                        if not finite(x) then fail(locale, where .. " " .. tostring(stat) .. " is not a number") end
                    end
                elseif k ~= "kind" and k ~= "trigger" and not finite(v) then
                    fail(locale, where .. " " .. tostring(k) .. " is not a number")
                end
            end
        end
    end
    -- other gear's effects (Data\Gear.lua): no trinket among them
    if type(trinkets.Gear) ~= "table" or not next(trinkets.Gear) then
        fail(locale, "LibForeverTrinketData: no gear effects")
    else
        for id, g in pairs(trinkets.Gear) do
            local where = "LibForeverTrinketData gear " .. tostring(id)
            if trinkets.Trinkets[id] then fail(locale, where .. " is a trinket too") end
            checkEffects(where, g.effects)
        end
    end
    -- set bonuses' procs (Data\Sets.lua): only on bonuses without stats, which the score reads instead
    local setProcs = 0
    for id, set in pairs(items.Sets) do
        for _, b in ipairs(set.bonuses or {}) do
            if b.effects ~= nil then
                local where = "LibForeverItemData set " .. tostring(id) .. " bonus " .. tostring(b.pieces)
                setProcs = setProcs + 1
                if b.stats then fail(locale, where .. " has stats and effects") end
                checkEffects(where, b.effects)
            end
        end
    end
    if setProcs == 0 then fail(locale, "LibForeverItemData: no set bonus procs") end
    for _, key in ipairs({ "SimValues", "RelicSimValues" }) do
        local sv = trinkets[key]
        if type(sv) ~= "table" or type(sv.specs) ~= "table" or not next(sv.specs) then
            fail(locale, "LibForeverTrinketData: no " .. key)
        else
            for spec, s in pairs(sv.specs) do
                for id, v in pairs(s.items or {}) do
                    if not finite(v) then fail(locale, key .. " " .. spec .. " " .. tostring(id) .. " is not a number") end
                end
            end
        end
    end

    -- enchantment values (Data\EnchantSimValues.lua): loaded, numbers by enchant ID, the off hand's (offHand) too;
    -- no specs until an enchant sweep has been taken (tools/weights/README.md)
    local enchantSims = trinkets.EnchantSimValues
    if type(enchantSims) ~= "table" or type(enchantSims.specs) ~= "table" then
        fail(locale, "LibForeverTrinketData: no EnchantSimValues")
    else
        for spec, s in pairs(enchantSims.specs) do
            for _, list in ipairs({ "items", "offHand" }) do
                for id, v in pairs(s[list] or {}) do
                    if type(id) ~= "number" or not finite(v) then
                        fail(locale, "EnchantSimValues " .. spec .. " " .. list .. " " .. tostring(id) .. " is not a number")
                    end
                end
            end
        end
    end

    -- set bonus values (Data\SetSimValues.lua): loaded, numbers by set and piece count; no specs until a set sweep
    -- has been taken (tools/weights/README.md)
    local setSims = trinkets.SetSimValues
    if type(setSims) ~= "table" or type(setSims.specs) ~= "table" then
        fail(locale, "LibForeverTrinketData: no SetSimValues")
    else
        for spec, s in pairs(setSims.specs) do
            for id, bonuses in pairs(s.sets or {}) do
                for pieces, v in pairs(bonuses) do
                    if type(pieces) ~= "number" or not finite(v) then
                        fail(locale, "SetSimValues " .. spec .. " set " .. tostring(id) .. " bonus " .. tostring(pieces) .. " is not a number")
                    end
                end
            end
        end
    end

    -- what the bosses drop (LibForeverLoot): its data loaded to the end, and the names of the client's language only
    -- (its Data\Names.lua keeps the client's list, empty where the game has no names in it, and lets the others go;
    -- an English client keeps none)
    local loot = LibStub("LibForeverLoot-1.0", true)
    if not (loot and loot.GetInstances) then
        fail(locale, "LibForeverLoot did not register")
    else
        if loot.loading then fail(locale, "LibForeverLoot: its data did not finish loading (Loaded.lua)") end
        local bosses, drops = 0, 0
        for _, inst in ipairs(loot:GetInstances()) do
            for _, boss in ipairs(inst.bosses or {}) do
                bosses = bosses + 1
                drops = drops + #(boss.loot or {}) / 2
            end
        end
        if bosses == 0 or drops == 0 then fail(locale, "LibForeverLoot: no bosses or no loot") end
        local picked = type(loot.names) == "table" and type(loot.names.lfg) == "table"
        if locale == "enUS" and picked then fail(locale, "LibForeverLoot holds names in another language") end
        if locale ~= "enUS" and not picked then fail(locale, "LibForeverLoot did not pick the client's language") end
    end

    -- only English and the client's language (and its fallback) in memory
    local want = { enUS = true, [locale] = true }
    if FALLBACK[locale] then want[FALLBACK[locale]] = true end
    local own = 0
    local function onlyWanted(t, what)
        for l in pairs(t or {}) do
            if not want[l] then fail(locale, what .. " holds a text in " .. tostring(l)) return false end
            if l == locale then own = own + 1 end
            texts = texts + 1
        end
        return true
    end
    for id, set in pairs(items.Sets) do
        if not onlyWanted(set.name, "set " .. id) then break end
        for _, b in ipairs(set.bonuses or {}) do onlyWanted(b.text, "set " .. id .. " bonus") end
    end
    for id, t in pairs(trinkets.Trinkets) do
        if not onlyWanted(t.name, "trinket " .. id) then break end
        for _, e in ipairs(t.effects or {}) do onlyWanted(e.text, "trinket " .. id .. " effect") end
    end
    -- (Wowhead has few Italian set names, so any text of the language counts)
    if locale ~= "enUS" and own == 0 then fail(locale, "the libraries hold no text in the client's language") end

    -- the catalog: text until read
    if rawget(items, "Catalog") ~= nil then fail(locale, "the gear catalog was built at load") end
    if type(rawget(items, "CatalogSource")) ~= "string" then fail(locale, "the gear catalog's text is missing") end
    -- (and LibForeverLoot's index of the bosses by item, which Gear to get builds with the catalog)
    if loot and loot.index ~= nil then fail(locale, "LibForeverLoot's index was built at load") end
    local withText = memory() - before
    local catalog = items.Catalog
    if type(catalog) ~= "table" or type(catalog.items) ~= "table" or not next(catalog.items) then
        fail(locale, "lib.Catalog did not build")
    end
    if rawget(items, "CatalogSource") ~= nil then fail(locale, "the catalog's text was kept after the build") end
    if loot and loot.GetItemSources then loot:GetItemSources(0) end
    local withCatalog = memory() - before

    -- translations of the addon's texts
    local translated = 0
    if type(GSI_L) == "table" then
        for _ in pairs(GSI_L) do translated = translated + 1 end
    else
        fail(locale, "Locales.lua did not load")
    end
    if locale ~= "enUS" and translated == 0 then fail(locale, "no translations for the client's language") end
    if locale == "enUS" and translated ~= 0 then fail(locale, "translations loaded on an English client") end

    -- weights
    local cfg = GSI_Config
    local profiles = cfg and cfg.Profiles_v2_2
    local simmed, total = 0, 0
    if type(profiles) ~= "table" or not next(profiles) then
        fail(locale, "no weight profiles")
    else
        for id, p in pairs(profiles) do
            total = total + 1
            if type(p.weights) ~= "table" then
                fail(locale, "profile " .. id .. " has no weights")
            else
                for stat, v in pairs(p.weights) do
                    if not finite(v) or v < 0 then fail(locale, "profile " .. id .. " " .. tostring(stat) .. " = " .. tostring(v)) end
                end
            end
        end
        for key, id in pairs(cfg.SpecModeToProfileID or {}) do
            if not profiles[id] then fail(locale, key .. " maps to a profile that does not exist: " .. tostring(id)) end
        end
        local sim = cfg.SimWeights
        if type(sim) ~= "table" or type(sim.profiles) ~= "table" then
            fail(locale, "no simmed weights (Weights/Profiles_Sim.lua)")
        else
            for id, s in pairs(sim.profiles) do
                local p = profiles[id]
                if not p then
                    fail(locale, "simmed profile " .. id .. " is not a profile of the addon")
                elseif not p.simmed then
                    fail(locale, "simmed profile " .. id .. " was not applied")
                else
                    simmed = simmed + 1
                end
                for stat, pts in pairs(s.points or {}) do
                    local last = -1
                    for _, pt in ipairs(pts) do
                        if not (finite(pt[1]) and finite(pt[2])) or pt[1] < last or pt[2] < 0 then
                            fail(locale, "simmed profile " .. id .. " " .. stat .. ": points must rise by % and not be negative")
                        end
                        last = pt[1]
                    end
                end
            end
        end
    end

    print(string.format("%s: %2d data files, %5d texts of the addon, %d/%d profiles simmed; memory %5.0f KB at load, %5.0f KB with the catalog built",
        locale, loaded, translated, simmed, total, withText, withCatalog))
    return kept
end

local locales = {}
for i = 1, #arg do locales[#locales + 1] = arg[i] end
if #locales == 0 then locales = ALL end
for _, locale in ipairs(locales) do check(locale) end
if failures > 0 then
    print(failures .. " failure(s)")
    os.exit(1)
end
print("load check passed")
