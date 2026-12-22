-- ============================================================
-- GearSetImprover - ScoreColor.lua (WoW Forever)
-- How high a whole set's score is, as an item quality: poor (gray) to
-- legendary (orange).
-- ============================================================
-- A score is a sum of stats by the spec's own weights, so the same number is
-- a hunter's best rare set and a healing druid's greens. It is measured by
-- what the spec can get (Weights/ScoreScale.lua): purple starts where its
-- best set of rare items ends, blue halfway to it from the best set of
-- uncommon ones, green at 60% of that one and white at 30%, which is where
-- the level 40s and the level 20s stand; orange is the last quarter of the
-- way from the best rare set to the best of all. cr.danpiel.net colours the
-- scores by the same rule (simbot's internal/gsi/scale.go): change both.
--
-- The scale is without enchantments: while they count ("Ignore item enchants"
-- off) the colour is of the score the set has without them, so turning the
-- setting makes no set look rarer. A spec scored with the player's own
-- weights has no scale and no colour.

GSI_ScoreColor = {}

local C = GSI_ScoreColor

-- The client's quality colours, for one that does not have the table yet
local COLORS = {
    [0] = { 0.62, 0.62, 0.62 }, [1] = { 1, 1, 1 }, [2] = { 0.12, 1, 0 },
    [3] = { 0, 0.44, 0.87 }, [4] = { 0.64, 0.21, 0.93 }, [5] = { 1, 0.5, 0 },
}

-- The spec's scale in a mode: its best set of uncommon items, of rare ones, of everything; nil without one
function C:GetScale(class, specIndex, mode)
    local scale = GSI_ScoreScale and class and specIndex
        and GSI_ScoreScale[class .. ":" .. specIndex .. ":" .. tostring(mode)]
    if not scale then return nil end
    local SW = GSI_StatWeights
    local key = class .. "-" .. specIndex
    if SW and SW._LookupCustomWeights and SW:_LookupCustomWeights(key .. ":" .. mode, key, mode) then return nil end
    return scale
end

-- The quality (0 to 5) a score has on a scale
function C:Quality(score, scale)
    local uncommon, rare, best = scale[1], scale[2], scale[3]
    if score >= rare + 0.75 * (best - rare) then return 5 end
    if score >= rare then return 4 end
    if score >= (uncommon + rare) / 2 then return 3 end
    if score >= 0.6 * uncommon then return 2 end
    if score >= 0.3 * uncommon then return 1 end
    return 0
end

local function WithoutEnchants(setup)
    local out = {}
    for slot, item in pairs(setup) do
        local link = type(item.link) == "string" and item.link:gsub("(item:%d+:)%d+", "%1", 1) or item.link
        out[slot] = { link = link, slot = item.slot, source = item.source }
    end
    return out
end

-- The quality of a setup with this score, and the scale it is measured by; nil without a scale. specIndex and mode:
-- those it was scored for (default the player's active ones); who: the character it was scored for in the player's
-- place (GSI_OptimizationEngine:EvaluateFor), nil for the player.
function C:OfSetup(setup, score, specIndex, mode, who)
    local SW, OE = GSI_StatWeights, GSI_OptimizationEngine
    if type(score) ~= "number" then return nil end
    local class = who and who.class or GSI_ClassicData:GetPlayerClass()
    specIndex = specIndex or SW:GetActiveSpecIndex()
    mode = SW:ResolveActiveMode(class, specIndex, mode)
    local scale = self:GetScale(class, specIndex, mode)
    if not scale then return nil end
    if GSI_EnchantBonus and GSI_EnchantBonus:Counted() then
        local bare = WithoutEnchants(setup)
        if who then
            score = OE:EvaluateFor(who, bare, specIndex, mode)
        else
            score = OE:EvaluateSetup(bare, specIndex, mode)
        end
    end
    return self:Quality(score, scale), scale
end

-- A quality's colour: r, g, b; white without one
function C:RGB(quality)
    if not quality then return 1, 1, 1 end
    local c = _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[quality]
    if type(c) == "table" and c.r and c.g and c.b then return c.r, c.g, c.b end
    return unpack(COLORS[quality])
end

-- text with its first colour code (the score's, in the translated lines) made the quality's; as it is without one
function C:Paint(text, quality)
    if not quality then return text end
    local r, g, b = self:RGB(quality)
    local code = string.format("|cff%02x%02x%02x", math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5),
        math.floor(b * 255 + 0.5))
    return (text:gsub("|c%x%x%x%x%x%x%x%x", code, 1))
end
