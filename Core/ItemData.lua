-- ============================================================
-- GearSetImprover - ItemData.lua (WoW Forever)
-- One place that knows whether the client has an item's data.
--
-- The client loads item data on demand: an item in the bank, in an Equipment
-- Set or in a catalog list may have none yet. Scoring such an item reads empty
-- stats. A single score just returns nothing and is tried again later (the
-- tooltip, the Recommendations list redraw when the data comes). A sum that
-- includes it (the gear worn, a set, a setup under test) comes out too low,
-- and is never kept: IsReady(link, true) marks the item, and once a marked
-- item's data arrives GSI's caches are reset and open tooltips drawn anew,
-- once for a burst of arrivals. Items asked for by lists (hundreds at a time)
-- reset nothing, so loading a list never makes the whole addon recompute.
-- ============================================================

GSI_ItemData = GSI_ItemData or {}
local D = GSI_ItemData

local GetItemInfo = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo or function() return nil end

local requested = {}   -- itemID -> true: asked the client once
local marked = {}      -- itemID -> true: a sum was made without it; reset the caches when it arrives
local markedCount = 0

local function ItemID(linkOrID)
    if type(linkOrID) == "number" then return linkOrID end
    if type(linkOrID) == "string" then return tonumber(linkOrID:match("item:(%d+)")) end
    return nil
end

-- true when the client has the item's data; else asks for it (once) and returns false. resetOnArrival: a sum
-- (worn gear, set, setup) was made without it, so the caches are reset when it arrives.
function D:IsReady(linkOrID, resetOnArrival)
    if not linkOrID then return false end
    if GetItemInfo(linkOrID) then return true end
    local id = ItemID(linkOrID)
    if not id then return false end
    if not requested[id] then
        requested[id] = true
        if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
    end
    if resetOnArrival and not marked[id] then
        marked[id] = true
        markedCount = markedCount + 1
    end
    return false
end

-- true while a sum was made without an item that has not arrived: such results are not to be cached
function D:HasPending()
    return markedCount > 0
end

-- Data of a marked item arrived: everything built without it is computed again
local resetQueued = false
local function ResetScores()
    resetQueued = false
    if GSI_OptimizationEngine and GSI_OptimizationEngine.ResetCache then
        pcall(GSI_OptimizationEngine.ResetCache, GSI_OptimizationEngine) -- resets CompareEngine too
    end
    if GSI_TooltipCache and GSI_TooltipCache.Invalidate then pcall(GSI_TooltipCache.Invalidate, GSI_TooltipCache) end
    if GSI_TooltipHook and GSI_TooltipHook.RefreshShownTooltips then
        pcall(GSI_TooltipHook.RefreshShownTooltips, GSI_TooltipHook)
    end
    -- a Best Available scan may have judged the gear without it
    if GSI_UI and GSI_UI.lastScanned and GSI_UI.MarkScanStale then pcall(GSI_UI.MarkScanStale, GSI_UI) end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("GET_ITEM_INFO_RECEIVED")
ev:SetScript("OnEvent", function(_, _, itemID)
    itemID = tonumber(itemID)
    if not itemID then return end
    requested[itemID] = nil
    if not marked[itemID] then return end
    marked[itemID] = nil
    markedCount = math.max(0, markedCount - 1)
    if not resetQueued then
        resetQueued = true
        C_Timer.After(0.5, ResetScores)
    end
end)
