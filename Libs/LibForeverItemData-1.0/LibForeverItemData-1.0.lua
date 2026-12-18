-- ============================================================
-- LibForeverItemData-1.0
-- WoW Forever item sets from Wowhead (wowhead.com/forever): every set with
-- its bonuses. Names and bonus texts in every language of the Forever client
-- (enUS deDE ruRU frFR esES esMX ptBR itIT koKR zhCN zhTW; a text Wowhead has
-- not translated falls back to English); bonuses read into stats (the keys
-- below) where the text allows it. And each item's stats beyond the primary
-- ones and armor, from wowsims/forever (MIT), by item ID: they read the same
-- in any language. Trinkets are in LibForeverTrinketData-1.0.
--
-- Self-contained: needs only LibStub. Data files (Data\*.lua) are generated
-- by tools\forever-data (Node.js) and fill lib.Sets and lib.Items.
--
-- What is loaded: Data\Sets.lua holds the English names and texts; another
-- language's are in Data\Locales\Sets_<locale>.lua, which an addon's TOC loads
-- only on a client of that language ("... [AllowLoadTextLocale ruRU]", see
-- README.md), so a client keeps English and its own language in memory and
-- not all eleven. Data\Catalog.lua holds the catalog as text, and lib.Catalog
-- makes its tables the first time it is read; Data\Enchants.lua keeps what
-- enchantments give as tables (lib.EnchantStats) and the rest as text
-- (lib.Enchants, the same way).
--
-- Stat keys: Strength Agility Stamina Intellect Spirit Armor Defense Dodge
-- Parry Block BlockValue AttackPower RangedAttackPower FeralAttackPower
-- SpellPower HealingPower <School>SpellPower Hit Crit Haste MP5 HP5
-- SpellPenetration AvoidanceReduction <School>Resist ArmorPenetration
-- (percent stats in percent, Hit = 1 is 1%).
--
-- API
--   lib:GetSet(setID)                        -> entry or nil
--   lib:GetSetName(setID [, locale])         -> name in the locale (or English)
--   lib:GetSetBonusStats(setID, pieces)      -> { stat = value } of all bonuses
--                                               active with that many pieces
--   lib:GetSetBonuses(setID)                 -> { { pieces, stats, effects, text }, ... }:
--                                               effects, on a bonus without
--                                               stats, its procs in
--                                               LibForeverTrinketData-1.0's
--                                               effect model (kind = "proc",
--                                               trigger, stats, duration,
--                                               chance or ppm, icd, damage,
--                                               heal, absorb, mana, rage,
--                                               energy, extraAttacks); its
--                                               lib:GetListRates and
--                                               lib:GetListStats average them
--   lib:GetItemStats(itemID)                 -> { stat = value } beyond the
--                                               primary stats and armor, or nil;
--                                               weapon skill as WeaponSkill with
--                                               WeaponSkillType ("SWORD", "FERAL"
--                                               ...); hit and crit with ranged
--                                               weapons only as RangedHit and
--                                               RangedCrit
--   lib:GetText(textTable [, locale])        -> the text in the locale
--   lib.Catalog                              -> the gear that can be had in WoW
--                                               Forever: slot, level, stats and
--                                               sources (layout in Data\Catalog.lua);
--                                               built on first read, nil without
--                                               Data\Catalog.lua
--   lib.EnchantStats[enchantID]              -> { stat = value } an enchantment
--                                               gives (wd: flat weapon damage)
--   lib.Enchants                             -> the enchantments that can be had:
--                                               what they go on, recipes, reagents
--                                               and sources (layout in
--                                               Data\Enchants.lua); built on first
--                                               read like lib.Catalog
--   lib:AddSetTexts(locale, rows)            -> for Data\Locales\Sets_<locale>.lua
--   lib.DATA_DATE, lib.LOCALES
--
-- An entry's texts are { enUS = ..., ruRU = ... }: English and the languages
-- whose files were loaded.
-- ============================================================

local MAJOR, MINOR = "LibForeverItemData-1.0", 3
local lib = LibStub:NewLibrary(MAJOR, MINOR)
if not lib then return end

lib.Sets = lib.Sets or {}
lib.Items = lib.Items or {}
lib.LOCALES = { "enUS", "deDE", "ruRU", "frFR", "esES", "esMX", "ptBR", "itIT", "koKR", "zhCN", "zhTW" }

-- lib.Catalog and lib.Enchants: their data files leave them as text in lib.<name>Source; the first
-- read of lib.<name> turns it into tables and drops the text. An addon that never reads them pays for
-- the text only (about a tenth of the tables). A build the client cuts short (its time limit for
-- scripts in combat) keeps the text, so the next read builds it; text that is not Lua is dropped.
local BUILT_ON_READ = { Catalog = "CatalogSource", Enchants = "EnchantsSource" }
setmetatable(lib, { __index = function(self, key)
    local sourceKey = BUILT_ON_READ[key]
    if not sourceKey then return nil end
    local source = rawget(self, sourceKey)
    if type(source) ~= "string" or not loadstring then return nil end
    local chunk = loadstring(source, "=LibForeverItemData-1.0 " .. key)
    if not chunk then
        rawset(self, sourceKey, nil)
        return nil
    end
    local ok, data = pcall(chunk)
    if not ok or type(data) ~= "table" then return nil end
    rawset(self, sourceKey, nil)
    rawset(self, key, data)
    return data
end })

local function ClientLocale()
    local l = (GetLocale and GetLocale()) or "enUS"
    if l == "enGB" then return "enUS" end
    return l
end

-- A language with no text of its own takes its neighbour's, then English
local FALLBACK = { esMX = "esES", ptPT = "ptBR" }

function lib:GetText(t, locale)
    if type(t) ~= "table" then return t end
    locale = locale or ClientLocale()
    return t[locale] or (FALLBACK[locale] and t[FALLBACK[locale]]) or t.enUS
end

-- A language's names and bonus texts (Data\Locales\Sets_<locale>.lua, after Data\Sets.lua):
-- rows[setID] = { name, the bonus texts in the order of the set's bonuses }, false where the language
-- has no text of its own.
function lib:AddSetTexts(locale, rows)
    if type(locale) ~= "string" or type(rows) ~= "table" then return end
    for setID, row in pairs(rows) do
        local set = self.Sets[setID]
        if set then
            if row[1] then
                set.name = set.name or {}
                set.name[locale] = row[1]
            end
            for i = 2, #row do
                local bonus = set.bonuses and set.bonuses[i - 1]
                if bonus and row[i] then
                    bonus.text = bonus.text or {}
                    bonus.text[locale] = row[i]
                end
            end
        end
    end
end

-- ------------------------------------------------------------
-- Items
-- ------------------------------------------------------------
function lib:GetItemStats(itemID)
    return self.Items[tonumber(itemID) or 0]
end

-- ------------------------------------------------------------
-- Sets
-- ------------------------------------------------------------
function lib:GetSet(setID)
    return self.Sets[tonumber(setID) or 0]
end

function lib:GetSetName(setID, locale)
    local s = self:GetSet(setID)
    return s and self:GetText(s.name, locale) or nil
end

function lib:GetSetBonuses(setID)
    local s = self:GetSet(setID)
    return s and s.bonuses or nil
end

local function AddStats(into, stats, factor)
    if not stats then return into end
    factor = factor or 1
    for k, v in pairs(stats) do
        if type(v) == "number" then into[k] = (into[k] or 0) + v * factor end
    end
    return into
end
lib.AddStats = AddStats

function lib:GetSetBonusStats(setID, pieces)
    local out = {}
    local s = self:GetSet(setID)
    if not (s and s.bonuses) then return out end
    pieces = tonumber(pieces) or 0
    for _, b in ipairs(s.bonuses) do
        if b.pieces <= pieces then AddStats(out, b.stats) end
    end
    return out
end
