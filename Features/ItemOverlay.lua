-- ============================================================
-- GearSetImprover - ItemOverlay.lua (WoW Forever)
-- The GSI rating on item icons: a glow around the icon, chevrons or arrows,
-- and a number if the player wants one, on gear that is better (or worse)
-- than what you wear, in the bags, the bank, at a merchant, in the loot
-- window and in Baganator. Upgrades come in three sizes by their difference
-- in percent; each size has its own colour and a stronger mark.
--
-- Every element has its settings (GearSetImproverDB.overlay, OPTIONS
-- below), shown on the Rating display page of the window's Settings tab
-- (UI_Tab_Settings.lua); the tooltip lines have an on/off switch there too
-- (tooltipScores).
-- ============================================================

local L = GSI_L

GSI_ItemOverlay = GSI_ItemOverlay or {}
local M = GSI_ItemOverlay

local ARROW_TINTED = "Interface\\AddOns\\GearSetImprover\\Textures\\OverlayArrow.png"
local ARROW_UP = "Interface\\AddOns\\GearSetImprover\\Textures\\UpgradeArrow.tga"
local ARROW_DOWN = "Interface\\AddOns\\GearSetImprover\\Textures\\DowngradeArrow.tga"
-- White on black, tinted with SetVertexColor: a chevron pointing up (64 x 32) and a square ring of light
-- whose inner edge is the icon's edge (128 x 128, the icon's edge 16 px inside each side)
local CHEVRON = "Interface\\AddOns\\GearSetImprover\\Textures\\OverlayChevron.png"
local GLOW = "Interface\\AddOns\\GearSetImprover\\Textures\\OverlayGlow.png"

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

-- Each setting once; the Settings tab builds its Rating display page from this list, in this order.
-- type: toggle / select / slider. Labels are English keys of L[]; select values are { value, label }.
M.OPTIONS = {
    { header = L["RATING IN TOOLTIPS"] },
    { key = "tooltipScores", root = true, type = "toggle", default = true,
      label = L["Show GSI scores in item tooltips"],
      tip = L["The score lines of your specs under each item's tooltip, as before."] },

    { header = L["RATING ON ITEM ICONS"] },
    { key = "enabled", type = "toggle", default = true,
      label = L["Show the rating on item icons"],
      tip = L["On the icon of gear that is better than what you wear: a glow, chevrons or arrows, and a number if you like."] },
    { key = "mark", type = "select", default = "glow", label = L["Mark"],
      values = { { "glow", L["Glow around the icon"] }, { "chevron", L["Chevrons"] }, { "arrow", L["Arrows"] },
                 { "none", L["No mark, the number only"] } } },
    { key = "number", type = "select", default = "none", label = L["Number shows"],
      values = { { "none", L["No number"] }, { "percent", L["Difference in percent"] },
                 { "delta", L["Difference in GSI score"] }, { "score", L["The item's own score"] } } },
    -- 0 by default: at low levels whole items score a point or two, so any fixed step hid most upgrades
    { key = "minDelta", type = "slider", default = 0, min = 0, max = 20, step = 0.5,
      label = L["Only from a difference of (GSI Score)"],
      tip = L["Smaller differences show nothing."] },
    { key = "showDowngrades", type = "toggle", default = false,
      label = L["Mark worse gear too"],
      tip = L["A mark or a negative number on gear worse than what you wear."] },

    { header = L["UPGRADE SIZES"] },
    { key = "arrowTiers", type = "toggle", default = true,
      label = L["Tell small, medium and big upgrades apart"],
      tip = L["By the difference in percent of what you wear: each size its own colour, a stronger glow and more chevrons or arrows. Gear for an empty slot is a big upgrade."] },
    { key = "tier2", type = "slider", default = 5, min = 1, max = 50, step = 1,
      label = L["Medium upgrade from (%)"] },
    { key = "tier3", type = "slider", default = 15, min = 1, max = 100, step = 1,
      label = L["Big upgrade from (%)"] },
    { key = "color1", type = "select", default = "green", label = L["Colour of small upgrades"], colors = true },
    { key = "color2", type = "select", default = "cyan", label = L["Colour of medium upgrades"], colors = true },
    { key = "color3", type = "select", default = "gold", label = L["Colour of big upgrades"], colors = true },
    { key = "downColor", type = "select", default = "red", label = L["Colour of worse gear"], colors = true },
    { key = "glowPulse", type = "toggle", default = true, label = L["Big upgrades pulse"],
      tip = L["The glow of a big upgrade brightens and fades."] },

    { header = L["LOOK"] },
    { key = "arrowStyle", type = "select", default = "classic", label = L["Arrow"],
      values = { { "classic", L["Green and red"] }, { "tinted", L["In the colours above"] } } },
    { key = "arrowSize", type = "slider", default = 16, min = 8, max = 32, step = 1, label = L["Size of chevrons and arrows"] },
    { key = "fontSize", type = "slider", default = 12, min = 8, max = 22, step = 1, label = L["Number size"] },
    -- Not the top left corner: bag addons write the item level there
    { key = "anchor", type = "select", default = "TOPRIGHT", label = L["Place of chevrons and arrows"], anchors = true },
    { key = "numberAnchor", type = "select", default = "BOTTOMRIGHT", label = L["Place of the number"], anchors = true },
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

-- Settings saved before the mark and the number were chosen apart: "style" (arrow, number or both) with
-- "value" (what its number showed), and one colour for every upgrade. A choice the player made stays;
-- settings never changed take the new defaults.
local migrated = false
local function Migrate()
    local o = GearSetImproverDB and GearSetImproverDB.overlay
    if not o then return end
    migrated = true
    if o.style ~= nil then
        if o.mark == nil then o.mark = (o.style == "number") and "none" or "arrow" end
        if o.number == nil then o.number = (o.style == "arrow") and "none" or (o.value or "delta") end
    end
    o.style, o.value = nil, nil
    if o.upColor ~= nil then
        o.color1 = o.color1 or o.upColor
        o.color2 = o.color2 or o.upColor
        o.color3 = o.color3 or o.upColor
        o.upColor = nil
    end
end

function M:Get(key)
    if not migrated then Migrate() end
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

-- The size of a difference: 1 (small), 2 (medium) or 3 (big) by its share of what you wear in percent
-- (tier2 / tier3); filling an empty slot is big. With arrowTiers off, every difference is small.
local function Tier(r)
    if not M:Get("arrowTiers") then return 1 end
    if not r.base or r.base <= 0 then return 3 end
    local pct = math.abs(r.delta) / r.base * 100
    local t2 = tonumber(M:Get("tier2")) or 5
    local t3 = math.max(tonumber(M:Get("tier3")) or 15, t2)
    if pct >= t3 then return 3 elseif pct >= t2 then return 2 end
    return 1
end

-- The number on the icon for a rating, or nil when the player wants none
local function NumberText(r)
    local what = M:Get("number")
    if what == "percent" then
        if r.base and r.base > 0 then
            return string.format("%+d%%", math.floor(r.delta / r.base * 100 + (r.delta >= 0 and 0.5 or -0.5)))
        end
        return string.format("%+.0f", r.delta)
    elseif what == "score" then
        return (r.score >= 100) and string.format("%.0f", r.score) or string.format("%.1f", r.score)
    elseif what == "delta" then
        local a = math.abs(r.delta)
        return (a >= 10) and string.format("%+.0f", r.delta) or string.format("%+.1f", r.delta)
    end
    return nil
end

-- The mark for a rating: "up", "down" or nil, the number's text (nil: no number) and the size, 1 to 3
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
    return dir, NumberText(r), Tier(r)
end
M.Mark = Mark

-- ------------------------------------------------------------
-- The mark on a button
-- ------------------------------------------------------------

local MAX_MARKS = 3
local ARROW_STEP = 0.6    -- each further arrow sits this part of the size beside the one before
local CHEVRON_STEP = 0.42 -- each further chevron sits this part of the size under (or over) the one before
-- The glow reaches this part of the icon's width beyond each edge (OverlayGlow.png: 16 px of 96)
local GLOW_PAD = 16 / 96
-- The glow's strength by the size of an upgrade; worse gear glows like a small upgrade and never pulses
local GLOW_ALPHA = { 0.55, 0.8, 1 }

local function Clamp(tier)
    return math.max(1, math.min(MAX_MARKS, tier or 1))
end

-- The colour of a mark: worse gear has its own, an upgrade the colour of its size
local function ColorOf(dir, tier)
    local key = (dir == "down") and "downColor" or ("color" .. Clamp(tier))
    return M.COLORS[M:Get(key)] or M.COLORS.green
end

-- 2 px inside the icon's edge, at a corner or a side
local function Inset(anchor)
    local ix = (anchor:find("LEFT") and 2) or (anchor:find("RIGHT") and -2) or 0
    local iy = (anchor:find("TOP") and -2) or (anchor:find("BOTTOM") and 2) or 0
    return ix, iy
end

-- The chevrons or arrows of a mark frame: o.marks[1], which the caller places at its corner, and two more
-- after it. Arrows go side by side toward the icon's middle (leftward from a right corner), chevrons in a
-- column away from the edge they sit on (upward from a bottom corner). Works on any mark frame,
-- Baganator's corners included.
local function LayMarks(o, kind, size, anchor)
    o.marks = o.marks or {}
    o.markKind, o.markAnchor = kind, anchor
    for i = 1, MAX_MARKS do
        local t = o.marks[i]
        if not t then
            t = o:CreateTexture(nil, "OVERLAY", nil, math.min(7, 3 + i))
            t:Hide()
            o.marks[i] = t
        end
        if kind == "chevron" then t:SetSize(size, size / 2) else t:SetSize(size, size) end
        if i > 1 then
            t:ClearAllPoints()
            if kind == "chevron" then
                local step = math.floor(size * CHEVRON_STEP + 0.5)
                t:SetPoint("CENTER", o.marks[i - 1], "CENTER", 0, anchor:find("BOTTOM") and step or -step)
            else
                local step = math.floor(size * ARROW_STEP + 0.5)
                t:SetPoint("CENTER", o.marks[i - 1], "CENTER", anchor:find("RIGHT") and -step or step, 0)
            end
        end
    end
end

-- A number in the corner of the marks goes beside them, toward the icon's middle: after the last arrow
-- shown, or level with the first chevron
local function PlaceTextBeside(o, shown)
    local ref = (o.markKind == "arrow") and o.marks[math.max(1, shown)] or o.marks[1]
    o.text:ClearAllPoints()
    if o.markAnchor:find("RIGHT") then
        o.text:SetPoint("RIGHT", ref, "LEFT", 1, 0)
    else
        o.text:SetPoint("LEFT", ref, "RIGHT", -1, 0)
    end
end

-- The look of a mark frame that covers an icon: its marks and its number where the settings put them
local function LookOverlay(o)
    local kind = M:Get("mark")
    local size = tonumber(M:Get("arrowSize")) or 16
    local anchor = o._xlootTopLeft and "TOPLEFT" or (M:Get("anchor") or "TOPRIGHT")
    local numberAnchor = o._xlootTopLeft and "TOPLEFT" or (M:Get("numberAnchor") or "BOTTOMRIGHT")
    local x = o._xlootTopLeft and -3 or (tonumber(M:Get("offsetX")) or 0)
    local y = o._xlootTopLeft and 2 or (tonumber(M:Get("offsetY")) or 0)
    local fontSize = tonumber(M:Get("fontSize")) or 12
    if o._xlootTopLeft then fontSize = math.min(fontSize, 10) end
    o.text:SetFont((GSI_UI and GSI_UI.FONT_PATH) or STANDARD_TEXT_FONT, fontSize, "OUTLINE")
    LayMarks(o, kind, size, anchor)
    local ix, iy = Inset(anchor)
    if o._xlootTopLeft then ix, iy = 0, 0 end
    o.marks[1]:ClearAllPoints()
    o.marks[1]:SetPoint(anchor, o, anchor, ix + x, iy + y)
    -- a number in the same corner as the chevrons or arrows is placed beside them when painted
    o.textBeside = (kind == "arrow" or kind == "chevron") and numberAnchor == anchor
    if not o.textBeside then
        local nx, ny = Inset(numberAnchor)
        if o._xlootTopLeft then nx, ny = 0, 0 end
        o.text:ClearAllPoints()
        o.text:SetPoint(numberAnchor, o, numberAnchor, nx + x, ny + y)
    end
end

local function GetOverlay(button)
    local o = button.GSIRatingOverlay
    if o then return o end
    o = CreateFrame("Frame", nil, button)
    o:SetAllPoints(button.icon or button.Icon or button)
    o:SetFrameLevel((button:GetFrameLevel() or 1) + 6)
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

local function HideGlow(o)
    local g = o.glow
    if not g then return end
    if g.pulse then g.pulse:Stop() end
    g:Hide()
end

-- The glow around the icon (o.glowHost, else the mark frame itself), stronger for a bigger upgrade; a big
-- one pulses when the player wants it to
local function PaintGlow(o, dir, tier, col)
    local g = o.glow
    if not g then
        g = o:CreateTexture(nil, "OVERLAY", nil, 2)
        g:SetTexture(GLOW)
        g:SetBlendMode("ADD")
        o.glow = g
    end
    local host = o.glowHost or o
    local w = host:GetWidth() or 0
    if w <= 0 then w = 37 end
    local pad = w * GLOW_PAD
    g:ClearAllPoints()
    g:SetPoint("TOPLEFT", host, "TOPLEFT", -pad, pad)
    g:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", pad, -pad)
    g:SetVertexColor(col[1], col[2], col[3])
    local t = (dir == "up") and Clamp(tier) or 1
    g:SetAlpha(GLOW_ALPHA[t])
    g:Show()
    if dir == "up" and t == MAX_MARKS and M:Get("glowPulse") then
        if not g.pulse and g.CreateAnimationGroup then
            local ag = g:CreateAnimationGroup()
            ag:SetLooping("BOUNCE")
            local a = ag:CreateAnimation("Alpha")
            a:SetFromAlpha(1)
            a:SetToAlpha(0.3)
            a:SetDuration(0.8)
            a:SetSmoothing("IN_OUT")
            g.pulse = ag
        end
        if g.pulse and not g.pulse:IsPlaying() then g.pulse:Play() end
    elseif g.pulse then
        g.pulse:Stop()
    end
end

-- Draws dir ("up"/"down"/nil), text (nil: no number) and tier (the size, 1-3) on a mark frame
local function Paint(o, dir, text, tier)
    if not dir then
        HideGlow(o)
        o:Hide()
        return
    end
    local kind = o.markKind or M:Get("mark")
    local col = ColorOf(dir, tier)
    if kind == "glow" then PaintGlow(o, dir, tier, col) else HideGlow(o) end
    local n = (kind == "arrow" or kind == "chevron") and Clamp(tier) or 0
    -- chevrons always take the colours; arrows can keep their own green and red
    local tinted = kind == "chevron" or M:Get("arrowStyle") == "tinted"
    for i, t in ipairs(o.marks or {}) do
        if i <= n then
            if kind == "chevron" then
                t:SetTexture(CHEVRON)
            elseif tinted then
                t:SetTexture(ARROW_TINTED)
            else
                t:SetTexture(dir == "up" and ARROW_UP or ARROW_DOWN)
            end
            if tinted then
                t:SetVertexColor(col[1], col[2], col[3])
                if dir == "up" then t:SetTexCoord(0, 1, 0, 1) else t:SetTexCoord(0, 1, 1, 0) end
            else
                t:SetVertexColor(1, 1, 1)
                t:SetTexCoord(0, 1, 0, 1)
            end
            t:Show()
        else
            t:Hide()
        end
    end
    if text then
        if o.textBeside then PlaceTextBeside(o, n) end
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
    if self.betterBagsRefresh then pcall(self.betterBagsRefresh) end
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
    local on = M:Get("loot")
    if LootFrame and LootFrame:IsShown() then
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
    -- Blizzard GroupLootFrames (loot rolls)
    for i = 1, (_G.NUM_GROUP_LOOT_FRAMES or 4) do
        local gf = _G["GroupLootFrame" .. i]
        if gf and gf:IsShown() and gf.IconFrame then
            if on and gf.rollID and _G.GetLootRollItemLink then
                ShowFor(gf.IconFrame, _G.GetLootRollItemLink(gf.rollID))
            else
                HideOn(gf.IconFrame)
            end
        end
    end
    -- XLoot_Group (loot rolls)
    local xlGroup = _G.XLootGroup or (_G.XLoot and _G.XLoot.GetModule and _G.XLoot:GetModule("Group", true))
    local xlChildren = xlGroup and ((xlGroup.anchor and xlGroup.anchor.children) or (xlGroup.stack and xlGroup.stack.children))
    if xlChildren then
        for _, row in ipairs(xlChildren) do
            local iconBtn = row.icon_frame or row.icon
            if iconBtn then
                local link = row.link or (row.rollid and _G.GetLootRollItemLink and _G.GetLootRollItemLink(row.rollid))
                if on and row:IsShown() and link then
                    ShowFor(iconBtn, link)
                    local ov = iconBtn.GSIRatingOverlay
                    if ov and not ov._xlootTopLeft then
                        ov._xlootTopLeft = true
                        LookOverlay(ov)
                    end
                else
                    HideOn(iconBtn)
                end
            end
        end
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
    if self.betterBagsRefresh then pcall(self.betterBagsRefresh) end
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
        if o then Paint(o, nil) end
        return
    end
    if not o then
        o = CreateFrame("Frame", nil, host)
        o:SetAllPoints(host)
        o:SetFrameLevel(host:GetFrameLevel() + 2)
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

local function RegisterBetterBags()
    if M.betterBagsDone then return end
    local AceAddon = LibStub and LibStub("AceAddon-3.0", true)
    local bb = AceAddon and AceAddon:GetAddon("BetterBags", true)
    local itemFrame = bb and bb.GetModule and bb:GetModule("ItemFrame", true)
    if not (itemFrame and itemFrame.itemProto) then return end
    M.betterBagsDone = true
    M.betterBagsButtons = M.betterBagsButtons or setmetatable({}, { __mode = "k" })

    local function UpdateBBButton(itemObj, ctx, data)
        local decoration = itemObj.GetDecoration and itemObj:GetDecoration(ctx)
        if not decoration then return end
        M.betterBagsButtons[decoration] = itemObj
        if not M:Get("enabled") or not M:Get("bags") then
            HideOn(decoration)
            return
        end
        local link = data and not data.isItemEmpty and data.itemInfo and data.itemInfo.itemLink
        if link then
            ShowFor(decoration, link)
        else
            HideOn(decoration)
        end
    end

    hooksecurefunc(itemFrame.itemProto, "SetItemFromData", UpdateBBButton)
    hooksecurefunc(itemFrame.itemProto, "ClearItem", function(itemObj, ctx)
        local decoration = itemObj.GetDecoration and itemObj:GetDecoration(ctx)
        if decoration then HideOn(decoration) end
    end)
    hooksecurefunc(itemFrame.itemProto, "SetFreeSlots", function(itemObj, ctx)
        local decoration = itemObj.GetDecoration and itemObj:GetDecoration(ctx)
        if decoration then HideOn(decoration) end
    end)

    M.betterBagsRefresh = function()
        for decoration, itemObj in pairs(M.betterBagsButtons or {}) do
            if itemObj and not itemObj.released and itemObj.currentData then
                if not M:Get("enabled") or not M:Get("bags") then
                    HideOn(decoration)
                else
                    local data = itemObj.currentData
                    local link = data and not data.isItemEmpty and data.itemInfo and data.itemInfo.itemLink
                    if link then
                        ShowFor(decoration, link)
                    else
                        HideOn(decoration)
                    end
                end
            else
                HideOn(decoration)
            end
        end
    end
end

local function RegisterXLootGroup()
    if M.xlootGroupDone then return end
    local xlGroup = _G.XLootGroup or (_G.XLoot and _G.XLoot.GetModule and _G.XLoot:GetModule("Group", true))
    if not (xlGroup and xlGroup.START_LOOT_ROLL) then return end
    M.xlootGroupDone = true
    hooksecurefunc(xlGroup, "START_LOOT_ROLL", function()
        C_Timer.After(0.05, function() M:Refresh() end)
    end)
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
        if M.betterBagsRefresh then pcall(M.betterBagsRefresh) end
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
            -- the glow goes around the whole button, wherever Baganator puts this corner
            o.glowHost = itemButton
            o.text = o:CreateFontString(nil, "OVERLAY")
            o.text:SetShadowOffset(1, -1)
            o.text:SetShadowColor(0, 0, 0, 1)
            -- Arrows start at the corner frame's left, chevrons at its top left and go down; the number
            -- follows them, or stands at the left when there are none
            local function Look()
                local kind = M:Get("mark")
                local size = tonumber(M:Get("arrowSize")) or 16
                local chevrons = kind == "chevron"
                LayMarks(o, kind, size, chevrons and "TOPLEFT" or "LEFT")
                o.marks[1]:ClearAllPoints()
                o.marks[1]:SetPoint(chevrons and "TOPLEFT" or "LEFT")
                o.text:SetFont((GSI_UI and GSI_UI.FONT_PATH) or STANDARD_TEXT_FONT, tonumber(M:Get("fontSize")) or 12, "OUTLINE")
                o.textBeside = kind == "arrow" or chevrons
                if not o.textBeside then
                    o.text:ClearAllPoints()
                    o.text:SetPoint("LEFT")
                end
                if chevrons then
                    o:SetSize(size + 24, math.max(size / 2 + 2 * math.floor(size * CHEVRON_STEP + 0.5), 14))
                else
                    o:SetSize(size + 2 * math.floor(size * ARROW_STEP + 0.5) + 24, math.max(size, 14))
                end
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
    RegisterBetterBags()
    RegisterXLootGroup()
    -- Gear, talent and weight changes reach the ratings through the score resets (ClearCache hooks above),
    -- which GearSetImprover.lua runs once per burst after the weights are updated
    if GSI_ItemScore and GSI_ItemScore.ResetScores then
        hooksecurefunc(GSI_ItemScore, "ResetScores", function() M:ClearCache() end)
    end
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "BAG_UPDATE_DELAYED", "PLAYERBANKSLOTS_CHANGED", "MERCHANT_SHOW", "MERCHANT_UPDATE",
                         "LOOT_OPENED", "START_LOOT_ROLL", "BANKFRAME_OPENED", "GET_ITEM_INFO_RECEIVED", "ADDON_LOADED", "PLAYER_LEVEL_UP",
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
            if arg1 == "BetterBags" then RegisterBetterBags() end
            if arg1 == "XLoot_Group" then RegisterXLootGroup() end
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
end

-- ------------------------------------------------------------
-- Sample icons for the settings page
-- ------------------------------------------------------------

-- Sample icons with the current look: a small, a medium and a big upgrade, and a downgrade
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
        -- differences picked from the current steps, so the samples show the three sizes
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

-- The previews made so far: Set and Reset repaint them, so a change of look shows at once without an upgrade
-- in the bags. Weak keys: a preview nothing else holds drops out.
local previews = setmetatable({}, { __mode = "k" })
function M:AddPreview(p) previews[p] = true end
function M:UpdatePreviews()
    for p in pairs(previews) do
        if p.Update then pcall(p.Update, p) end
    end
end

-- The sample icons for a settings page (the Settings tab's Rating display): a frame of 190 x 46 with
-- :Update(), which paints the current look; it is repainted on every change of a setting.
function M:CreatePreview(parent)
    local p = BuildPreview(parent)
    self:AddPreview(p)
    return p
end
