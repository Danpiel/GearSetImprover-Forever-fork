-- ============================================================
-- GearSetImprover - TooltipCache.lua (WoW Forever)
-- The scores' generation: one number that grows whenever scores made
-- before are no longer valid (gear, talents, weights, sets, item data).
-- ============================================================
-- Tooltip lines themselves are not kept: TooltipHook.lua scores the item
-- against the gear worn and the saved sets each time a tooltip is drawn.
-- What is kept lives with the code that makes it and follows this number:
-- the optimizer's per-item entries (OptimizationEngine.lua) and the gear
-- worn with its score, which CompareEngine.lua also checks against the
-- items actually worn on every comparison.

GSI_TooltipCache = {
    revision = 1,
}

local Cache = GSI_TooltipCache

-- Supports both Cache:Invalidate() and Cache.Invalidate()
function Cache.Invalidate()
    Cache.revision = Cache.revision + 1
end

function Cache.ResetCache()
    Cache.Invalidate()
end

function Cache.GetRevision()
    return Cache.revision
end
