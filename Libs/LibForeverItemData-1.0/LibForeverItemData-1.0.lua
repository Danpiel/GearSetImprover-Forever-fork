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
--   lib:GetSetBonuses(setID)                 -> { { pieces, stats, text }, ... }
--   lib:GetItemStats(itemID)                 -> { stat = value } beyond the
--                                               primary stats and armor, or nil;
--                                               Feral Combat skill as WeaponSkill
--                                               with WeaponSkillType = "FERAL"
--   lib:GetText(textTable [, locale])        -> the text in the locale
--   lib.Catalog                              -> the gear that can be had in WoW
--                                               Forever: slot, level, stats and
--                                               sources (layout in Data\Catalog.lua)
--   lib:GetBiSList(guide, slot)              -> a spec's pre-raid Best in Slot list
--                                               for a slot, best first, from
--                                               wowtbc.gg (Data\BiS.lua):
--                                               { { itemID, tier [, pct] }, ... }
--                                               guide "warrior/fury", "druid/feral-dps"
--                                               ...; slot head neck shoulders back
--                                               chest wrists hands waist legs feet
--                                               finger trinket mainhand offhand ranged
--   lib:GetBiSRank(guide, slot, itemID)      -> position, tier (1 BiS, 2 Great,
--                                               3 Good, 4 the rest), pct (value
--                                               against the BiS), src ("wowtbc"),
--                                               simmed, or nil
--   lib.DATA_DATE, lib.LOCALES
--
-- An entry's texts are { enUS = ..., deDE = ..., ruRU = ..., frFR = ... }.
-- ============================================================

local MAJOR, MINOR = "LibForeverItemData-1.0", 1
local lib = LibStub:NewLibrary(MAJOR, MINOR)
if not lib then return end

lib.Sets = lib.Sets or {}
lib.Items = lib.Items or {}
lib.LOCALES = { "enUS", "deDE", "ruRU", "frFR", "esES", "esMX", "ptBR", "itIT", "koKR", "zhCN", "zhTW" }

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

-- ------------------------------------------------------------
-- Best in Slot lists (Data\BiS.lua)
-- ------------------------------------------------------------
-- A spec's list for a slot, best first: { { itemID, tier [, pct] }, ... }
function lib:GetBiSList(guide, slot)
    local g = self.BiS and self.BiS[guide]
    return g and g[slot] or nil
end

-- Where the spec's list puts an item in a slot: position (1 = best), tier
-- (1 BiS, 2 Great, 3 Good, 4 the rest), its value against the BiS in percent
-- (nil for the BiS picks), where the list comes from ("wowtbc") and whether
-- that site simmed it (false for its healer lists); nil when the list does
-- not have the item
function lib:GetBiSRank(guide, slot, itemID)
    local g = self.BiS and self.BiS[guide]
    local list = g and g[slot]
    if not list then return nil end
    self._bisIndex = self._bisIndex or {}
    local key = guide .. ":" .. slot
    local index = self._bisIndex[key]
    if not index then
        index = {}
        for pos, e in ipairs(list) do
            if not index[e[1]] then index[e[1]] = pos end
        end
        self._bisIndex[key] = index
    end
    local pos = index[tonumber(itemID) or 0]
    if not pos then return nil end
    local e = list[pos]
    return pos, e[2], e[3], g.src, g.simmed
end
