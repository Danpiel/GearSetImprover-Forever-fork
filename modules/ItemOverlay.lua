-- ============================================================
-- GearSetImprover - ItemOverlay.lua (WoW Forever)
-- The GSI rating on item icons: an arrow, a number or both over the icon of
-- gear that is better (or worse) than what you wear, in the bags, the bank,
-- at a merchant, in the loot window and in Baganator.
--
-- Every element has its settings (GearSetImproverDB.overlay, OPTIONS
-- below), shown on their own page of the game's Options > AddOns >
-- GearSetImprover and of the EllesmereUI panel (EllesmereUI.lua); the
-- tooltip lines have an on/off switch there too (tooltipScores).
-- ============================================================

local L = GSI_L

GSI_ItemOverlay = GSI_ItemOverlay or {}
local M = GSI_ItemOverlay

local ARROW_TINTED = "Interface\\AddOns\\GearSetImprover\\Textures\\OverlayArrow.png"
local ARROW_UP = "Interface\\AddOns\\GearSetImprover\\Textures\\UpgradeArrow.tga"
local ARROW_DOWN = "Interface\\AddOns\\GearSetImprover\\Textures\\DowngradeArrow.tga"

local GetItemLinkInBag = (C_Container and C_Container.GetContainerItemLink) or _G.GetContainerItemLink

-- ------------------------------------------------------------
-- Settings
-- ------------------------------------------------------------

M.COLORS = {
    green  = { 0.15, 1.00, 0.15 },
    gold   = { 1.00, 0.82, 0.00 },
    blue   = { 0.30, 0.65, 1.00 },
    cyan   = { 0.20, 0.95, 0.95 },
    purple = { 0.78, 0.45, 1.00 },
    white  = { 1.00, 1.00, 1.00 },
    orange = { 1.00, 0.55, 0.10 },
    red    = { 1.00, 0.22, 0.22 },
}
local COLOR_ORDER = { "green", "gold", "blue", "cyan", "purple", "white", "orange", "red" }
local COLOR_LABELS = {
    green = L["Green"], gold = L["Gold"], blue = L["Blue"], cyan = L["Cyan"],
    purple = L["Purple"], white = L["White"], orange = L["Orange"], red = L["Red"],
}

local ANCHOR_ORDER = { "TOPLEFT", "TOP", "TOPRIGHT", "LEFT", "CENTER", "RIGHT", "BOTTOMLEFT", "BOTTOM", "BOTTOMRIGHT" }
local ANCHOR_LABELS = {
    TOPLEFT = L["Top left"], TOP = L["Top"], TOPRIGHT = L["Top right"],
    LEFT = L["Left"], CENTER = L["Center"], RIGHT = L["Right"],
    BOTTOMLEFT = L["Bottom left"], BOTTOM = L["Bottom"], BOTTOMRIGHT = L["Bottom right"],
}

-- Each setting once, for both settings pages. type: toggle / select / slider.
-- Labels are English keys of L[]; select values are { value, label }.
M.OPTIONS = {
    { header = L["RATING IN TOOLTIPS"] },
    { key = "tooltipScores", root = true, type = "toggle", default = true,
      label = L["Show GSI scores in item tooltips"],
      tip = L["The score lines of your specs under each item's tooltip, as before."] },

    { header = L["RATING ON ITEM ICONS"] },
    { key = "enabled", type = "toggle", default = true,
      label = L["Show the rating on item icons"],
      tip = L["Over the icon of gear that is better than what you wear: an arrow, a number or both."] },
    { key = "style", type = "select", default = "arrow", label = L["Show as"],
      values = { { "arrow", L["Arrow"] }, { "number", L["Number"] }, { "both", L["Arrow and number"] } } },
    { key = "value", type = "select", default = "delta", label = L["Number shows"],
      values = { { "delta", L["Difference to what you wear"] }, { "percent", L["Difference in percent"] }, { "score", L["The item's own score"] } } },
    -- 0 by default: at low levels whole items score a point or two, so any fixed step hid most upgrades
    { key = "minDelta", type = "slider", default = 0, min = 0, max = 20, step = 0.5,
      label = L["Only from a difference of (GSI Score)"],
      tip = L["Smaller differences show nothing."] },
    { key = "showDowngrades", type = "toggle", default = false,
      label = L["Mark worse gear too"],
      tip = L["A downward arrow or a negative number on gear worse than what you wear."] },
    { key = "arrowTiers", type = "toggle", default = true,
      label = L["More arrows for bigger differences"],
      tip = L["One, two or three arrows by the difference in percent of what you wear. Gear for an empty slot gets three."] },
    { key = "tier2", type = "slider", default = 5, min = 1, max = 50, step = 1,
      label = L["Two arrows from (%)"] },
    { key = "tier3", type = "slider", default = 15, min = 1, max = 100, step = 1,
      label = L["Three arrows from (%)"] },

    { header = L["LOOK"], preview = true }, -- the EllesmereUI page shows the sample icons here
    { key = "arrowStyle", type = "select", default = "classic", label = L["Arrow"],
      values = { { "classic", L["Green and red"] }, { "tinted", L["In the colours below"] } } },
    { key = "upColor", type = "select", default = "green", label = L["Colour of better gear"], colors = true },
    { key = "downColor", type = "select", default = "red", label = L["Colour of worse gear"], colors = true },
    { key = "arrowSize", type = "slider", default = 16, min = 8, max = 32, step = 1, label = L["Arrow size"] },
    { key = "fontSize", type = "slider", default = 12, min = 8, max = 22, step = 1, label = L["Number size"] },
    { key = "anchor", type = "select", default = "TOPLEFT", label = L["Position on the icon"], anchors = true },
    { key = "offsetX", type = "slider", default = 0, min = -20, max = 20, step = 1, label = L["Shift right"] },
    { key = "offsetY", type = "slider", default = 0, min = -20, max = 20, step = 1, label = L["Shift up"] },

    { header = L["WHERE"] },
    { key = "bags", type = "toggle", default = true, label = L["Bags"] },
    { key = "bank", type = "toggle", default = true, label = L["Bank"] },
    { key = "merchant", type = "toggle", default = true, label = L["Merchant"] },
    { key = "loot", type = "toggle", default = true, label = L["Loot window"] },
    { key = "quest", type = "toggle", default = true, label = L["Quest rewards"],
      tip = L["The rewards of a quest at its giver, in the quest log and on the map."] },
    { key = "euiBags", type = "toggle", default = true, label = L["EllesmereUI Bags"],
      tip = L["The bags, reagent bag and bank of EllesmereUI, in grid and list view."] },
    { key = "baganator", type = "toggle", default = true, label = L["Baganator"],
      tip = L["Baganator places the mark itself (its corner settings); size and colours come from here."] },
}

local function OptionValues(opt)
    if opt.colors then
        local v = {}
        for _, c in ipairs(COLOR_ORDER) do v[#v + 1] = { c, COLOR_LABELS[c] } end
        return v
    elseif opt.anchors then
        local v = {}
        for _, a in ipairs(ANCHOR_ORDER) do v[#v + 1] = { a, ANCHOR_LABELS[a] } end
        return v
    end
    return opt.values
end
M.OptionValues = OptionValues

local function FindOption(key)
    for _, o in ipairs(M.OPTIONS) do if o.key == key then return o end end
end

function M:Get(key)
    local opt = FindOption(key)
    local db = GearSetImproverDB
    local v
    if opt and opt.root then
        v = db and db[key]
    else
        v = db and db.overlay and db.overlay[key]
    end
    if v == nil and opt then v = opt.default end
    return v
end

function M:Set(key, value)
    if not GearSetImproverDB then GearSetImproverDB = {} end
    local opt = FindOption(key)
    if opt and opt.root then
        GearSetImproverDB[key] = value
    else
        GearSetImproverDB.overlay = GearSetImproverDB.overlay or {}
        GearSetImproverDB.overlay[key] = value
    end
    if key == "tooltipScores" then
        if GSI_TooltipHook and GSI_TooltipHook.RefreshShownTooltips then pcall(GSI_TooltipHook.RefreshShownTooltips, GSI_TooltipHook) end
    end
    self:ApplyLook()
    self:Repaint()
    self:UpdatePreviews()
end

-- Back to the defaults
function M:Reset()
    if GearSetImproverDB then
        GearSetImproverDB.overlay = nil
        GearSetImproverDB.tooltipScores = nil
    end
    self:ApplyLook()
    self:Repaint()
    self:UpdatePreviews()
end

-- ------------------------------------------------------------
-- Ratings
-- ------------------------------------------------------------

-- Ratings are worked out in the background: a rating is a full comparison with the gear worn, and the bags
-- hold a hundred items or more; after a gear or spec change all of them at once would stall a frame. Rate
-- returns what is known and queues the rest; the worker rates for at most WORK_MS per frame and repaints the
-- marks it has made known.
local cache = {}          -- link -> { delta, base, score }, or false: not comparable (or no data yet)
local queue, queued = {}, {}
local WORK_MS = 3

local worker = CreateFrame("Frame")
worker:Hide()

-- The weights ratings use: those of the GSI set worn (its spec and mode), else the ones picked in GSI
-- (false). Looked up once per cache: gear, spec and weight changes clear it.
local rateWeights = nil

local function RateWeights()
    if rateWeights == nil then
        rateWeights = false
        if GSI_UI and GSI_UI.GetWornSetWeights then
            local ok, spec, mode = pcall(GSI_UI.GetWornSetWeights, GSI_UI)
            if ok and spec then rateWeights = { spec = spec, mode = mode } end
        end
    end
    return rateWeights
end

local function Compute(link)
    if GSI_CompareEngine and GSI_CompareEngine.Compare then
        local w = RateWeights()
        local ok, _, base, score, delta = pcall(GSI_CompareEngine.Compare, GSI_CompareEngine, link, nil, nil,
            w and w.spec or nil, w and w.mode or nil)
        if ok and type(delta) == "number" then
            return { delta = delta, base = base or 0, score = score or 0 }
        end
    end
    return false
end

worker:SetScript("OnUpdate", function(self)
    local start, done = debugprofilestop(), false
    while #queue > 0 and debugprofilestop() - start < WORK_MS do
        local link = table.remove(queue)
        queued[link] = nil
        cache[link] = Compute(link)
        done = true
    end
    if #queue == 0 then self:Hide() end
    if done then M:Refresh() end
end)

function M:ClearCache()
    wipe(cache)
    wipe(queue)
    wipe(queued)
    rateWeights = nil
    self:Refresh()
end

-- A set saved anew can make another set the one worn: the ratings are made again when its weights differ
local function RecheckWornSet()
    local old = rateWeights
    if old == nil then return end -- nothing rated since the last clear
    rateWeights = nil
    local new = RateWeights()
    if not old and not new then return end
    if old and new and old.spec == new.spec and old.mode == new.mode then return end
    M:ClearCache()
end

-- { delta, base, score } of an item against what you wear, false when none, nil while it waits its turn
local function Rate(link)
    local c = cache[link]
    if c ~= nil then return c end
    if not queued[link] then
        queued[link] = true
        queue[#queue + 1] = link
        worker:Show()
    end
    return nil
end

-- How many arrows a difference earns: 1, 2 or 3 by its size in percent of what you wear (tier2 / tier3);
-- filling an empty slot earns 3. With arrowTiers off, always 1.
local function Tier(r)
    if not M:Get("arrowTiers") then return 1 end
    if not r.base or r.base <= 0 then return 3 end
    local pct = math.abs(r.delta) / r.base * 100
    local t2 = tonumber(M:Get("tier2")) or 5
    local t3 = math.max(tonumber(M:Get("tier3")) or 15, t2)
    if pct >= t3 then return 3 elseif pct >= t2 then return 2 end
    return 1
end

-- The mark for a rating: "up", "down" or nil, the number's text and the number of arrows
local function Mark(r)
    if not r then return nil end
    local minDelta = tonumber(M:Get("minDelta")) or 0
    local dir
    -- An empty slot filled is an upgrade whatever the threshold
    if r.delta > 0 and (r.delta >= minDelta or (r.base or 0) <= 0) then
        dir = "up"
    elseif M:Get("showDowngrades") and r.delta <= -minDelta and r.delta < 0 then
        dir = "down"
    end
    if not dir then return nil end
    local what, text = M:Get("value"), nil
    if what == "percent" then
        if r.base and r.base > 0 then
            text = string.format("%+d%%", math.floor(r.delta / r.base * 100 + (r.delta >= 0 and 0.5 or -0.5)))
        else
            text = string.format("%+.0f", r.delta)
        end
    elseif what == "score" then
        text = (r.score >= 100) and string.format("%.0f", r.score) or string.format("%.1f", r.score)
    else
        local a = math.abs(r.delta)
        text = (a >= 10) and string.format("%+.0f", r.delta) or string.format("%+.1f", r.delta)
    end
    return dir, text, Tier(r)
end
M.Mark = Mark

-- ------------------------------------------------------------
-- The mark on a button
-- ------------------------------------------------------------

local function ColorOf(key)
    return M.COLORS[M:Get(key)] or M.COLORS.green
end

local MAX_ARROWS = 3
local ARROW_STEP = 0.6 -- each further arrow sits this part of the arrow size beside the one before

-- The arrows of a mark: o.arrow and two more beside it, toward the icon's middle (leftward when the mark
-- sits on the right). Works on any mark frame, Baganator's corners included.
local function LayArrows(o, size, leftward)
    o.arrows = o.arrows or { o.arrow }
    o.leftward = leftward and true or false
    o.arrow:SetSize(size, size)
    for i = 2, MAX_ARROWS do
        local a = o.arrows[i]
        if not a then
            a = o:CreateTexture(nil, "OVERLAY", nil, math.min(7, 4 + i - 1))
            a:Hide()
            o.arrows[i] = a
        end
        a:SetSize(size, size)
        a:ClearAllPoints()
        local step = math.floor(size * ARROW_STEP + 0.5)
        a:SetPoint("CENTER", o.arrows[i - 1], "CENTER", leftward and -step or step, 0)
    end
end

-- In "both", the number goes beside the last arrow shown
local function PlaceText(o, last)
    o.text:ClearAllPoints()
    if o.leftward then
        o.text:SetPoint("RIGHT", last, "LEFT", 1, 0)
    else
        o.text:SetPoint("LEFT", last, "RIGHT", -1, 0)
    end
end

local function LookOverlay(o)
    local style = M:Get("style")
    local size = tonumber(M:Get("arrowSize")) or 16
    local fontSize = tonumber(M:Get("fontSize")) or 12
    local anchor = M:Get("anchor") or "TOPLEFT"
    local x, y = tonumber(M:Get("offsetX")) or 0, tonumber(M:Get("offsetY")) or 0
    o.text:SetFont((GSI_UI and GSI_UI.FONT_PATH) or STANDARD_TEXT_FONT, fontSize, "OUTLINE")
    o.arrow:ClearAllPoints()
    -- inside the icon, 2 px from its edge
    local ix = (anchor:find("LEFT") and 2) or (anchor:find("RIGHT") and -2) or 0
    local iy = (anchor:find("TOP") and -2) or (anchor:find("BOTTOM") and 2) or 0
    o.arrow:SetPoint(anchor, o, anchor, ix + x, iy + y)
    LayArrows(o, size, anchor:find("RIGHT") ~= nil)
    if style == "both" then
        PlaceText(o, o.arrow)
    else
        o.text:ClearAllPoints()
        o.text:SetPoint(anchor, o, anchor, ix + x, iy + y)
    end
    o.styleShown = style
end

local function GetOverlay(button)
    local o = button.GSIRatingOverlay
    if o then return o end
    o = CreateFrame("Frame", nil, button)
    o:SetAllPoints(button.icon or button.Icon or button)
    o:SetFrameLevel((button:GetFrameLevel() or 1) + 6)
    o.arrow = o:CreateTexture(nil, "OVERLAY", nil, 4)
    o.text = o:CreateFontString(nil, "OVERLAY")
    o.text:SetShadowOffset(1, -1)
    o.text:SetShadowColor(0, 0, 0, 1)
    LookOverlay(o)
    o:Hide()
    button.GSIRatingOverlay = o
    M.overlays = M.overlays or {}
    M.overlays[#M.overlays + 1] = o
    return o
end

-- Draws dir ("up"/"down"/nil), text and tier (1-3 arrows) on an overlay frame
local function Paint(o, dir, text, tier)
    if not dir then o:Hide(); return end
    if not o.arrows then LayArrows(o, o.arrow:GetWidth() > 0 and o.arrow:GetWidth() or 16, false) end
    local style = M:Get("style")
    local col = ColorOf(dir == "up" and "upColor" or "downColor")
    local n = (style ~= "number") and math.max(1, math.min(MAX_ARROWS, tier or 1)) or 0
    local tinted = M:Get("arrowStyle") == "tinted"
    for i, a in ipairs(o.arrows) do
        if i <= n then
            if tinted then
                a:SetTexture(ARROW_TINTED)
                a:SetVertexColor(col[1], col[2], col[3])
                if dir == "up" then a:SetTexCoord(0, 1, 0, 1) else a:SetTexCoord(0, 1, 1, 0) end
            else
                a:SetTexture(dir == "up" and ARROW_UP or ARROW_DOWN)
                a:SetVertexColor(1, 1, 1)
                a:SetTexCoord(0, 1, 0, 1)
            end
            a:Show()
        else
            a:Hide()
        end
    end
    if style == "both" and n > 0 then PlaceText(o, o.arrows[n]) end
    if style ~= "arrow" and text then
        o.text:SetText(text)
        o.text:SetTextColor(col[1], col[2], col[3])
        o.text:Show()
    else
        o.text:Hide()
    end
    o:Show()
end
M.Paint = Paint

local function ShowFor(button, link)
    if not button then return end
    if not link or GearSetImproverDB and GearSetImproverDB.enabled == false or not M:Get("enabled") then
        if button.GSIRatingOverlay then button.GSIRatingOverlay:Hide() end
        return
    end
    local dir, text, tier = Mark(Rate(link))
    if not dir and not button.GSIRatingOverlay then return end
    Paint(GetOverlay(button), dir, text, tier)
end

local function HideOn(button)
    if button and button.GSIRatingOverlay then button.GSIRatingOverlay:Hide() end
end

-- New look (size, position, font) on every mark made so far
function M:ApplyLook()
    for _, o in ipairs(self.overlays or {}) do LookOverlay(o) end
    if self.baganatorRefresh then pcall(self.baganatorRefresh) end
end

-- ------------------------------------------------------------
-- Where: bags, bank, merchant, loot
-- ------------------------------------------------------------

local function EachContainerButton(frame, fn)
    if frame.EnumerateValidItems then
        for _, b in frame:EnumerateValidItems() do fn(b) end
    elseif frame.Items then
        for _, b in ipairs(frame.Items) do fn(b) end
    else
        local name = frame:GetName()
        for j = 1, (MAX_CONTAINER_ITEMS or 36) do
            local b = name and _G[name .. "Item" .. j]
            if b then fn(b) end
        end
    end
end

local function ButtonBagSlot(b)
    local bag = (b.GetBagID and b:GetBagID()) or (b.GetParent and b:GetParent() and b:GetParent():GetID())
    local slot = b.GetID and b:GetID()
    return bag, slot
end

local function RefreshBags()
    local on = M:Get("bags")
    local function Each(f)
        if f and f:IsShown() then
            EachContainerButton(f, function(b)
                if not on or not b:IsShown() then HideOn(b); return end
                local bag, slot = ButtonBagSlot(b)
                -- the bank's own slots and the bags placed in the bank
                local lastBag = NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4
                local bankBag = bag and (bag == (BANK_CONTAINER or -1) or bag > lastBag)
                if bankBag and not M:Get("bank") then HideOn(b); return end
                ShowFor(b, bag and slot and GetItemLinkInBag(bag, slot))
            end)
        end
    end
    for i = 1, (NUM_CONTAINER_FRAMES or 13) do Each(_G["ContainerFrame" .. i]) end
    Each(_G.ContainerFrameCombinedBags)
end

local function RefreshBank()
    if not (BankFrame and BankFrame:IsShown()) then return end
    local on = M:Get("bank")
    for i = 1, (NUM_BANKGENERIC_SLOTS or 24) do
        local b = _G["BankFrameItem" .. i]
        if b then
            if on then ShowFor(b, GetItemLinkInBag(BANK_CONTAINER or -1, b:GetID())) else HideOn(b) end
        end
    end
end

local function RefreshMerchant()
    if not (MerchantFrame and MerchantFrame:IsShown()) then return end
    local perPage = MERCHANT_ITEMS_PER_PAGE or 10
    local buyback = MerchantFrame.selectedTab == 2
    local on = M:Get("merchant") and not buyback
    for i = 1, perPage do
        local b = _G["MerchantItem" .. i .. "ItemButton"]
        if b then
            local index = ((MerchantFrame.page or 1) - 1) * perPage + i
            if on and b:IsShown() then ShowFor(b, GetMerchantItemLink(index)) else HideOn(b) end
        end
    end
end

local function RefreshLoot()
    if not (LootFrame and LootFrame:IsShown()) then return end
    local on = M:Get("loot")
    -- Older loot window: LootButton1..4
    for i = 1, (LOOTFRAME_NUMBUTTONS or 4) do
        local b = _G["LootButton" .. i]
        if b then
            if on and b:IsShown() and b.slot then ShowFor(b, GetLootSlotLink(b.slot)) else HideOn(b) end
        end
    end
    -- Newer loot window: a ScrollBox of elements
    local sb = LootFrame.ScrollBox
    if sb and sb.ForEachFrame then
        pcall(sb.ForEachFrame, sb, function(frame)
            local slot = (frame.GetSlotIndex and frame:GetSlotIndex()) or frame.slotIndex
            local btn = frame.Item or frame
            if on and slot then ShowFor(btn, GetLootSlotLink(slot)) else HideOn(btn) end
        end)
    end
end

-- Quest rewards (QuestInfo_Display fills them): QuestInfoRewardsFrame at the quest giver and in the quest log,
-- MapQuestInfoRewardsFrame in the map's quest details. Buttons are rewardsFrame.RewardButtons, with type
-- "choice" or "reward", objectType "item" and the reward's index as ID.
local function RefreshQuest()
    local on = M:Get("quest")
    local shown = QuestInfoFrame and QuestInfoFrame.rewardsFrame
    for _, f in ipairs({ _G.QuestInfoRewardsFrame, _G.MapQuestInfoRewardsFrame }) do
        if f and type(f.RewardButtons) == "table" then
            local visible = f:IsVisible()
            -- the map's details always show a logged quest; the shared frame does when QuestInfo says so
            local fromLog = (f == _G.MapQuestInfoRewardsFrame)
                or (f == shown and QuestInfoFrame.questLog and true or false)
            for _, b in pairs(f.RewardButtons) do
                if on and visible and b:IsShown() and (b.objectType == nil or b.objectType == "item")
                    and (b.type == "choice" or b.type == "reward") then
                    local GetLink = fromLog and GetQuestLogItemLink or GetQuestItemLink
                    ShowFor(b, GetLink and GetLink(b.type, b:GetID()))
                else
                    HideOn(b)
                end
            end
        end
    end
end

local refreshQueued = false
local RefreshEUIMarks -- below
function M:RefreshNow()
    refreshQueued = false
    for _, fn in ipairs({ RefreshBags, RefreshBank, RefreshMerchant, RefreshLoot, RefreshQuest, RefreshEUIMarks }) do
        local ok, err = pcall(fn)
        if not ok and GSI_Logger and GSI_Logger.Log then pcall(GSI_Logger.Log, GSI_Logger, "ItemOverlay: " .. tostring(err)) end
    end
    if self.baganatorRefresh then pcall(self.baganatorRefresh) end
end

-- Coalesces the many bag and merchant updates, and the worker's progress, into one pass (marks are painted
-- from known ratings only: a pass never rates anything itself)
function M:Refresh()
    if refreshQueued then return end
    refreshQueued = true
    C_Timer.After(0.1, function() M:RefreshNow() end)
end

-- ------------------------------------------------------------
-- EllesmereUI Bags: its overlay painter API (EUI_Bags.RegisterItemOverlayIcon)
-- runs for every slot of the bags, the reagent bag and the bank, grid and
-- List view alike. State stays off its secure buttons: our marks live in
-- our own table and are parented to btn._textOverlay, which covers the icon.
-- ------------------------------------------------------------

local euiMarks = setmetatable({}, { __mode = "k" })
-- What EllesmereUI last painted on each of its buttons ({ link, bag }): our marks are repainted from it when
-- ratings come in, without asking EllesmereUI to render its windows again
local euiSlots = setmetatable({}, { __mode = "k" })

local function IsBankBag(bag)
    local lastBag = NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4
    return bag and (bag == (BANK_CONTAINER or -1) or bag > lastBag)
end

local PaintEUI -- below

local function EUIPaint(btn, data)
    if not btn then return end
    local s = euiSlots[btn]
    if not s then s = {}; euiSlots[btn] = s end
    s.link, s.bag = data and data.itemLink, data and data.bag
    PaintEUI(btn, s.link, s.bag)
end

RefreshEUIMarks = function()
    for btn, s in pairs(euiSlots) do
        if btn:IsVisible() then PaintEUI(btn, s.link, s.bag) end
    end
end

PaintEUI = function(btn, link, bag)
    local host = btn._textOverlay
    if not host then return end
    local o = euiMarks[btn]
    local on = link and M:Get("enabled") and M:Get("euiBags")
        and not (GearSetImproverDB and GearSetImproverDB.enabled == false)
    if on and IsBankBag(bag) and not M:Get("bank") then on = false end
    local dir, text, tier
    if on then dir, text, tier = Mark(Rate(link)) end
    if not dir then
        if o then o:Hide() end
        return
    end
    if not o then
        o = CreateFrame("Frame", nil, host)
        o:SetAllPoints(host)
        o:SetFrameLevel(host:GetFrameLevel() + 2)
        o.arrow = o:CreateTexture(nil, "OVERLAY", nil, 4)
        o.text = o:CreateFontString(nil, "OVERLAY")
        o.text:SetShadowOffset(1, -1)
        o.text:SetShadowColor(0, 0, 0, 1)
        LookOverlay(o)
        euiMarks[btn] = o
        M.overlays = M.overlays or {}
        M.overlays[#M.overlays + 1] = o
    end
    Paint(o, dir, text, tier)
end

local function RegisterEllesmereBags()
    if M.euiDone or not (EUI_Bags and EUI_Bags.RegisterItemOverlayIcon) then return end
    M.euiDone = true
    EUI_Bags.RegisterItemOverlayIcon("GearSetImprover", EUIPaint)
end

-- Repaints EllesmereUI's open bag and bank windows (after a change of the
-- ratings, not on bag updates: it repaints those itself)
local function RepaintEllesmereBags()
    if not M.euiDone then return end
    if EUI_Bags and EUI_Bags.IsVisible and EUI_Bags:IsVisible() and EUI_Bags.RefreshInventory then EUI_Bags:RefreshInventory() end
    if EUI_BagsReagent and EUI_BagsReagent.IsVisible and EUI_BagsReagent:IsVisible() and EUI_BagsReagent.RefreshInventory then EUI_BagsReagent:RefreshInventory() end
    local bank = _G.EUI_BankFrame
    if bank and bank.RefreshBank then bank:RefreshBank() end
end

-- After the ratings changed (settings, gear, spec, weights): every window
-- that paints its own slots repaints
function M:Repaint()
    self:Refresh()
    if self.repaintQueued then return end
    self.repaintQueued = true
    C_Timer.After(0.1, function()
        M.repaintQueued = false
        pcall(RepaintEllesmereBags)
        if M.baganatorRefresh then pcall(M.baganatorRefresh) end
    end)
end

-- ------------------------------------------------------------
-- Baganator: a corner widget (Baganator positions it)
-- ------------------------------------------------------------

local function RegisterBaganator()
    local api = Baganator and Baganator.API
    if not (api and api.RegisterCornerWidget) or M.baganatorDone then return end
    M.baganatorDone = true
    pcall(api.RegisterCornerWidget, "GearSetImprover", "gearsetimprover_rating",
        function(corner, details)
            if not M:Get("baganator") or not M:Get("enabled") then return false end
            local link = details and details.itemLink
            if not link then return false end
            local r = Rate(link)
            if r == nil then return nil end -- still being rated: Baganator asks again later
            local dir, text, tier = Mark(r)
            if not dir then return false end
            Paint(corner, dir, text, tier)
            return true
        end,
        function(itemButton)
            local o = CreateFrame("Frame", nil, itemButton)
            o:SetSize(20, 16)
            o.arrow = o:CreateTexture(nil, "OVERLAY")
            o.arrow:SetPoint("LEFT")
            o.text = o:CreateFontString(nil, "OVERLAY")
            o.text:SetShadowOffset(1, -1)
            o.text:SetShadowColor(0, 0, 0, 1)
            local function Look()
                local size = tonumber(M:Get("arrowSize")) or 16
                LayArrows(o, size, false)
                o.text:SetFont((GSI_UI and GSI_UI.FONT_PATH) or STANDARD_TEXT_FONT, tonumber(M:Get("fontSize")) or 12, "OUTLINE")
                if M:Get("style") == "both" then
                    PlaceText(o, o.arrow) -- Paint moves it beside the last arrow shown
                else
                    o.text:ClearAllPoints()
                    o.text:SetPoint("LEFT")
                end
                o:SetSize(size + 2 * math.floor(size * ARROW_STEP + 0.5) + 24, math.max(size, 14))
            end
            Look()
            o.Look = Look
            M.baganatorCorners = M.baganatorCorners or {}
            M.baganatorCorners[#M.baganatorCorners + 1] = o
            return o
        end,
        { corner = "top_left", priority = 1 })
    M.baganatorRefresh = function()
        for _, o in ipairs(M.baganatorCorners or {}) do if o.Look then o.Look() end end
        if api.RequestItemButtonsRefresh then api.RequestItemButtonsRefresh() end
    end
end

-- ------------------------------------------------------------
-- Hooks and events
-- ------------------------------------------------------------

local function HookFrames()
    local function Hook(f)
        if not f or f.GSIRatingHooked then return end
        f.GSIRatingHooked = true
        f:HookScript("OnShow", function() M:Refresh() end)
        if f.UpdateItems then hooksecurefunc(f, "UpdateItems", function() M:Refresh() end) end
    end
    for i = 1, (NUM_CONTAINER_FRAMES or 13) do Hook(_G["ContainerFrame" .. i]) end
    Hook(_G.ContainerFrameCombinedBags)
    Hook(_G.BankFrame)
    Hook(_G.MerchantFrame)
    Hook(_G.LootFrame)
    -- Global functions and score caches: hooked once
    if M.globalHooked then return end
    M.globalHooked = true
    if _G.ContainerFrame_Update then hooksecurefunc("ContainerFrame_Update", function() M:Refresh() end) end
    if _G.MerchantFrame_UpdateMerchantInfo then hooksecurefunc("MerchantFrame_UpdateMerchantInfo", function() M:Refresh() end) end
    if _G.MerchantFrame_UpdateBuybackInfo then hooksecurefunc("MerchantFrame_UpdateBuybackInfo", function() M:Refresh() end) end
    if _G.LootFrame_Update then hooksecurefunc("LootFrame_Update", function() M:Refresh() end) end
    if _G.QuestInfo_Display then hooksecurefunc("QuestInfo_Display", function() M:Refresh() end) end
    -- Scores change with weights, specs and gear: the ratings follow
    do
        if GSI_ItemScore and GSI_ItemScore.ResetCache then hooksecurefunc(GSI_ItemScore, "ResetCache", function() M:ClearCache() end) end
        if GSI_CompareEngine and GSI_CompareEngine.ResetCache then hooksecurefunc(GSI_CompareEngine, "ResetCache", function() M:ClearCache() end) end
    end
end

-- Item data comes in dozens at a time: once per burst, ratings that failed for want of it are tried again
local retryQueued = false
local function RetryUnrated()
    retryQueued = false
    for link, v in pairs(cache) do
        if v == false then cache[link] = nil end
    end
    M:Refresh()
end

function M:Initialize()
    if self.initialized then return end
    self.initialized = true
    HookFrames()
    RegisterBaganator()
    RegisterEllesmereBags()
    -- Gear, talent and weight changes reach the ratings through the score resets (ClearCache hooks above),
    -- which GearSetImprover.lua runs once per burst after the weights are updated
    if GSI_ItemScore and GSI_ItemScore.ResetScores then
        hooksecurefunc(GSI_ItemScore, "ResetScores", function() M:ClearCache() end)
    end
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "BAG_UPDATE_DELAYED", "PLAYERBANKSLOTS_CHANGED", "MERCHANT_SHOW", "MERCHANT_UPDATE",
                         "LOOT_OPENED", "BANKFRAME_OPENED", "GET_ITEM_INFO_RECEIVED", "ADDON_LOADED", "PLAYER_LEVEL_UP",
                         "QUEST_DETAIL", "QUEST_COMPLETE", "EQUIPMENT_SETS_CHANGED" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    ev:SetScript("OnEvent", function(_, e, arg1)
        if e == "EQUIPMENT_SETS_CHANGED" then
            RecheckWornSet()
            return
        end
        if e == "ADDON_LOADED" then
            if arg1 == "Baganator" then RegisterBaganator() end
            if arg1 == "EllesmereUIBags" then RegisterEllesmereBags() end
            HookFrames()
            return
        end
        if e == "PLAYER_LEVEL_UP" then
            M:ClearCache()
            return
        end
        if e == "GET_ITEM_INFO_RECEIVED" then
            if not retryQueued then
                retryQueued = true
                C_Timer.After(0.3, RetryUnrated)
            end
            return
        end
        M:Refresh()
    end)
    self:RegisterOptionsPanel()
end

-- ------------------------------------------------------------
-- Settings page in the game's Options > AddOns > GearSetImprover
-- ------------------------------------------------------------

local function Skin(fn, ...) if GSI_UI and GSI_UI[fn] then pcall(GSI_UI[fn], GSI_UI, ...) end end
local function Font(fs, style) if GSI_UI and GSI_UI.ApplyFont then GSI_UI:ApplyFont(fs, style) else fs:SetFontObject(GameFontHighlight) end end

local function LabelFor(opt, value)
    for _, v in ipairs(OptionValues(opt) or {}) do
        if v[1] == value then return v[2] end
    end
    return tostring(value)
end

-- Sample icons with the current look: upgrades worth one, two and three arrows, and a downgrade
local function BuildPreview(parent)
    local p = CreateFrame("Frame", nil, parent)
    p:SetSize(190, 46)
    local function Icon(x, texture)
        local b = CreateFrame("Frame", nil, p)
        b:SetSize(37, 37)
        b:SetPoint("LEFT", x, 0)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetAllPoints()
        b.icon:SetTexture(texture)
        return b
    end
    local icons = {
        Icon(0, "Interface\\Icons\\INV_Boots_05"),
        Icon(48, "Interface\\Icons\\INV_Chest_Plate06"),
        Icon(96, "Interface\\Icons\\INV_Sword_04"),
        Icon(144, "Interface\\Icons\\INV_Helmet_03"),
    }
    function p:Update()
        local on = M:Get("enabled")
        -- differences picked from the current steps, so the samples show 1, 2 and 3 arrows
        local t2 = tonumber(M:Get("tier2")) or 5
        local t3 = math.max(tonumber(M:Get("tier3")) or 15, t2)
        local base = 150
        local samples = {
            { delta = base * math.max(t2 / 2, 0.5) / 100 },
            { delta = base * (t2 + t3) / 200 },
            { delta = base * (t3 + 5) / 100 },
            { delta = -base * math.max(t2 / 2, 0.5) / 100 },
        }
        for i, s in ipairs(samples) do
            s.base, s.score = base, base + s.delta
            local dir, text, tier = Mark(s)
            local o = GetOverlay(icons[i])
            LookOverlay(o)
            Paint(o, on and dir or nil, text, tier)
        end
    end
    return p
end

-- Sample icons live on the game's settings page and on the EllesmereUI page (rebuilt each time it opens)
local previews = setmetatable({}, { __mode = "k" })
function M:AddPreview(p) previews[p] = true end
function M:UpdatePreviews()
    for p in pairs(previews) do
        if p.Update then pcall(p.Update, p) end
    end
end

function M:RegisterOptionsPanel()
    if self.optionsPanel then return end
    local panel = CreateFrame("Frame", "GSI_RatingOptionsPanel", UIParent)
    panel.name = L["Rating display"]
    panel.parent = "GearSetImprover"
    self.optionsPanel = panel

    local scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 10, -10)
    scroll:SetPoint("BOTTOMRIGHT", -26, 10)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(560, 900)
    scroll:SetScrollChild(content)

    local title = content:CreateFontString(nil, "ARTWORK")
    title:SetPoint("TOPLEFT", 16, -16)
    Font(title, "TITLE")
    title:SetText(L["Rating display"])

    local sub = content:CreateFontString(nil, "ARTWORK")
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    sub:SetPoint("RIGHT", content, "RIGHT", -16, 0)
    sub:SetJustifyH("LEFT")
    Font(sub, "SMALL")
    sub:SetText(L["How GSI shows whether an item is better than what you wear: numbers in tooltips, arrows or numbers on item icons. The sample icons show the current look."])

    local preview = BuildPreview(content)
    preview:SetPoint("TOPLEFT", sub, "BOTTOMLEFT", 0, -8)
    self:AddPreview(preview)

    local refreshers = {}
    local last = preview
    local function Place(f, gap)
        f:SetPoint("TOPLEFT", last, "BOTTOMLEFT", 0, gap or -6)
        last = f
    end

    for _, opt in ipairs(self.OPTIONS) do
        if opt.header then
            local h = content:CreateFontString(nil, "OVERLAY")
            Font(h, "CARD_TITLE")
            h:SetText(opt.header)
            Place(h, -16)
        elseif opt.type == "toggle" then
            local cb = CreateFrame("CheckButton", nil, content, "UICheckButtonTemplate")
            Skin("SkinCheckbox", cb)
            cb.label = cb:CreateFontString(nil, "OVERLAY")
            Font(cb.label, "BODY")
            cb.label:SetPoint("LEFT", cb, "RIGHT", 4, 0)
            cb.label:SetText(opt.label)
            cb:SetScript("OnClick", function(s) M:Set(opt.key, s:GetChecked() and true or false) end)
            if opt.tip then
                cb:SetScript("OnEnter", function(s)
                    GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
                    GameTooltip:AddLine(opt.label, 1, 1, 1)
                    GameTooltip:AddLine(opt.tip, 0.9, 0.9, 0.9, true)
                    GameTooltip:Show()
                end)
                cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
            end
            refreshers[#refreshers + 1] = function() cb:SetChecked(M:Get(opt.key) and true or false) end
            Place(cb, -2)
        elseif opt.type == "select" then
            -- A button that steps through the choices: left click forward, right click back
            local row = CreateFrame("Frame", nil, content)
            row:SetSize(520, 26)
            local lbl = row:CreateFontString(nil, "OVERLAY")
            Font(lbl, "BODY")
            lbl:SetPoint("LEFT", 4, 0)
            lbl:SetText(opt.label)
            local btn = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
            btn:SetSize(220, 22)
            btn:SetPoint("LEFT", row, "LEFT", 250, 0)
            btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
            local swatch = btn:CreateTexture(nil, "OVERLAY")
            swatch:SetSize(12, 12)
            swatch:SetPoint("LEFT", 8, 0)
            swatch:SetColorTexture(1, 1, 1)
            local function Show()
                local v = M:Get(opt.key)
                btn:SetText(LabelFor(opt, v))
                Skin("SkinButton", btn, btn:GetText(), "SECONDARY")
                local c = opt.colors and M.COLORS[v]
                if c then swatch:SetColorTexture(c[1], c[2], c[3]); swatch:Show() else swatch:Hide() end
            end
            btn:SetScript("OnClick", function(_, mouse)
                local values = OptionValues(opt)
                local cur = M:Get(opt.key)
                local i = 1
                for n, v in ipairs(values) do if v[1] == cur then i = n end end
                i = (mouse == "RightButton") and (i - 2) % #values + 1 or i % #values + 1
                M:Set(opt.key, values[i][1])
                Show()
            end)
            btn:SetScript("OnEnter", function(s)
                GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
                GameTooltip:AddLine(opt.label, 1, 1, 1)
                GameTooltip:AddLine(L["Left click: next, right click: back."], 0.9, 0.9, 0.9, true)
                GameTooltip:Show()
            end)
            btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
            refreshers[#refreshers + 1] = Show
            Place(row, -4)
        elseif opt.type == "slider" then
            local row = CreateFrame("Frame", nil, content)
            row:SetSize(520, 30)
            local lbl = row:CreateFontString(nil, "OVERLAY")
            Font(lbl, "BODY")
            lbl:SetPoint("LEFT", 4, 0)
            -- A plain slider in GSI's look, as on the main settings page
            local bg = CreateFrame("Frame", nil, row, BackdropTemplateMixin and "BackdropTemplate" or nil)
            bg:SetPoint("LEFT", row, "LEFT", 250, 0)
            local s = CreateFrame("Slider", nil, row)
            s:SetPoint("LEFT", row, "LEFT", 250, 0)
            if GSI_UI and GSI_UI.SkinSlider then
                GSI_UI:SkinSlider(s, bg, 220, 8)
            else
                s:SetSize(220, 18)
                s:SetOrientation("HORIZONTAL")
                s:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
            end
            s:EnableMouse(true)
            s:SetMinMaxValues(opt.min, opt.max)
            s:SetValueStep(opt.step)
            if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
            s:EnableMouseWheel(true)
            s:SetScript("OnMouseWheel", function(selfS, delta)
                selfS:SetValue(math.max(opt.min, math.min(opt.max, selfS:GetValue() + delta * opt.step)))
            end)
            local function Label(v)
                lbl:SetText(string.format("%s: |cffffffff%s|r", opt.label, (opt.step < 1) and string.format("%.1f", v) or string.format("%d", v)))
            end
            s:SetScript("OnValueChanged", function(_, v, user)
                v = math.floor(v / opt.step + 0.5) * opt.step
                Label(v)
                if user ~= false and s.ready then M:Set(opt.key, v) end
            end)
            refreshers[#refreshers + 1] = function()
                s.ready = false
                local v = tonumber(M:Get(opt.key)) or opt.default
                s:SetValue(v)
                Label(v)
                s.ready = true
            end
            Place(row, -4)
        end
    end

    local reset = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
    reset:SetSize(180, 24)
    reset:SetText(L["Reset to defaults"])
    Skin("SkinButton", reset, reset:GetText(), "SECONDARY")
    reset:SetScript("OnClick", function()
        M:Reset()
        for _, r in ipairs(refreshers) do r() end
    end)
    Place(reset, -16)

    panel:SetScript("OnShow", function()
        for _, r in ipairs(refreshers) do pcall(r) end
        preview:Update()
        C_Timer.After(0, function()
            local top = content:GetTop()
            local bottom = reset:GetBottom()
            if top and bottom then content:SetHeight(top - bottom + 30) end
        end)
    end)

    local parentCategory = GSI_UI and GSI_UI.blizzardCategory
    if Settings and Settings.RegisterCanvasLayoutSubcategory and parentCategory then
        local sub = Settings.RegisterCanvasLayoutSubcategory(parentCategory, panel, panel.name)
        self.optionsCategory = sub
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
    end
end

-- Opens the settings page (/gsi rating)
function M:OpenOptions()
    if GSI_EllesmereUI and GSI_EllesmereUI.IsRegistered and GSI_EllesmereUI:IsRegistered() and GSI_EllesmereUI.Open then
        if GSI_EllesmereUI:Open("General", L["Rating display"]) then return end
    end
    if Settings and Settings.OpenToCategory and self.optionsCategory then
        Settings.OpenToCategory(self.optionsCategory.GetID and self.optionsCategory:GetID() or self.optionsCategory)
    elseif InterfaceOptionsFrame_OpenToCategory and self.optionsPanel then
        InterfaceOptionsFrame_OpenToCategory(self.optionsPanel)
    end
end

-- ------------------------------------------------------------
-- The same settings on an EllesmereUI page (EllesmereUI.lua calls this)
-- ------------------------------------------------------------

function M:BuildEllesmerePage(W, parent, y)
    local _, h
    for _, opt in ipairs(self.OPTIONS) do
        if opt.header then
            _, h = W:SectionHeader(parent, opt.header, y); y = y - h
            if opt.preview then
                -- The sample icons, so a change of look shows at once without an upgrade in the bags
                local p = BuildPreview(parent)
                p:SetPoint("TOPLEFT", parent, "TOPLEFT", (EllesmereUI and EllesmereUI.CONTENT_PAD) or 40, y - 4)
                self:AddPreview(p)
                p:Update()
                y = y - p:GetHeight() - 8
            end
        elseif opt.type == "toggle" then
            _, h = W:Toggle(parent, opt.label, y,
                function() return M:Get(opt.key) and true or false end,
                function(v) M:Set(opt.key, v and true or false) end,
                opt.tip and opt.tip or nil); y = y - h
        elseif opt.type == "select" then
            local values, order = { _noLoc = true }, {}
            for _, v in ipairs(OptionValues(opt)) do
                values[v[1]] = v[2]
                order[#order + 1] = v[1]
            end
            _, h = W:Dropdown(parent, opt.label, y, values,
                function() return M:Get(opt.key) end,
                function(v) M:Set(opt.key, v) end, order); y = y - h
        elseif opt.type == "slider" then
            _, h = W:Slider(parent, opt.label, y, opt.min, opt.max, opt.step,
                function() return tonumber(M:Get(opt.key)) or opt.default end,
                function(v) M:Set(opt.key, math.floor(v / opt.step + 0.5) * opt.step) end,
                opt.tip and opt.tip or nil); y = y - h
        end
    end
    _, h = W:Button(parent, L["Reset to defaults"], y, function() M:Reset() end); y = y - h
    return y
end
