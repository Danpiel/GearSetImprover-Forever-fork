-- ============================================================
-- GearSetImprover - SetPlanner.lua (WoW Forever)
-- The best whole set out of the gear a character can get: for every slot the
-- items of a pool (Gear to get's candidates, the item worn), scored together
-- by GSI_OptimizationEngine:EvaluateSetup, so hit, defense and weapon skill
-- count up to their caps and set bonuses count for the pieces worn together.
--
-- The search runs as a coroutine, a few milliseconds a frame:
--   1. the client loads the items' data (those it never gets are left out);
--   2. each item is scored alone in its slot, and a slot keeps its best few,
--      plus its set pieces and items with hit, defense or weapon skill (they
--      may be worth more together than alone);
--   3. starting from the best item of every slot, each slot is changed while
--      the set scores higher: single slots, the two rings and the two trinkets
--      as pairs, the weapons as a two-hander or a main and off hand, and each
--      item set put on whole. Locked slots keep their item.
-- ============================================================

GSI_SetPlanner = {}
local P = GSI_SetPlanner

local GetItemInfo = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo or function() return nil end
local GetItemInfoInstant = (C_Item and C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant or function() return nil end

local SLICE_MS = 8          -- time a frame spends on the search
local LOAD_SECONDS = 6      -- how long the client is given for the items' data
local LOAD_TRIES = 600      -- frames at most, where the client has no clock that moves
local KEEP = 6              -- best items a slot keeps
local KEEP_PAIR = 8         -- rings, trinkets and weapons
local KEEP_EXTRA = 4        -- set pieces and capped-stat items kept beyond them
local PASSES = 5            -- rounds over all slots at most
local EPS = 1e-6

local HEAD, NECK, SHOULDER, BACK, CHEST, WRIST, HANDS, WAIST, LEGS, FEET = 1, 2, 3, 15, 5, 9, 10, 6, 7, 8
local FINGER1, FINGER2, TRINKET1, TRINKET2, MAINHAND, OFFHAND, RANGED = 11, 12, 13, 14, 16, 17, 18
local SINGLE = { HEAD, NECK, SHOULDER, BACK, CHEST, WRIST, HANDS, WAIST, LEGS, FEET, RANGED }
P.SLOTS = { HEAD, NECK, SHOULDER, BACK, CHEST, WRIST, HANDS, WAIST, LEGS, FEET,
            FINGER1, FINGER2, TRINKET1, TRINKET2, MAINHAND, OFFHAND, RANGED }

local clock = debugprofilestop or function() return GetTime() * 1000 end
local sliceStart = 0
local running             -- the search under way (a table), nil when none

-- Inside the search: hands the rest of the frame back to the game once the slice is used
function P.Step()
    if coroutine.running() and clock() - sliceStart > SLICE_MS then coroutine.yield() end
end

function P:IsRunning()
    return running ~= nil
end

function P:Stop()
    running = nil
end

local function Eval(setup)
    local OE = GSI_OptimizationEngine
    local ok, score = pcall(OE.EvaluateSetup, OE, setup)
    if not ok or type(score) ~= "number" then return -math.huge end
    return score
end

local function Copy(setup)
    local out = {}
    for k, v in pairs(setup) do out[k] = v end
    return out
end

local function Is2H(opt)
    return opt and opt.loc == "INVTYPE_2HWEAPON"
end

-- Unique items: never the same item in both rings, trinkets or hands; the client's Unique-Equipped rules besides
local function Conflict(setup, slot, opt)
    if not opt then return false end
    local other = (slot == FINGER1 and FINGER2) or (slot == FINGER2 and FINGER1)
        or (slot == TRINKET1 and TRINKET2) or (slot == TRINKET2 and TRINKET1)
        or (slot == MAINHAND and OFFHAND) or (slot == OFFHAND and MAINHAND)
    local o = other and setup[other]
    if o and o.id == opt.id and (slot ~= OFFHAND and slot ~= MAINHAND or opt.unique) then return true end
    local OE = GSI_OptimizationEngine
    if OE.HasUniqueConflict then
        local ok, bad = pcall(OE.HasUniqueConflict, OE, opt.link, setup, slot, opt.loc)
        if ok and bad then return true end
    end
    return false
end

-- An option for the search: { id, link, loc, set, synergy, worn, score }
local function Option(id, link, worn)
    local name, fullLink = GetItemInfo(link or id)
    if not name then return nil end
    link = link or fullLink
    local _, _, _, loc = GetItemInfoInstant(link)
    local o = { id = id, link = link, loc = loc, worn = worn or nil }
    if GSI_SetBonus and GSI_SetBonus.GetSetNameFromLink then
        local ok, set = pcall(GSI_SetBonus.GetSetNameFromLink, GSI_SetBonus, link)
        if ok and set then o.set = set end
    end
    local stats = GSI_ItemScore and GSI_ItemScore.GetParsedStats and GSI_ItemScore:GetParsedStats(link)
    if stats and ((stats.Hit or 0) > 0 or (stats.Defense or 0) > 0 or (stats.WeaponSkill or 0) > 0
        or (stats.AvoidanceReduction or 0) > 0) then
        o.synergy = true
    end
    if GSI_OptimizationEngine.GetItemUniqueInfo then
        local ok, u = pcall(GSI_OptimizationEngine.GetItemUniqueInfo, GSI_OptimizationEngine, link)
        if ok and type(u) == "table" and u.isUnique then o.unique = true end
    end
    return o
end

local function ScoreAlone(opt, slot)
    local IS = GSI_ItemScore
    local ok, s = pcall(IS.Calculate, IS, opt.link, nil, nil, nil, slot)
    return (ok and type(s) == "number") and s or 0
end

-- ------------------------------------------------------------
-- The search
-- ------------------------------------------------------------

-- ids: { [slot] = { itemID, ... } } (rings: the same list for 11 and 12, trinkets for 13 and 14); worn: the
-- setup worn (GetCurrentSetup); locks: { [slot] = itemID }; progress(phase, done, total)
local function Run(job, gather, locks, progress)
    local ids = gather()
    if running ~= job then return nil end

    -- 1. The items' data
    local all, seen = {}, {}
    for _, list in pairs(ids) do
        for _, id in ipairs(list) do
            if not seen[id] then seen[id] = true; all[#all + 1] = id end
        end
    end
    for _, id in pairs(locks) do
        if not seen[id] then seen[id] = true; all[#all + 1] = id end
    end
    local deadline, tries = GetTime() + LOAD_SECONDS, 0
    while true do
        local missing = 0
        for _, id in ipairs(all) do
            if not (GSI_ItemData and GSI_ItemData:IsReady(id) or GetItemInfo(id)) then missing = missing + 1 end
        end
        progress("load", #all - missing, #all)
        tries = tries + 1
        if missing == 0 or GetTime() > deadline or tries > LOAD_TRIES then break end
        coroutine.yield()
        if running ~= job then return nil end
    end

    -- 2. Each item alone; the worn items besides
    local worn = GSI_OptimizationEngine:GetCurrentSetup()
    local pools, done, total = {}, 0, #all
    local built = {}       -- the list of rings (trinkets) is shared by both slots: scored once
    local wornOpt = {}
    for _, slot in ipairs(P.SLOTS) do
        local list = ids[slot] or {}
        local pool = built[list]
        if not pool then
            pool = {}
            local scoreSlot = slot
            for _, id in ipairs(list) do
                local o = Option(id)
                if o then
                    o.score = ScoreAlone(o, scoreSlot)
                    pool[#pool + 1] = o
                end
                done = done + 1
                progress("score", done, total)
                P.Step()
                if running ~= job then return nil end
            end
            built[list] = pool
        end
        pools[slot] = pool
    end
    for _, slot in ipairs(P.SLOTS) do
        local w = worn[slot]
        if w and w.link then
            local id = tonumber(w.link:match("item:(%d+)"))
            local o = id and Option(id, w.link, true)
            if o then
                o.score = ScoreAlone(o, slot)
                wornOpt[slot] = o
                -- a pair's worn items go into the list both slots share
                local pool = pools[slot]
                local dup = false
                for _, x in ipairs(pool) do if x.worn and x.link == o.link then dup = true end end
                if not dup then pool[#pool + 1] = o end
            end
        end
    end
    -- A locked item is an option of its slot whatever the filters
    local lockOpt = {}
    for slot, id in pairs(locks) do
        local o
        for _, x in ipairs(pools[slot] or {}) do if x.id == id then o = x; break end end
        if not o then
            o = Option(id)
            if o then
                o.score = ScoreAlone(o, slot)
                local pool = pools[slot] or {}
                pool[#pool + 1] = o
                pools[slot] = pool
            end
        end
        lockOpt[slot] = o
    end
    -- Best first; keep the best few, the set pieces and capped-stat items, the worn and the locked items
    for list, pool in pairs(built) do
        table.sort(pool, function(a, b)
            if a.score ~= b.score then return a.score > b.score end
            return a.id < b.id
        end)
        local keep = KEEP
        for slot, l in pairs(ids) do
            if l == list and (slot == FINGER1 or slot == TRINKET1 or slot == MAINHAND or slot == OFFHAND) then keep = KEEP_PAIR end
        end
        local out, extra = {}, 0
        for i, o in ipairs(pool) do
            local locked = false
            for _, lo in pairs(lockOpt) do if lo == o then locked = true end end
            if i <= keep or o.worn or locked then
                out[#out + 1] = o
            elseif (o.set or o.synergy) and extra < KEEP_EXTRA then
                extra = extra + 1
                out[#out + 1] = o
            end
        end
        for slot, p in pairs(pools) do if p == pool then pools[slot] = out end end
        built[list] = out
    end

    -- 3. The set
    progress("search", 0, 0)
    local cur = {}
    for _, slot in ipairs(P.SLOTS) do
        if lockOpt[slot] then
            cur[slot] = lockOpt[slot]
        else
            for _, o in ipairs(pools[slot] or {}) do
                if not Conflict(cur, slot, o) then cur[slot] = o; break end
            end
        end
    end
    if Is2H(cur[MAINHAND]) and not lockOpt[OFFHAND] then cur[OFFHAND] = nil end
    local score = Eval(cur)
    -- The gear worn (the locked items in their slots) is the start instead where it scores higher: the passes only
    -- take a change that raises the score, so the set never ends below what is worn
    local fromWorn = {}
    for slot, o in pairs(lockOpt) do fromWorn[slot] = o end
    for _, slot in ipairs(P.SLOTS) do
        local o = wornOpt[slot]
        if o and not fromWorn[slot] and not Conflict(fromWorn, slot, o) then fromWorn[slot] = o end
    end
    if Is2H(fromWorn[MAINHAND]) and fromWorn[OFFHAND] then
        if lockOpt[OFFHAND] and not lockOpt[MAINHAND] then fromWorn[MAINHAND] = nil else fromWorn[OFFHAND] = nil end
    end
    local wornScore = Eval(fromWorn)
    if wornScore > score then cur, score = fromWorn, wornScore end

    local function Try(test)
        local s = Eval(test)
        P.Step()
        if s > score + EPS then
            cur, score = test, s
            return true
        end
        return false
    end

    local function SinglePass()
        local improved = false
        for _, slot in ipairs(SINGLE) do
            if not lockOpt[slot] then
                for _, o in ipairs(pools[slot] or {}) do
                    if o ~= cur[slot] and not Conflict(cur, slot, o) then
                        local test = Copy(cur)
                        test[slot] = o
                        if Try(test) then improved = true end
                    end
                end
            end
        end
        return improved
    end

    local function PairPass(a, b)
        if lockOpt[a] and lockOpt[b] then return false end
        local improved = false
        local aOpts = lockOpt[a] and { lockOpt[a] } or pools[a] or {}
        local bOpts = lockOpt[b] and { lockOpt[b] } or pools[b] or {}
        local shared = not lockOpt[a] and not lockOpt[b]
        for i, x in ipairs(aOpts) do
            for j, y in ipairs(bOpts) do
                if (not shared or i < j) and x.id ~= y.id and not (x == cur[a] and y == cur[b]) then
                    local test = Copy(cur)
                    test[a], test[b] = x, y
                    if not Conflict(test, a, x) and not Conflict(test, b, y) and Try(test) then improved = true end
                end
            end
        end
        -- one item alone where the list has a single one
        if #aOpts == 1 and not cur[a] and not lockOpt[a] then
            local test = Copy(cur)
            test[a] = aOpts[1]
            if Try(test) then improved = true end
        end
        return improved
    end

    local function WeaponPass()
        if lockOpt[MAINHAND] and lockOpt[OFFHAND] then return false end
        local improved = false
        local mhOpts = lockOpt[MAINHAND] and { lockOpt[MAINHAND] } or pools[MAINHAND] or {}
        local ohOpts = lockOpt[OFFHAND] and { lockOpt[OFFHAND] } or pools[OFFHAND] or {}
        for _, mh in ipairs(mhOpts) do
            if Is2H(mh) then
                if not lockOpt[OFFHAND] and not (mh == cur[MAINHAND] and not cur[OFFHAND]) then
                    local test = Copy(cur)
                    test[MAINHAND], test[OFFHAND] = mh, nil
                    if not Conflict(test, MAINHAND, mh) and Try(test) then improved = true end
                end
            else
                local choices = { false }
                for _, oh in ipairs(ohOpts) do choices[#choices + 1] = oh end
                for _, oh in ipairs(choices) do
                    oh = oh or nil
                    if not (mh == cur[MAINHAND] and oh == cur[OFFHAND]) and not (lockOpt[OFFHAND] and oh ~= lockOpt[OFFHAND]) then
                        local test = Copy(cur)
                        test[MAINHAND], test[OFFHAND] = mh, oh
                        if not Conflict(test, MAINHAND, mh) and not Conflict(test, OFFHAND, oh) and Try(test) then
                            improved = true
                        end
                    end
                end
            end
        end
        return improved
    end

    -- Every item set with pieces in two slots or more: all its pieces put on at once (the passes above change one
    -- slot at a time, and a set bonus needs several)
    local function SetPass()
        local sets = {}
        for _, slot in ipairs(P.SLOTS) do
            for _, o in ipairs(pools[slot] or {}) do
                if o.set then
                    local s = sets[o.set] or {}
                    sets[o.set] = s
                    if not s[slot] then s[slot] = o end
                end
            end
        end
        local improved = false
        for _, bySlot in pairs(sets) do
            local test, used, n = Copy(cur), {}, 0
            for _, slot in ipairs(P.SLOTS) do
                local o = bySlot[slot]
                if o and not lockOpt[slot] and not used[o.id] then
                    used[o.id] = true
                    test[slot] = o
                    n = n + 1
                end
            end
            if n >= 2 then
                if Is2H(test[MAINHAND]) and not lockOpt[OFFHAND] then test[OFFHAND] = nil end
                local bad = false
                for _, slot in ipairs(P.SLOTS) do
                    if test[slot] and test[slot] ~= cur[slot] and Conflict(test, slot, test[slot]) then bad = true end
                end
                if not bad and Try(test) then improved = true end
            end
        end
        return improved
    end

    for pass = 1, PASSES do
        progress("search", pass, PASSES)
        local a = SinglePass()
        local b = PairPass(FINGER1, FINGER2)
        local c = PairPass(TRINKET1, TRINKET2)
        local d = WeaponPass()
        local e = SetPass()
        if running ~= job then return nil end
        if not (a or b or c or d or e) then break end
    end

    local base = Eval(worn)
    local stats
    if GSI_OptimizationEngine.CalculateStats then
        local setup = {}
        for slot, o in pairs(cur) do setup[slot] = { link = o.link } end
        local ok, s = pcall(GSI_OptimizationEngine.CalculateStats, GSI_OptimizationEngine, setup)
        if ok then stats = s end
    end
    return { setup = cur, score = score, base = base, worn = wornOpt, stats = stats }
end

-- Starts a search, stopping the one under way. gather() runs inside the search and returns the item IDs of every
-- slot (it may call GSI_SetPlanner.Step between slots); locks: { [slot] = itemID }; progress(phase, done, total);
-- done(result) with { setup = { [slot] = option }, score, base, worn = { [slot] = option }, stats }, or nil when the
-- search failed or was stopped.
function P:Start(gather, locks, progress, done)
    local job = {}
    running = job
    local co = coroutine.create(function() return Run(job, gather, locks or {}, progress or function() end) end)
    local function Resume()
        if running ~= job then return end
        sliceStart = clock()
        local ok, result = coroutine.resume(co)
        if not ok then
            running = nil
            if done then done(nil) end
            geterrorhandler()(result)
            return
        end
        if coroutine.status(co) == "dead" then
            if running == job then
                running = nil
                if done then done(result) end
            end
            return
        end
        C_Timer.After(0, Resume)
    end
    Resume()
end
