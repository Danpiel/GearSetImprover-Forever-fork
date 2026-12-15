-- ============================================================
-- GearSetImprover - WishList.lua (WoW Forever)
-- The wish list: items the player wants, starred in Gear to get. Kept per
-- character in GearSetImproverDB.wishlist, shown on screen in a small movable
-- list until each one is in the bags, the bank or worn; then chat and the
-- middle of the screen say so and it leaves the list. At the auction house a
-- button searches the list's items that can be bought in Auctionator.
--
-- An entry keeps what the on-screen list shows (name, quality, where it comes
-- from, the slot), taken when it is starred: the list needs neither the gear
-- catalog nor LibForeverLoot's item index, so it costs nothing at login.
-- ============================================================

GSI_WishList = {}
local W = GSI_WishList
local L = GSI_L

local GetItemInfo = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo or function() return nil end
local GetItemInfoInstant = (C_Item and C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant or function() return nil end
local BACKDROP_TEMPLATE = BackdropTemplateMixin and "BackdropTemplate" or nil

local STAR = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1"
local CALLER = "GearSetImprover"  -- the add-on name Auctionator's API asks for
local TRACKER_WIDTH = 250
local TRACKER_ROWS = 8            -- rows at most; the rest is counted under them
local ROW_H = 30


-- ------------------------------------------------------------
-- The list
-- ------------------------------------------------------------

-- The character's key: its GUID, as the bank's gear is kept (CompareEngine)
local function CharKey()
    local guid = UnitGUID and UnitGUID("player")
    if type(guid) == "string" and guid ~= "" then return guid end
    return ((UnitName and UnitName("player")) or "?") .. "-" .. ((GetRealmName and GetRealmName()) or "")
end

-- The character's entries in the order they were added: { id, name, quality, slot, src = { lines }, added };
-- create: make the table when the character has none yet
local function Entries(create)
    local db = GearSetImproverDB
    if type(db) ~= "table" then return nil end
    if type(db.wishlist) ~= "table" then
        if not create then return nil end
        db.wishlist = {}
    end
    local key = CharKey()
    local list = db.wishlist[key]
    if type(list) ~= "table" then
        if not create then return nil end
        list = {}
        db.wishlist[key] = list
    end
    return list
end

local EMPTY = {}

function W:Items()
    return Entries(false) or EMPTY
end

function W:Count()
    return #self:Items()
end

local function IndexOf(list, id)
    for i, e in ipairs(list) do
        if e.id == id then return i end
    end
    return nil
end

function W:Has(id)
    id = tonumber(id)
    return id ~= nil and IndexOf(self:Items(), id) ~= nil
end

-- In the bags, the bank (as the client last saw it) or worn
function W:Owned(id)
    local GetItemCount = _G.GetItemCount or (C_Item and C_Item.GetItemCount)
    if GetItemCount then
        local ok, n = pcall(GetItemCount, id, true)
        if ok and type(n) == "number" and n > 0 then return true end
    end
    if C_Item and C_Item.IsEquippedItem then
        local ok, worn = pcall(C_Item.IsEquippedItem, id)
        if ok and worn then return true end
    end
    return false
end

-- Tells the window and the on-screen list that the list changed
function W:Changed()
    self:RefreshTracker()
    if GSI_UI and GSI_UI.OnWishListChanged then pcall(GSI_UI.OnWishListChanged, GSI_UI) end
end

-- info: { slot = inventory slot ID, src = { source lines } }, from the row that was starred.
-- Returns true, or false and why: "owned" when the character has the item already.
function W:Add(id, info)
    id = tonumber(id)
    if not id then return false end
    if self:Has(id) then return true end
    if self:Owned(id) then return false, "owned" end
    local list = Entries(true)
    if not list then return false end
    local name, _, quality = GetItemInfo(id)
    local src = {}
    for i, line in ipairs((info and info.src) or EMPTY) do src[i] = line end
    list[#list + 1] = {
        id = id, name = name, quality = quality, slot = info and info.slot, src = src,
        added = (GetServerTime and GetServerTime()) or time(),
    }
    self:Changed()
    return true
end

function W:Remove(id)
    id = tonumber(id)
    local list = Entries(false)
    local i = list and id and IndexOf(list, id)
    if not i then return false end
    table.remove(list, i)
    self:Changed()
    return true
end

-- Adds or removes; returns whether the item is on the list now, and why it was not added
function W:Toggle(id, info)
    if self:Has(id) then
        self:Remove(id)
        return false
    end
    return self:Add(id, info)
end

local function ItemText(e)
    local _, link = GetItemInfo(e.id)
    return link or e.name or ("item:" .. tostring(e.id))
end

-- An item of the list is the character's now: it leaves the list, and chat and the middle of the screen say so
local function Announce(e)
    local text = string.format(L["Wish list: %s is yours!"], ItemText(e))
    print("|cffffcc00GearSetImprover|r: " .. text)
    if RaidNotice_AddMessage and RaidWarningFrame then
        local info = ChatTypeInfo and ChatTypeInfo["RAID_WARNING"]
        pcall(RaidNotice_AddMessage, RaidWarningFrame, text, info or { r = 1, g = 0.82, b = 0 })
    end
    local db = GearSetImproverDB
    if not (db and db.toastPlaySound == false) and PlaySound and SOUNDKIT then
        pcall(PlaySound, SOUNDKIT.UI_EPICLOOT_TOAST or SOUNDKIT.IG_QUEST_LIST_COMPLETE or 878)
    end
end

-- Takes off the list what the character has now. quiet: no message (the items were already there at login)
function W:Check(quiet)
    local list = Entries(false)
    if not list or #list == 0 then return end
    local got = {}
    for i = #list, 1, -1 do
        if self:Owned(list[i].id) then
            got[#got + 1] = list[i]
            table.remove(list, i)
        end
    end
    if #got == 0 then return end
    if not quiet then
        for i = #got, 1, -1 do Announce(got[i]) end
    end
    self:Changed()
end

-- ------------------------------------------------------------
-- Auctionator
-- ------------------------------------------------------------

local ahOpen = false

function W:IsAuctionHouseOpen()
    return ahOpen
end

function W:CanSearchAuctions()
    local api = _G.Auctionator and _G.Auctionator.API and _G.Auctionator.API.v1
    return ahOpen and api and type(api.MultiSearchExact) == "function" and true or false
end

-- Searches the list's items that can be bought (not bound on pickup, not quest items) in Auctionator's Shopping tab
function W:SearchAuctionator()
    local api = _G.Auctionator and _G.Auctionator.API and _G.Auctionator.API.v1
    if not (api and api.MultiSearchExact) then
        print("|cffffcc00GearSetImprover|r: " .. L["Searching the auction house needs the Auctionator addon."])
        return false
    end
    if not ahOpen then
        print("|cffffcc00GearSetImprover|r: " .. L["Open the auction house first."])
        return false
    end
    local names, seen = {}, {}
    for _, e in ipairs(self:Items()) do
        local name, _, _, _, _, _, _, _, _, _, _, _, _, bindType = GetItemInfo(e.id)
        name = name or e.name
        if name and not seen[name] and bindType ~= 1 and bindType ~= 4 then
            seen[name] = true
            names[#names + 1] = name
        end
    end
    if #names == 0 then
        print("|cffffcc00GearSetImprover|r: " .. L["Nothing on your wish list can be bought: every item binds when picked up."])
        return false
    end
    local ok, err = pcall(api.MultiSearchExact, CALLER, names)
    if not ok then
        print("|cffffcc00GearSetImprover|r: " .. tostring(err))
        return false
    end
    return true
end

-- ------------------------------------------------------------
-- The list on screen
-- ------------------------------------------------------------

local tracker

local function TrackerDB()
    local db = GearSetImproverDB
    if type(db) ~= "table" then return {} end
    if type(db.wishTracker) ~= "table" then db.wishTracker = {} end
    return db.wishTracker
end

function W:IsTrackerShown()
    return not TrackerDB().hidden
end

function W:SetTrackerShown(show)
    TrackerDB().hidden = (not show) or nil
    self:RefreshTracker()
    if GSI_UI and GSI_UI.OnWishListChanged then pcall(GSI_UI.OnWishListChanged, GSI_UI) end
end

local function SavePosition(f)
    local point, _, relPoint, x, y = f:GetPoint()
    local db = TrackerDB()
    db.point, db.relPoint = point or "RIGHT", relPoint or "RIGHT"
    db.x, db.y = math.floor((x or 0) + 0.5), math.floor((y or 0) + 0.5)
end

local function ApplyPosition(f)
    local db = TrackerDB()
    f:ClearAllPoints()
    if db.point and db.x and db.y then
        f:SetPoint(db.point, UIParent, db.relPoint or db.point, db.x, db.y)
    else
        f:SetPoint("RIGHT", UIParent, "RIGHT", -60, 120)
    end
end

local function TrackerRow(f, i)
    local r = f.rows[i]
    if r then return r end
    r = CreateFrame("Button", nil, f)
    r:SetSize(TRACKER_WIDTH - 12, ROW_H)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r.hl = r:CreateTexture(nil, "BACKGROUND")
    r.hl:SetAllPoints()
    r.hl:SetColorTexture(1, 1, 1, 0.05)
    r.hl:Hide()
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(22, 22)
    r.icon:SetPoint("LEFT", 2, 0)
    r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    r.name = GSI_UI:CreateText(r, "BODY", "", "LEFT")
    r.name:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 6, 1)
    r.name:SetPoint("RIGHT", r, "RIGHT", -2, 0)
    r.name:SetWordWrap(false)
    r.src = GSI_UI:CreateText(r, "SMALL", "", "LEFT")
    r.src:SetPoint("BOTTOMLEFT", r.icon, "BOTTOMRIGHT", 6, -1)
    r.src:SetPoint("RIGHT", r, "RIGHT", -2, 0)
    r.src:SetWordWrap(false)
    r:SetScript("OnEnter", function(self)
        self.hl:Show()
        if not self.entry then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetHyperlink("item:" .. self.entry.id)
        local src = self.entry.src or EMPTY
        if #src > 0 then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(L["Where it comes from"], 1, 0.82, 0)
            for _, line in ipairs(src) do GameTooltip:AddLine(line, 0.9, 0.9, 0.9, true) end
        end
        GameTooltip:AddLine(L["Right-click: take it off the wish list. Shift-click: link in chat."], 0.6, 0.6, 0.6, true)
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function(self) self.hl:Hide(); GameTooltip:Hide() end)
    r:SetScript("OnClick", function(self, button)
        if not self.entry then return end
        if button == "RightButton" then
            GameTooltip:Hide()
            W:Remove(self.entry.id)
            return
        end
        local _, link = GetItemInfo(self.entry.id)
        link = link or ("item:" .. self.entry.id)
        if IsModifiedClick and IsModifiedClick("CHATLINK") and ChatEdit_InsertLink then
            ChatEdit_InsertLink(link)
        elseif IsModifiedClick and IsModifiedClick("DRESSUP") and DressUpItemLink then
            DressUpItemLink(link)
        end
    end)
    f.rows[i] = r
    return r
end

local function BuildTracker()
    if tracker then return tracker end
    local T = GSI_UI.THEME
    local f = CreateFrame("Frame", "GSI_WishListTracker", UIParent, BACKDROP_TEMPLATE)
    f:SetSize(TRACKER_WIDTH, 60)
    f:SetFrameStrata("MEDIUM")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self) self:StartMoving() end)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SavePosition(self)
    end)
    GSI_UI:SkinFrame(f, T.bgCardBottom, true)

    f.star = f:CreateTexture(nil, "ARTWORK")
    f.star:SetSize(14, 14)
    f.star:SetPoint("TOPLEFT", 8, -8)
    f.star:SetTexture(STAR)
    f.title = GSI_UI:CreateText(f, "BODY", L["Wish list"], "LEFT")
    f.title:SetPoint("LEFT", f.star, "RIGHT", 6, 0)
    f.title:SetPoint("RIGHT", f, "RIGHT", -28, 0)
    f.title:SetWordWrap(false)

    local close = CreateFrame("Button", nil, f)
    close:SetSize(16, 16)
    close:SetPoint("TOPRIGHT", -6, -7)
    close.tex = close:CreateTexture(nil, "ARTWORK")
    close.tex:SetAllPoints()
    close.tex:SetTexture("Interface\\AddOns\\GearSetImprover\\Textures\\Icons\\ic_close.tga")
    close.tex:SetVertexColor(0.7, 0.7, 0.7, 1)
    close:SetScript("OnEnter", function(self)
        self.tex:SetVertexColor(1, 1, 1, 1)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine(L["Hide the wish list"], 1, 1, 1)
        GameTooltip:AddLine(L["/gsi wish shows it again, or the box in Gear to get."], 0.8, 0.8, 0.8, true)
        GameTooltip:Show()
    end)
    close:SetScript("OnLeave", function(self) self.tex:SetVertexColor(0.7, 0.7, 0.7, 1); GameTooltip:Hide() end)
    close:SetScript("OnClick", function() W:SetTrackerShown(false) end)
    f.close = close

    f.more = GSI_UI:CreateText(f, "SMALL", "", "LEFT")
    f.more:SetWordWrap(false)

    local ah = CreateFrame("Button", nil, f, BACKDROP_TEMPLATE)
    ah:SetSize(TRACKER_WIDTH - 16, 22)
    GSI_UI:SkinButton(ah, L["Search in Auctionator"], "SECONDARY")
    ah:SetScript("OnClick", function() W:SearchAuctionator() end)
    ah:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine(L["Search in Auctionator"], 1, 1, 1)
        GameTooltip:AddLine(L["Searches the items of your wish list that can be bought, in Auctionator's Shopping tab."], 0.8, 0.8, 0.8, true)
        GameTooltip:Show()
    end)
    ah:SetScript("OnLeave", function() GameTooltip:Hide() end)
    f.ah = ah

    f.rows = {}
    ApplyPosition(f)
    f:Hide()
    tracker = f
    return f
end

-- Draws the on-screen list: shown while it has items, the player has not hidden it, and outside pet battles
-- and cinematics (the client hides UIParent's children then anyway)
function W:RefreshTracker()
    local items = self:Items()
    if #items == 0 or not self:IsTrackerShown() then
        if tracker then tracker:Hide() end
        return
    end
    local f = BuildTracker()
    f.title:SetText(string.format(L["Wish list (%d)"], #items))
    local n = math.min(#items, TRACKER_ROWS)
    local y = -26
    for i = 1, n do
        local e = items[i]
        local r = TrackerRow(f, i)
        r.entry = e
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", f, "TOPLEFT", 6, y)
        local name, _, quality = GetItemInfo(e.id)
        if name then e.name, e.quality = name, quality end
        local icon = select(5, GetItemInfoInstant(e.id))
        r.icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
        r.name:SetText(e.name or ("#" .. e.id))
        local qc = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[e.quality or 1]
        if qc then r.name:SetTextColor(qc.r, qc.g, qc.b) end
        local src = e.src or EMPTY
        r.src:SetText(src[1] or L["World drop or unknown source"])
        r.src:SetTextColor(0.62, 0.65, 0.72)
        r:Show()
        y = y - ROW_H
    end
    for i = n + 1, #f.rows do
        f.rows[i]:Hide()
        f.rows[i].entry = nil
    end
    f.more:ClearAllPoints()
    if #items > n then
        f.more:SetPoint("TOPLEFT", f, "TOPLEFT", 10, y - 2)
        f.more:SetText(string.format(L["and %d more in Gear to get"], #items - n))
        f.more:Show()
        y = y - 16
    else
        f.more:Hide()
    end
    if self:CanSearchAuctions() then
        f.ah:ClearAllPoints()
        f.ah:SetPoint("TOPLEFT", f, "TOPLEFT", 8, y - 4)
        f.ah:Show()
        y = y - 28
    else
        f.ah:Hide()
    end
    f:SetHeight(-y + 8)
    f:Show()
end

-- ------------------------------------------------------------
-- A wished item drops: its button in the loot window or its roll window glows and pulses, with the star in a
-- corner, and the middle of the screen says so once
-- ------------------------------------------------------------

local GLOW = "Interface\\Buttons\\UI-ActionButton-Border"
local ANNOUNCE_AGAIN = 120  -- seconds before the same item's drop is announced again (a loot window reopened)
local dropAnnounced = {}

local function ItemIDOf(link)
    return link and tonumber(link:match("item:(%d+)"))
end

-- The pulsing glow on a button (anchor: the region it surrounds, the button itself by default)
local function Glow(btn, anchor)
    if not btn or not btn.CreateTexture then return end
    anchor = anchor or btn
    local g = btn.GSIWishGlow
    if not g then
        g = CreateFrame("Frame", nil, btn)
        g:SetFrameLevel((btn.GetFrameLevel and btn:GetFrameLevel() or 1) + 6)
        g.ring = g:CreateTexture(nil, "OVERLAY")
        g.ring:SetTexture(GLOW)
        g.ring:SetBlendMode("ADD")
        g.ring:SetVertexColor(1, 0.82, 0.25, 1)
        g.ring:SetPoint("CENTER", g, "CENTER", 0, 0)
        g.star = g:CreateTexture(nil, "OVERLAY", nil, 7)
        g.star:SetTexture(STAR)
        g.star:SetSize(16, 16)
        g.star:SetPoint("CENTER", g, "TOPLEFT", 2, -2)
        if g.ring.CreateAnimationGroup then
            local ag = g.ring:CreateAnimationGroup()
            ag:SetLooping("BOUNCE")
            local fade = ag:CreateAnimation("Alpha")
            if fade.SetFromAlpha then
                fade:SetFromAlpha(0.35)
                fade:SetToAlpha(1)
            end
            fade:SetDuration(0.55)
            if fade.SetSmoothing then fade:SetSmoothing("IN_OUT") end
            local grow = ag:CreateAnimation("Scale")
            if grow.SetScaleTo then
                grow:SetScaleFrom(1, 1)
                grow:SetScaleTo(1.15, 1.15)
            elseif grow.SetScale then
                grow:SetScale(1.15, 1.15)
            end
            grow:SetDuration(0.55)
            if grow.SetSmoothing then grow:SetSmoothing("IN_OUT") end
            g.anim = ag
        end
        btn.GSIWishGlow = g
    end
    g:ClearAllPoints()
    g:SetAllPoints(anchor)
    local w, h = anchor:GetWidth() or 0, anchor:GetHeight() or 0
    if w < 8 then w = 36 end
    if h < 8 then h = 36 end
    g.ring:SetSize(w * 1.85, h * 1.85)
    g:Show()
    if g.anim and not g.anim:IsPlaying() then g.anim:Play() end
end

local function Unglow(btn)
    local g = btn and btn.GSIWishGlow
    if not g then return end
    if g.anim then g.anim:Stop() end
    g:Hide()
end

local function AnnounceDrop(link)
    local id = ItemIDOf(link)
    if not id then return end
    local now = GetTime()
    if dropAnnounced[id] and now - dropAnnounced[id] < ANNOUNCE_AGAIN then return end
    dropAnnounced[id] = now
    local text = string.format(L["Wish list: %s dropped!"], link)
    print("|cffffcc00GearSetImprover|r: " .. text)
    if RaidNotice_AddMessage and RaidWarningFrame then
        local info = ChatTypeInfo and ChatTypeInfo["RAID_WARNING"]
        pcall(RaidNotice_AddMessage, RaidWarningFrame, text, info or { r = 1, g = 0.82, b = 0 })
    end
    local db = GearSetImproverDB
    if not (db and db.toastPlaySound == false) and PlaySound and SOUNDKIT then
        pcall(PlaySound, SOUNDKIT.UI_EPICLOOT_TOAST or SOUNDKIT.RAID_WARNING or 8959)
    end
end

-- One loot button: glows while it holds an item of the list
local function MarkLootButton(btn, slot)
    local link = slot and GetLootSlotLink and GetLootSlotLink(slot)
    if link and W:Has(ItemIDOf(link)) then
        Glow(btn, btn.IconFrame or btn.Icon or btn)
        AnnounceDrop(link)
    else
        Unglow(btn)
    end
end

function W:RefreshLoot()
    local frame = _G.LootFrame
    if not (frame and frame:IsShown()) then return end
    -- Older loot window: LootButton1..4, each with its loot slot
    for i = 1, (LOOTFRAME_NUMBUTTONS or 4) do
        local b = _G["LootButton" .. i]
        if b then
            if b:IsShown() and b.slot then MarkLootButton(b, b.slot) else Unglow(b) end
        end
    end
    -- Newer loot window: a ScrollBox of elements
    local sb = frame.ScrollBox
    if sb and sb.ForEachFrame then
        pcall(sb.ForEachFrame, sb, function(f)
            local slot = (f.GetSlotIndex and f:GetSlotIndex()) or f.slotIndex
            MarkLootButton(f.Item or f, slot)
        end)
    end
end

-- The roll windows (Need, Greed): GroupLootFrame1..4, or the frames of GroupLootContainer
local function RollFrames()
    local out, seen = {}, {}
    for i = 1, 4 do
        local f = _G["GroupLootFrame" .. i]
        if f and not seen[f] then seen[f] = true; out[#out + 1] = f end
    end
    local box = _G.GroupLootContainer
    if box and box.GetChildren then
        for _, f in ipairs({ box:GetChildren() }) do
            if f.rollID ~= nil and not seen[f] then seen[f] = true; out[#out + 1] = f end
        end
    end
    return out
end

function W:RefreshRolls()
    for _, f in ipairs(RollFrames()) do
        if not f.GSIWishHooked and f.HookScript then
            f.GSIWishHooked = true
            f:HookScript("OnHide", function(self) Unglow(self.IconFrame or self) end)
        end
        local target = f.IconFrame or f
        local link = f:IsShown() and f.rollID and GetLootRollItemLink and GetLootRollItemLink(f.rollID)
        if link and W:Has(ItemIDOf(link)) then
            Glow(target, target)
            AnnounceDrop(link)
        else
            Unglow(target)
        end
    end
end

-- ------------------------------------------------------------
-- Events
-- ------------------------------------------------------------

local checkQueued = false
local function QueueCheck()
    if checkQueued then return end
    checkQueued = true
    C_Timer.After(0.5, function()
        checkQueued = false
        W:Check(false)
    end)
end

local nameQueued = false
local function QueueNames()
    if nameQueued then return end
    nameQueued = true
    C_Timer.After(0.3, function()
        nameQueued = false
        if tracker and tracker:IsShown() then W:RefreshTracker() end
    end)
end

-- Started from PLAYER_LOGIN: the items already there are taken off quietly, then every new one is announced
function W:Initialize()
    if self.frame then return end
    local ev = CreateFrame("Frame")
    self.frame = ev
    for _, e in ipairs({ "BAG_UPDATE_DELAYED", "PLAYERBANKSLOTS_CHANGED", "PLAYER_EQUIPMENT_CHANGED",
                         "GET_ITEM_INFO_RECEIVED", "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED",
                         "LOOT_OPENED", "LOOT_SLOT_CLEARED", "START_LOOT_ROLL", "CANCEL_LOOT_ROLL" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    -- the loot window fills its buttons on the same event: they are looked at a moment later, and again whenever
    -- the game redraws it
    if _G.LootFrame_Update then hooksecurefunc("LootFrame_Update", function() W:RefreshLoot() end) end
    ev:SetScript("OnEvent", function(_, event)
        -- also with an empty list: a glow left from the last loot comes off the reused button
        if event == "LOOT_OPENED" or event == "LOOT_SLOT_CLEARED" then
            C_Timer.After(0.05, function() W:RefreshLoot() end)
        elseif event == "START_LOOT_ROLL" or event == "CANCEL_LOOT_ROLL" then
            C_Timer.After(0.1, function() W:RefreshRolls() end)
        elseif event == "GET_ITEM_INFO_RECEIVED" then
            QueueNames()
        elseif event == "AUCTION_HOUSE_SHOW" or event == "AUCTION_HOUSE_CLOSED" then
            ahOpen = (event == "AUCTION_HOUSE_SHOW")
            W:RefreshTracker()
            if GSI_UI and GSI_UI.OnWishListChanged then pcall(GSI_UI.OnWishListChanged, GSI_UI) end
        else
            QueueCheck()
        end
    end)
    -- the bags are filled a moment after login
    C_Timer.After(3, function()
        W:Check(true)
        W:RefreshTracker()
    end)
end

-- /gsi wish: the on-screen list shown or hidden
function W:SlashToggle()
    local show = not self:IsTrackerShown()
    self:SetTrackerShown(show)
    if show and self:Count() == 0 then
        print("|cffffcc00GearSetImprover|r: " .. L["Your wish list is empty: click the star of an item in Gear to get to add it."])
    end
end
