-- ============================================================
-- GearSetImprover - EnchantAdvisor.lua (WoW Forever)
-- The enchantments that fit the gear worn, best first by the spec's weights,
-- and what they cost by their reagents. The enchantments, what each goes on,
-- its reagents and where it is learnt: LibForeverItemData's Data/Enchants.lua
-- (generated from wowsims/forever and LibForeverProfessions). Prices: the
-- auction house as Auctionator last scanned it, where Auctionator is loaded,
-- and what vendors ask for the reagents they sell. With prices there are two
-- picks for an item: the best one, and a cheaper one that keeps at least half
-- of its gain.
-- ============================================================

GSI_EnchantAdvisor = {}
local A = GSI_EnchantAdvisor

local GetItemInfo = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo or function() return nil end
local GetItemInfoInstant = (C_Item and C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant or function() return nil end

local CALLER = "GearSetImprover" -- the add-on name Auctionator's API asks for

-- The slots an enchantment can go on, in the character window's order
A.SLOTS = { 1, 2, 3, 15, 5, 9, 10, 7, 8, 16, 17, 18 }

-- wowsims ItemType of an equip location
local TYPE_OF = {
    INVTYPE_HEAD = 1, INVTYPE_NECK = 2, INVTYPE_SHOULDER = 3, INVTYPE_CLOAK = 4, INVTYPE_CHEST = 5,
    INVTYPE_ROBE = 5, INVTYPE_WRIST = 6, INVTYPE_HAND = 7, INVTYPE_WAIST = 8, INVTYPE_LEGS = 9, INVTYPE_FEET = 10,
    INVTYPE_WEAPON = 13, INVTYPE_WEAPONMAINHAND = 13, INVTYPE_WEAPONOFFHAND = 13, INVTYPE_2HWEAPON = 13,
    INVTYPE_SHIELD = 13, INVTYPE_HOLDABLE = 13, INVTYPE_RANGED = 14, INVTYPE_RANGEDRIGHT = 14,
}
-- Weapon subclasses (item class 2): a staff; the ranged weapons a scope goes on (bow, gun, crossbow)
local STAFF = 10
local SCOPED = { [2] = true, [3] = true, [18] = true }

-- The enchantments (LibForeverItemData's Data/Enchants.lua). Text until first read, so only the enchantment picks
-- call this: the first call makes the tables.
local function Data()
    local lib = LibStub and LibStub("LibForeverItemData-1.0", true)
    return lib and lib.Enchants
end

function A:HasData()
    return Data() ~= nil
end

-- The data's names of creatures, zones, quests and factions, for the source lines (the catalog's layout)
function A:Names()
    return Data()
end

-- Whether an enchantment goes on an item: its kinds of item, and the weapons, shields and off-hand items its
-- enchant type allows (sub: the weapon subclass)
local function Fits(x, loc, sub)
    local t = TYPE_OF[loc]
    if not t then return false end
    local ok = false
    for _, v in ipairs(x.t) do
        if v == t then ok = true; break end
    end
    if not ok then return false end
    local et = x.et or 0
    if t == 13 then
        if loc == "INVTYPE_SHIELD" then return et == 2 end
        if loc == "INVTYPE_HOLDABLE" then return et == 5 end
        if et == 1 then return loc == "INVTYPE_2HWEAPON" end
        if et == 4 then return sub == STAFF end
        return et == 0
    end
    if t == 14 then return SCOPED[sub or -1] or false end
    return true
end

local function ClassOK(x, classID)
    if not x.c then return true end
    for _, c in ipairs(x.c) do
        if c == classID then return true end
    end
    return false
end

-- An enchantment an item puts on asks a level of the player (the client's number where it has the item, else the
-- data's)
local function LevelOK(x, level)
    if not x.item then return true end
    local req = select(5, GetItemInfo(x.item))
    if type(req) ~= "number" or req <= 0 then req = x.lv or 0 end
    return req <= level
end

-- An armor kit asks an item level of what it goes on ("Only usable on items level 45 and above")
local function ItemLevelOK(x, link)
    if not x.il then return true end
    local ilvl = select(4, GetItemInfo(link))
    return type(ilvl) ~= "number" or ilvl >= x.il
end

-- Whether an enchantment comes from a raid WoW Forever has not opened: listed (Options' all), never a pick
function A:IsLater(x)
    return (x.ph or 1) > 1
end

-- The enchantments that fit the item worn in a slot, best first: { { x = entry, score, gain }, ... }; the score of
-- the enchantment on the item now, its enchant ID (0: none) and the item's link. nil when nothing is worn there or
-- the data is not loaded. all: every one there is, with those the score has nothing for (faster boots, mining) and
-- those of raids that are not open yet; without it only what can be had and adds to the score.
function A:Options(slotID, overrideSpecIndex, overrideMode, all)
    local link = GetInventoryItemLink("player", slotID)
    local data = Data()
    local EB = GSI_EnchantBonus
    if not (link and data and EB) then return nil end
    local _, _, _, loc, _, classID, sub = GetItemInfoInstant(link)
    if not loc then return nil end
    local current = EB:GetEnchantIDFromLink(link) or 0
    local now = current > 0 and EB:ScoreEnchant(current, link, overrideSpecIndex, overrideMode) or 0
    local _, _, myClass = UnitClass("player")
    local level = UnitLevel("player") or 60
    -- one option an enchant ID: the same enchantment from several recipes (Forever added its own for some) is the
    -- one easiest to learn, from a trainer before a formula someone has seen somewhere
    local out, seen = {}, {}
    for _, x in ipairs(data.list) do
        if (all or not self:IsLater(x)) and Fits(x, loc, classID == 2 and sub or nil) and ClassOK(x, myClass)
            and LevelOK(x, level) and ItemLevelOK(x, link) then
            local o = seen[x.e]
            if not o then
                local score = EB:ScoreEnchant(x.e, link, overrideSpecIndex, overrideMode)
                o = { x = x, score = score, gain = score - now }
                seen[x.e] = o
                if all or score > 0 then out[#out + 1] = o end
            elseif (x.tr ~= nil and o.x.tr == nil) or (o.x.tr == nil and x.src ~= nil and o.x.src == nil) then
                o.x = x
            end
        end
    end
    -- equal scores keep one order: the enchantment on the item first, then the effect ID
    table.sort(out, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        if (a.x.e == current) ~= (b.x.e == current) then return a.x.e == current end
        return a.x.e < b.x.e
    end)
    return out, now, current, link
end

-- ------------------------------------------------------------
-- Temporary enchantments of a weapon
-- ------------------------------------------------------------

-- The weapon slots a temporary enchantment goes on, and its kinds: a stone or oil (6) and a firestone, spellstone,
-- scroll of imbue or poison (13), one of each on a weapon
A.TEMP_SLOTS = { 16, 17 }
A.TEMP_KINDS = { 6, 13 }

-- The inventory type number of an equip location, for the temporary enchantments' wl lists
local INVTYPE_NUMBER = {
    INVTYPE_WEAPON = 13, INVTYPE_SHIELD = 14, INVTYPE_RANGED = 15, INVTYPE_2HWEAPON = 17,
    INVTYPE_WEAPONMAINHAND = 21, INVTYPE_WEAPONOFFHAND = 22, INVTYPE_HOLDABLE = 23, INVTYPE_THROWN = 25,
    INVTYPE_RANGEDRIGHT = 26,
}

local function Listed(list, v)
    if not list then return true end
    for _, x in ipairs(list) do
        if x == v then return true end
    end
    return false
end

-- Whether a temporary enchantment takes a weapon: its weapon subclasses (ws) and inventory types (wl), none: any
local function TempFits(x, loc, classID, sub)
    if classID ~= 2 then return false end
    return Listed(x.ws, sub) and Listed(x.wl, INVTYPE_NUMBER[loc] or -1)
end

-- The temporary enchantment on the weapon in a slot (16, 17) now, by the client: its enchant ID, 0 for none
function A:CurrentTemp(slotID)
    if type(GetWeaponEnchantInfo) ~= "function" then return 0 end
    local ok, hasMain, _, _, mainID, hasOff, _, _, offID = pcall(GetWeaponEnchantInfo)
    if not ok then return 0 end
    if slotID == 16 then return hasMain and tonumber(mainID) or 0 end
    return hasOff and tonumber(offID) or 0
end

-- The temporary enchantments of a kind (A.TEMP_KINDS) that the weapon worn in a slot takes, best first, as Options
-- gives the permanent ones; the one of the kind on it now counts as what the others are measured against. Each is
-- scored for the hand it goes on: a rogue's poisons are simmed on each hand apart (Instant Poison is the main hand's
-- best, Deadly Poison the off hand's). nil when no weapon is worn there or the data is not loaded. all: with those
-- the score has nothing for, as in Options.
function A:TempOptions(slotID, kind, overrideSpecIndex, overrideMode, all)
    local link = GetInventoryItemLink("player", slotID)
    local data = Data()
    local EB = GSI_EnchantBonus
    if not (link and data and data.temp and EB) then return nil end
    local _, _, _, loc, _, classID, sub = GetItemInfoInstant(link)
    if not loc then return nil end
    local _, _, myClass = UnitClass("player")
    local level = UnitLevel("player") or 60
    local current, now, nowEntry = self:CurrentTemp(slotID), 0, nil
    local out = {}
    for _, x in ipairs(data.temp) do
        if x.ty == kind and TempFits(x, loc, classID, sub) and ClassOK(x, myClass) and LevelOK(x, level) then
            local score = EB:ScoreEnchant(x.e, link, overrideSpecIndex, overrideMode, slotID)
            if x.e == current then now, nowEntry = score, x end
            if all or score > 0 then out[#out + 1] = { x = x, score = score } end
        end
    end
    for _, o in ipairs(out) do o.gain = o.score - now end
    table.sort(out, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        if (a.x.e == current) ~= (b.x.e == current) then return a.x.e == current end
        return a.x.item < b.x.item
    end)
    return out, now, nowEntry, link
end

-- The entry of an enchant ID that fits a slot's item (for the name of the enchantment on it now), or any entry of it
function A:Entry(enchantID, slotID)
    local data = Data()
    if not (data and enchantID and enchantID > 0) then return nil end
    local link = slotID and GetInventoryItemLink("player", slotID)
    local loc, sub
    if link then
        local _, _, _, l, _, classID, s = GetItemInfoInstant(link)
        loc, sub = l, classID == 2 and s or nil
    end
    local any
    for _, x in ipairs(data.list) do
        if x.e == enchantID then
            if not loc or Fits(x, loc, sub) then return x end
            any = any or x
        end
    end
    return any
end

-- An enchantment's name in the client's language: its enchanting spell's or its item's, else the English one
function A:Name(x)
    if x.sp and C_Spell and C_Spell.GetSpellName then
        local ok, n = pcall(C_Spell.GetSpellName, x.sp)
        if ok and type(n) == "string" and n ~= "" then return n end
    end
    if x.item then
        local n = GetItemInfo(x.item)
        if n then return n end
    end
    return x.n
end

function A:Icon(x)
    if x.item then
        local icon = select(5, GetItemInfoInstant(x.item))
        if icon then return icon end
    end
    if x.sp and C_Spell and C_Spell.GetSpellTexture then
        local ok, icon = pcall(C_Spell.GetSpellTexture, x.sp)
        if ok and icon then return icon end
    end
    return "Interface\\Icons\\Trade_Engraving"
end

-- ------------------------------------------------------------
-- Prices
-- ------------------------------------------------------------

local function Auctionator()
    local api = _G.Auctionator and _G.Auctionator.API and _G.Auctionator.API.v1
    if api and type(api.GetAuctionPriceByItemID) == "function" then return api end
    return nil
end

function A:HasAuctionPrices()
    return Auctionator() ~= nil
end

-- What one of an item costs, in copper, and where that comes from ("ah": Auctionator's last scan, "vendor"): the
-- lower of the two where both are known; nil where neither is
function A:UnitPrice(itemID)
    local api = Auctionator()
    local ah
    if api then
        local ok, p = pcall(api.GetAuctionPriceByItemID, CALLER, itemID)
        if ok and type(p) == "number" and p > 0 then ah = p end
    end
    local data = Data()
    local vendor = data and data.vendor[itemID]
    if not vendor and api and type(api.GetVendorPriceByItemID) == "function" then
        local ok, p = pcall(api.GetVendorPriceByItemID, CALLER, itemID)
        if ok and type(p) == "number" and p > 0 then vendor = p end
    end
    if ah and (not vendor or ah < vendor) then return ah, "ah" end
    if vendor then return vendor, "vendor" end
    return nil
end

-- What an enchantment takes: { total = copper, complete = every part priced, parts = { { id, count, unit, from } } }.
-- One an item puts on costs the item where the auction house has it (item = true, no parts), else what makes it.
-- nil where neither the item nor any reagent is known.
function A:Cost(x)
    if x.item then
        local p, from = self:UnitPrice(x.item)
        if p then return { total = p, complete = true, parts = {}, item = true, from = from } end
    end
    local r = x.r
    if not r then return nil end
    local total, complete, parts = 0, true, {}
    for i = 1, #r - 1, 2 do
        local id, n = r[i], r[i + 1]
        local unit, from = self:UnitPrice(id)
        parts[#parts + 1] = { id = id, count = n, unit = unit, from = from }
        if unit then total = total + unit * n else complete = false end
    end
    return { total = total, complete = complete, parts = parts }
end

-- ------------------------------------------------------------
-- The best pick and the cheaper one
-- ------------------------------------------------------------

A.MIN_GAIN = 0.05      -- a gain below this is none
local MIN_SHARE = 0.5  -- the part of the best one's gain a cheaper pick has to keep
local MIN_WORTH = 0.05 -- how much more of the price than of the gain a cheaper pick has to save

-- What an option (Options) costs, looked up once
function A:OptionCost(o)
    if o.cost == nil then o.cost = self:Cost(o.x) or false end
    return o.cost or nil
end

-- The picks for an item out of its options: the best one (of those that score the same the cheapest, where that is
-- known), and the cheaper one: of the options with at least half of the best one's gain, the one with the largest
-- share of that gain less its share of the best one's price. One with two thirds of the gain for a tenth of the
-- price wins over one with nine tenths of the gain for half of it; Crusader for 15 gold stays, where Fiery Weapon
-- would save 13 of them for two thirds of the gain. nil for the cheaper one where no option saves enough for what it
-- gives up, and where the best one has no price. Where only some of the best one's reagents are priced it costs at
-- least those: an option has to be cheaper than them, with every part of its own priced.
function A:Picks(opts)
    local best = opts and opts[1]
    if not best or best.gain <= self.MIN_GAIN then return best, nil end
    local cost = self:OptionCost(best)
    for i = 2, #opts do
        local o = opts[i]
        if opts[1].score - o.score > 0.001 then break end
        local c = self:OptionCost(o)
        if c and c.complete and not (cost and cost.complete and cost.total <= c.total) then best, cost = o, c end
    end
    local price = cost and cost.total or 0
    if price <= 0 then return best, nil end
    local cheaper, worth = nil, MIN_WORTH
    for _, o in ipairs(opts) do
        if o ~= best and o.gain > self.MIN_GAIN and o.gain >= best.gain * MIN_SHARE then
            local c = self:OptionCost(o)
            if c and c.complete and c.total < price then
                local v = o.gain / best.gain - c.total / price
                if v > worth then cheaper, worth = o, v end
            end
        end
    end
    return best, cheaper
end

-- Asks the client for the items an enchantment names (its item, the reagents), for their names in the tooltip
function A:RequestItems(x)
    if not (C_Item and C_Item.RequestLoadItemDataByID) then return end
    if x.item then pcall(C_Item.RequestLoadItemDataByID, x.item) end
    local r = x.r or {}
    for i = 1, #r - 1, 2 do pcall(C_Item.RequestLoadItemDataByID, r[i]) end
end
