-- ============================================================
-- GearSetImprover - UI_Tab_Recs.lua (WoW Forever)
-- Recommendations: for each slot, the gear you can get in WoW Forever that
-- beats what you wear, scored by GSI for the active spec, with where it comes
-- from (boss and dungeon, quest, vendor, craft, reputation, PvP).
--
-- The items come from LibForeverItemData's Catalog (wowsims data: only what
-- Forever has; loot of raids opening on a date is marked). A quick sum of the
-- catalog's stats times the spec's weights picks the best candidates of the
-- slot; those are then scored with GSI itself (GSI_CompareEngine, against what
-- you wear) as the client loads their data, a few per frame. The items of the
-- spec's Best in Slot list for the slot (LibForeverItemData Data/BiS.lua) come
-- first, in its order.
-- ============================================================

GSI_UI = GSI_UI or {}
local L = GSI_L

local GetItemInfo = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo or function() return nil end
local GetItemInfoInstant = (C_Item and C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant or function() return nil end
local BACKDROP_TEMPLATE = BackdropTemplateMixin and "BackdropTemplate" or nil

local CANDIDATES = 60   -- best by the quick sum, scored with GSI
local WEAPON_CANDIDATES = 200 -- weapons: the quick sum hardly sees procs
local SHOWN = 40        -- rows at most
local PER_TICK = 6      -- GSI scores per frame

-- The slots, in the character window's order: catalog item type (and hands
-- for weapons) -> the inventory slots it is compared in; bis: the slot's name
-- in LibForeverItemData's Best in Slot lists
local SLOTS = {
    { id = 1,  label = L["Head"],      types = { [1] = true }, bis = "head" },
    { id = 2,  label = L["Neck"],      types = { [2] = true }, bis = "neck" },
    { id = 3,  label = L["Shoulders"], types = { [3] = true }, bis = "shoulders" },
    { id = 15, label = L["Back"],      types = { [4] = true }, bis = "back" },
    { id = 5,  label = L["Chest"],     types = { [5] = true }, bis = "chest" },
    { id = 9,  label = L["Wrists"],    types = { [6] = true }, bis = "wrists" },
    { id = 10, label = L["Hands"],     types = { [7] = true }, bis = "hands" },
    { id = 6,  label = L["Waist"],     types = { [8] = true }, bis = "waist" },
    { id = 7,  label = L["Legs"],      types = { [9] = true }, bis = "legs" },
    { id = 8,  label = L["Feet"],      types = { [10] = true }, bis = "feet" },
    { id = 11, label = L["Rings"],     types = { [11] = true }, also = 12, bis = "finger" },
    { id = 13, label = L["Trinkets"],  types = { [12] = true }, also = 14, bis = "trinket" },
    { id = 16, label = L["Main Hand"], types = { [13] = true }, hands = { [1] = true, [2] = true, [4] = true }, bis = "mainhand" },
    { id = 17, label = L["Off Hand"],  types = { [13] = true }, hands = { [3] = true }, dualWield = true, bis = "offhand" },
    { id = 18, label = L["Ranged"],    types = { [14] = true }, bis = "ranged" },
}

-- Source kinds for the filter; "world": the catalog knows no source (world drops, BoE)
local KINDS = {
    { "all", L["All sources"] }, { "d", L["Drop"] }, { "q", L["Quest"] }, { "v", L["Vendor"] },
    { "c", L["Crafted"] }, { "r", L["Reputation"] }, { "p", L["PvP"] }, { "world", L["World drop"] },
}
local LEVELS = { { "mine", L["Up to my level"] }, { "plus5", L["Up to 5 levels above"] }, { "any", L["Any level"] } }

local PROFESSIONS = { [1] = L["Alchemy"], [2] = L["Blacksmithing"], [3] = L["Enchanting"], [4] = L["Engineering"],
    [8] = L["Leatherworking"], [9] = L["Mining"], [10] = L["Skinning"], [11] = L["Tailoring"] }

local function LFID() return LibStub and LibStub("LibForeverItemData-1.0", true) end

-- The Best in Slot list of each GSI spec (GSI_ClassicData spec order) in LibForeverItemData Data/BiS.lua: every
-- slot's items are ranked by it
local BIS_GUIDES = {
    WARRIOR = { "warrior/arms", "warrior/fury", "warrior/protection" },
    PALADIN = { "paladin/holy", "paladin/protection", "paladin/retribution" },
    HUNTER  = { "hunter/beast-mastery", "hunter/marksmanship", "hunter/survival" },
    ROGUE   = { "rogue/assassination", "rogue/combat", "rogue/subtlety" },
    PRIEST  = { "priest/discipline", "priest/holy", "priest/shadow" },
    SHAMAN  = { "shaman/elemental", "shaman/enhancement", "shaman/restoration" },
    MAGE    = { "mage/arcane", "mage/fire", "mage/frost" },
    WARLOCK = { "warlock/affliction", "warlock/demonology", "warlock/destruction" },
    DRUID   = { "druid/balance", "druid/feral-tank", "druid/feral-dps", "druid/restoration" },
}
-- tier 1 BiS (or as good), 2 within 1% of it, 3 within 2.5%, 4 further behind or an option the list gives no
-- value for (its healer lists)
local BIS_TIERS = { L["BiS"], L["Great"], L["Good"], L["Option"] }
local BIS_COLORS = { "ff8000", "a335ee", "0070dd", "888888" }
local BIS_SOURCES = { wowtbc = "wowtbc.gg" }

-- An item's place in the spec's list for the slot: position, tier, % against the BiS, list source, simmed
local function BiSRank(guide, slot, id)
    local lib = guide and slot.bis and LFID()
    if not (lib and lib.GetBiSRank) then return nil end
    return lib:GetBiSRank(guide, slot.bis, id)
end

-- The row's tier label and the tooltip line for a ranked item
local function BiSTexts(pos, tier, pct, src, simmed)
    local label = BIS_TIERS[tier] or ""
    local detail = label
    if pct and pct < 0 then
        detail = string.format(L["%s, %.1f%% behind the BiS"], label, -pct)
    elseif pct and pct > 0 then
        detail = string.format(L["%s, %.1f%% ahead of the BiS"], label, pct)
    end
    local line = string.format(L["BiS list (%s): #%d, %s"], BIS_SOURCES[src] or tostring(src or "?"), pos, detail)
    if simmed == false then line = line .. " " .. L["(not simmed)"] end
    return label, line
end

-- The BiS guide of the spec GSI scores for
local function BiSGuide()
    local class = (GSI_ClassicData and GSI_ClassicData.GetPlayerClass and GSI_ClassicData:GetPlayerClass())
        or select(2, UnitClass("player"))
    local spec = GSI_StatWeights and GSI_StatWeights.GetActiveSpecIndex and GSI_StatWeights:GetActiveSpecIndex()
    local list = class and BIS_GUIDES[class]
    return list and spec and list[spec]
end

local function State()
    if not GearSetImproverDB then GearSetImproverDB = {} end
    GearSetImproverDB.recs = GearSetImproverDB.recs or {}
    local s = GearSetImproverDB.recs
    s.slot = s.slot or 1
    s.kind = s.kind or "all"
    s.level = s.level or "mine"
    return s
end

-- ------------------------------------------------------------
-- Names of sources in the client's language where it knows them
-- ------------------------------------------------------------

local function ZoneName(cat, id)
    if not id or id == 0 then return nil end
    if C_Map and C_Map.GetAreaInfo then
        local ok, n = pcall(C_Map.GetAreaInfo, id)
        if ok and type(n) == "string" and n ~= "" then return n end
    end
    return cat.zone[id]
end

local function QuestName(cat, id)
    if C_QuestLog and C_QuestLog.GetTitleForQuestID then
        local ok, n = pcall(C_QuestLog.GetTitleForQuestID, id)
        if ok and type(n) == "string" and n ~= "" then return n end
    end
    return cat.quest[id] or ("#" .. tostring(id))
end

local function FactionName(cat, id)
    if C_Reputation and C_Reputation.GetFactionDataByID then
        local ok, d = pcall(C_Reputation.GetFactionDataByID, id)
        if ok and type(d) == "table" and d.name and d.name ~= "" then return d.name end
    end
    if GetFactionInfoByID then
        local ok, n = pcall(GetFactionInfoByID, id)
        if ok and type(n) == "string" and n ~= "" then return n end
    end
    return cat.faction[id]
end

local function Join(a, b)
    if a and b and a ~= b then return a .. " — " .. b end
    return a or b or ""
end

-- One source as a line: "Drop: Emperor Dagran Thaurissan — Blackrock Depths"
local function SourceText(cat, s)
    local k = s[1]
    if k == "d" then
        return L["Drop"] .. ": " .. Join(cat.npc[s[2]], ZoneName(cat, s[3]))
    elseif k == "q" then
        return L["Quest"] .. ": " .. Join(QuestName(cat, s[2]), ZoneName(cat, s[3]))
    elseif k == "v" then
        return L["Vendor"] .. ": " .. Join(cat.npc[s[2]], ZoneName(cat, s[3]))
    elseif k == "c" then
        return L["Crafted"] .. ": " .. (PROFESSIONS[s[2]] or L["Crafting"])
    elseif k == "r" then
        local standing = _G["FACTION_STANDING_LABEL" .. tostring(s[3] or 0)]
        return L["Reputation"] .. ": " .. Join(FactionName(cat, s[2]), standing)
    elseif k == "p" then
        return L["PvP"]
    end
    return ""
end

-- ------------------------------------------------------------
-- Candidates
-- ------------------------------------------------------------

local function PlayerFaction()
    local f = UnitFactionGroup and UnitFactionGroup("player")
    return (f == "Alliance" and 1) or (f == "Horde" and 2) or 0
end

-- The item's sources the character can use (the other faction's vendors and quests left out)
local function OwnSources(e, side)
    if not e.src then return nil end
    local out = {}
    for _, s in ipairs(e.src) do
        local sSide = (s[1] == "q" or s[1] == "v") and s[4] or (s[1] == "r" and s[4]) or 0
        if not sSide or sSide == 0 or side == 0 or sSide == side then out[#out + 1] = s end
    end
    return out
end

local function QuickScore(e, w)
    local v = 0
    for k, x in pairs(e.s or {}) do v = v + x * (w[k] or 0) end
    if e.dps then
        -- bows, guns, crossbows, thrown, wands count by the ranged weapon weight
        local dpsW = (e.t == 14) and (w.RangedDPS or 0) or (w.WeaponDamage or 0)
        v = v + e.dps * dpsW
    end
    return v
end

-- The slot's candidates: { id, quick, src, opens, bisPos, bisTier, bisPct, bisSrc, bisSimmed }, best quick score
-- first; the items of the spec's BiS list for the slot are always kept
local function Collect(slot, st, guide)
    local lib = LFID()
    local cat = lib and lib.Catalog
    if not cat then return {}, 0 end
    local w = (GSI_StatWeights and GSI_StatWeights.GetWeightsReadOnly and GSI_StatWeights:GetWeightsReadOnly()) or {}
    local level = UnitLevel("player") or 60
    local maxLevel = (st.level == "any" and 999) or (st.level == "plus5" and level + 5) or level
    local _, _, classID = UnitClass("player")
    local side = PlayerFaction()
    local now = (GetServerTime and GetServerTime()) or time()
    local dual = slot.dualWield and GSI_ClassicData and GSI_ClassicData.CanDualWield and GSI_ClassicData:CanDualWield()
    local list, total = {}, 0
    for id, e in pairs(cat.items) do
        local fits = slot.types[e.t] and (not slot.hands or slot.hands[e.h or 0] or (dual and e.h == 2))
        if fits and (e.r or 0) <= maxLevel and not (st.hideLater and e.o and e.o > now) then
            local classOK = true
            if e.c then
                classOK = false
                for _, c in ipairs(e.c) do if c == classID then classOK = true end end
            end
            if classOK then
                local src = OwnSources(e, side)
                local kindOK = st.kind == "all"
                    or (st.kind == "world" and not (e.src and #e.src > 0))
                if not kindOK and src then
                    for _, s in ipairs(src) do if s[1] == st.kind then kindOK = true end end
                end
                -- every source of it belongs to the other faction: not for this character
                if kindOK and not (e.src and #e.src > 0 and src and #src == 0) then
                    local usable = true
                    if GSI_OptimizationEngine and GSI_OptimizationEngine.IsItemUsableForPlayer then
                        -- armor, weapon and shield rules only: the tooltip check runs in the GSI comparison, a few
                        -- items per frame (a scan here for every item of the slot stalled the game)
                        local ok, u = pcall(GSI_OptimizationEngine.IsItemUsableForPlayer, GSI_OptimizationEngine, "item:" .. id, nil, nil, true, true)
                        usable = (not ok) or u ~= false
                    end
                    if usable then
                        total = total + 1
                        local c = { id = id, quick = QuickScore(e, w), src = src, entry = e,
                            opens = (e.o and e.o > now) and e.o or nil }
                        c.bisPos, c.bisTier, c.bisPct, c.bisSrc, c.bisSimmed = BiSRank(guide, slot, id)
                        list[#list + 1] = c
                    end
                end
            end
        end
    end
    table.sort(list, function(a, b) return a.quick > b.quick end)
    -- Trinkets are mostly their Use and proc effects, which the catalog's stats leave out, and relics have no stats at
    -- all: all of them are scored with GSI (there are few). Weapons keep more: their quick sum is mostly their DPS, so
    -- a proc weapon (Felstriker, Persuader) falls behind plain high-DPS PvP weapons it beats in the full score.
    if not (slot.types[12] or slot.types[14]) then
        local keep = slot.types[13] and WEAPON_CANDIDATES or CANDIDATES
        local kept = {}
        for i, c in ipairs(list) do
            if i <= keep or c.bisPos then kept[#kept + 1] = c end
        end
        list = kept
    end
    return list, total
end

-- ------------------------------------------------------------
-- GSI scores of the candidates, as their data loads
-- ------------------------------------------------------------

local scoreCache = {}

local function ClearScores()
    wipe(scoreCache)
end
GSI_UI.ClearRecommendationScores = ClearScores

-- { delta, score, base } once the client has the item, false when it cannot be compared, nil while it loads
local function Score(id)
    local c = scoreCache[id]
    if c ~= nil then return c end
    local name, link = GetItemInfo(id)
    if not name then
        if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
        return nil
    end
    c = false
    if GSI_CompareEngine and GSI_CompareEngine.Compare then
        local ok, _, base, score, delta = pcall(GSI_CompareEngine.Compare, GSI_CompareEngine, link)
        if ok and type(delta) == "number" then c = { delta = delta, score = score or 0, base = base or 0 } end
    end
    scoreCache[id] = c
    return c
end

-- ------------------------------------------------------------
-- The tab
-- ------------------------------------------------------------

local openRecsMenus = {}
local recsBackdrop

local function CloseRecsMenus()
    for _, m in ipairs(openRecsMenus) do
        if m and m:IsShown() then m:Hide() end
    end
    if recsBackdrop then recsBackdrop:Hide() end
end

local function EnsureRecsBackdrop()
    if recsBackdrop then return recsBackdrop end
    recsBackdrop = CreateFrame("Button", "GSI_RecsDropdownBackdrop", UIParent)
    recsBackdrop:SetFrameStrata("FULLSCREEN_DIALOG")
    recsBackdrop:SetFrameLevel(450)
    recsBackdrop:SetAllPoints(UIParent)
    recsBackdrop:EnableMouse(true)
    recsBackdrop:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    recsBackdrop:SetScript("OnClick", CloseRecsMenus)
    recsBackdrop:Hide()
    return recsBackdrop
end

local function LayoutDropdownLabel(btn)
    local fs = btn.GetFontString and btn:GetFontString()
    if not fs then return end
    fs:ClearAllPoints()
    fs:SetPoint("LEFT", btn, "LEFT", 8, 0)
    if btn.arrow then
        fs:SetPoint("RIGHT", btn.arrow, "LEFT", -3, 0)
    else
        fs:SetPoint("RIGHT", btn, "RIGHT", -6, 0)
    end
    if fs.SetJustifyH then fs:SetJustifyH("LEFT") end
    if fs.SetWordWrap then fs:SetWordWrap(false) end
end

local function DropdownButton(parent, width, values, get, set, tip)
    local T = GSI_UI.THEME
    local b = CreateFrame("Button", nil, parent, BACKDROP_TEMPLATE)
    b:SetSize(width, 24)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    local function Label()
        local cur = get()
        for _, v in ipairs(values) do if v[1] == cur then return v[2] end end
        return values[1][2]
    end

    local itemH, itemGap, pad = 24, 2, 4
    local menu = CreateFrame("Frame", nil, UIParent, BACKDROP_TEMPLATE)
    menu:SetSize(width, pad * 2 + #values * itemH + math.max(0, #values - 1) * itemGap)
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:SetFrameLevel(500)
    menu:SetClampedToScreen(true)
    menu:EnableMouse(true)
    menu:Hide()
    GSI_UI:SkinFrame(menu, T.bgCardBottom, true)
    openRecsMenus[#openRecsMenus + 1] = menu

    local menuItems = {}
    for i, v in ipairs(values) do
        local item = CreateFrame("Button", nil, menu, BACKDROP_TEMPLATE)
        item:SetSize(width - pad * 2, itemH)
        item:SetPoint("TOP", menu, "TOP", 0, -pad - (i - 1) * (itemH + itemGap))
        item:SetFrameLevel(510)
        item:EnableMouse(true)
        item:RegisterForClicks("LeftButtonUp")
        GSI_UI:SkinButton(item, v[2], "SECONDARY")
        LayoutDropdownLabel(item)
        item._val = v[1]
        item:SetScript("OnClick", function()
            CloseRecsMenus()
            set(v[1])
            b:Refresh()
        end)
        menuItems[i] = item
    end

    local function RefreshMenuSelection()
        local cur = get()
        for _, item in ipairs(menuItems) do
            GSI_UI:SkinButton(item, item:GetText(), item._val == cur and "PRIMARY" or "SECONDARY")
            LayoutDropdownLabel(item)
        end
    end

    function b:Refresh()
        self:SetText(Label())
        LayoutDropdownLabel(self)
        if menu:IsShown() then
            RefreshMenuSelection()
        end
    end

    menu:HookScript("OnShow", function()
        if b.arrow then b.arrow:SetExpanded(true) end
        EnsureRecsBackdrop():Show()
    end)
    menu:HookScript("OnHide", function()
        if b.arrow then b.arrow:SetExpanded(false) end
        local anyOpen = false
        for _, m in ipairs(openRecsMenus) do
            if m and m:IsShown() then anyOpen = true; break end
        end
        if not anyOpen and recsBackdrop then recsBackdrop:Hide() end
    end)

    b:SetScript("OnClick", function(self)
        if menu:IsShown() then
            CloseRecsMenus()
            return
        end
        CloseRecsMenus()
        RefreshMenuSelection()
        menu:ClearAllPoints()
        menu:SetPoint("TOPLEFT", self, "BOTTOMLEFT", 0, -2)
        menu:Show()
    end)
    b:SetScript("OnEnter", function(self)
        if menu:IsShown() then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine(tip, 1, 1, 1)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)

    GSI_UI:SkinButton(b, Label(), "SECONDARY")
    b.arrow = GSI_UI:CreateChevron(b, 14)
    b.arrow:SetPoint("RIGHT", b, "RIGHT", -6, 0)
    b:Refresh()
    return b
end

function GSI_UI:DrawRecommendations(parent)
    local T = self.THEME
    local st = State()

    local title = self:CreateText(parent, "TITLE", L["RECOMMENDATIONS"], "LEFT")
    title:SetPoint("TOPLEFT", 16, -16)
    local sub = self:CreateText(parent, "SMALL", L["Gear you can get in WoW Forever that beats what you wear, scored for your spec, and where it comes from."], "LEFT")
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
    sub:SetPoint("RIGHT", parent, "RIGHT", -20, 0)
    sub:SetWordWrap(true)

    -- Slots on the left
    parent.slotButtons = {}
    local prev
    for i, slot in ipairs(SLOTS) do
        local b = CreateFrame("Button", nil, parent)
        b:SetSize(140, 28)
        if prev then b:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -2) else b:SetPoint("TOPLEFT", sub, "BOTTOMLEFT", -2, -12) end
        b.bg = b:CreateTexture(nil, "BACKGROUND")
        b.bg:SetAllPoints()
        b.bg:SetColorTexture(1, 1, 1, 1)
        b.bg:SetVertexColor(0, 0, 0, 0)
        b.pill = b:CreateTexture(nil, "OVERLAY")
        b.pill:SetSize(self:PP(3), 20)
        b.pill:SetPoint("LEFT", 0, 0)
        b.pill:SetColorTexture(unpack(T.accent))
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetSize(22, 22)
        b.icon:SetPoint("LEFT", 6, 0)
        b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        b.text = self:CreateText(b, "BODY", slot.label, "LEFT")
        b.text:SetPoint("LEFT", b.icon, "RIGHT", 8, 0)
        b.text:SetPoint("RIGHT", b, "RIGHT", -4, 0)
        b.text:SetWordWrap(false)
        b.slot = slot
        b:SetScript("OnClick", function()
            State().slot = slot.id
            GSI_UI:UpdateRecommendations(parent, true)
        end)
        b:SetScript("OnEnter", function(self) if State().slot ~= slot.id then self.bg:SetVertexColor(1, 1, 1, 0.04) end end)
        b:SetScript("OnLeave", function(self) if State().slot ~= slot.id then self.bg:SetVertexColor(0, 0, 0, 0) end end)
        parent.slotButtons[i] = b
        prev = b
    end

    -- Filters on top of the list
    local filters = CreateFrame("Frame", nil, parent)
    filters:SetPoint("TOPLEFT", sub, "BOTTOMLEFT", 156, -12)
    filters:SetPoint("RIGHT", parent, "RIGHT", -20, 0)
    filters:SetHeight(26)
    local kindBtn = DropdownButton(filters, 170, KINDS, function() return State().kind end,
        function(v) State().kind = v; GSI_UI:UpdateRecommendations(parent, true) end, L["Where it comes from"])
    kindBtn:SetPoint("LEFT", 0, 0)
    local levelBtn = DropdownButton(filters, 170, LEVELS, function() return State().level end,
        function(v) State().level = v; GSI_UI:UpdateRecommendations(parent, true) end, L["Required level"])
    levelBtn:SetPoint("LEFT", kindBtn, "RIGHT", 6, 0)
    if parent.HookScript then
        parent:HookScript("OnHide", CloseRecsMenus)
    end
    local later = CreateFrame("CheckButton", nil, filters, "UICheckButtonTemplate")
    later:SetSize(22, 22)
    later:SetPoint("LEFT", levelBtn, "RIGHT", 6, 0)
    if self.SkinCheckbox then self:SkinCheckbox(later) end
    later.label = self:CreateText(later, "SMALL", L["Hide raids not open yet"], "LEFT")
    later.label:SetPoint("LEFT", later, "RIGHT", 2, 0)
    later:SetChecked(st.hideLater and true or false)
    later:SetScript("OnClick", function(cb)
        State().hideLater = cb:GetChecked() and true or nil
        GSI_UI:UpdateRecommendations(parent, true)
    end)
    parent.filterButtons = { kindBtn, levelBtn }

    local status = self:CreateText(parent, "SMALL", "", "LEFT")
    status:SetPoint("TOPLEFT", filters, "BOTTOMLEFT", 0, -6)
    status:SetPoint("RIGHT", parent, "RIGHT", -20, 0)
    status:SetWordWrap(false)
    parent.status = status

    local scroll = CreateFrame("ScrollFrame", "GSI_RecsScroll", parent, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", status, "BOTTOMLEFT", 0, -6)
    scroll:SetPoint("BOTTOMRIGHT", -26, 12)
    if self.SkinScrollBar then self:SkinScrollBar(scroll) end
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(540, 400)
    scroll:SetScrollChild(child)
    parent.scroll, parent.child, parent.rows = scroll, child, {}

    -- One redraw for a burst of events (item data comes in dozens at a time): recollect when the scores changed
    local updateQueued, recollectQueued = false, false
    local function QueueUpdate(recollect)
        if recollect then recollectQueued = true end
        if updateQueued then return end
        updateQueued = true
        C_Timer.After(0.15, function()
            updateQueued = false
            local re = recollectQueued
            recollectQueued = false
            if parent:IsVisible() then GSI_UI:UpdateRecommendations(parent, re) elseif re then parent.dirty = true end
        end)
    end

    -- Item data arriving, the level: the open tab follows. Gear, talent and weight changes come through the score
    -- resets below (GearSetImprover.lua and ItemData.lua reset once per burst, after the weights are updated).
    local ev = CreateFrame("Frame", nil, parent)
    for _, e in ipairs({ "GET_ITEM_INFO_RECEIVED", "PLAYER_LEVEL_UP" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    ev:SetScript("OnEvent", function(_, e)
        if e == "GET_ITEM_INFO_RECEIVED" then
            if parent:IsVisible() then QueueUpdate(false) end
        else
            ClearScores()
            QueueUpdate(true)
        end
    end)
    if not GSI_UI._recsHooked then
        GSI_UI._recsHooked = true
        local function ScoresChanged() ClearScores(); QueueUpdate(true) end
        if GSI_ItemScore and GSI_ItemScore.ResetCache then hooksecurefunc(GSI_ItemScore, "ResetCache", ScoresChanged) end
        if GSI_ItemScore and GSI_ItemScore.ResetScores then hooksecurefunc(GSI_ItemScore, "ResetScores", ScoresChanged) end
    end
end

-- A row of the list
local function Row(parent, i)
    local r = parent.rows[i]
    if r then return r end
    local T = GSI_UI.THEME
    r = CreateFrame("Button", nil, parent.child)
    r:SetSize(536, 40)
    r:RegisterForClicks("LeftButtonUp")
    local div = r:CreateTexture(nil, "ARTWORK")
    div:SetPoint("BOTTOMLEFT", 4, 0)
    div:SetPoint("BOTTOMRIGHT", -4, 0)
    div:SetHeight(GSI_UI:PP(1))
    div:SetColorTexture(1, 1, 1, 0.06)
    r.hl = r:CreateTexture(nil, "BACKGROUND")
    r.hl:SetAllPoints()
    r.hl:SetColorTexture(1, 1, 1, 0.04)
    r.hl:Hide()
    r.iconFrame = CreateFrame("Frame", nil, r)
    r.iconFrame:SetSize(30, 30)
    r.iconFrame:SetPoint("LEFT", 6, 0)
    GSI_UI:ApplyMicroBorder(r.iconFrame, T.borderSpecular)
    r.icon = r.iconFrame:CreateTexture(nil, "ARTWORK")
    r.icon:SetAllPoints()
    r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    r.name = GSI_UI:CreateText(r, "BODY", "", "LEFT")
    r.name:SetPoint("TOPLEFT", r.iconFrame, "TOPRIGHT", 8, -1)
    r.name:SetPoint("RIGHT", r, "RIGHT", -120, 0)
    r.name:SetWordWrap(false)
    r.src = GSI_UI:CreateText(r, "SMALL", "", "LEFT")
    r.src:SetPoint("BOTTOMLEFT", r.iconFrame, "BOTTOMRIGHT", 8, 1)
    r.src:SetPoint("RIGHT", r, "RIGHT", -120, 0)
    r.src:SetWordWrap(false)
    r.delta = GSI_UI:CreateText(r, "VALUE", "", "RIGHT")
    r.delta:SetPoint("TOPRIGHT", r, "TOPRIGHT", -8, -4)
    r.note = GSI_UI:CreateText(r, "SMALL", "", "RIGHT")
    r.note:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -8, 5)
    r:SetScript("OnEnter", function(self)
        self.hl:Show()
        if not self.id then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink("item:" .. self.id)
        if self.sources and #self.sources > 0 then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(L["Where it comes from"], 1, 0.82, 0)
            for _, s in ipairs(self.sources) do GameTooltip:AddLine(s, 0.9, 0.9, 0.9, true) end
        end
        if self.opens then
            GameTooltip:AddLine(string.format(L["Its raid opens on %s."], date("%d.%m.%Y", self.opens)), 1, 0.6, 0.2, true)
        end
        if self.bis then GameTooltip:AddLine(self.bis, 1, 0.5, 0, true) end
        GameTooltip:AddLine(L["Shift-click: link in chat, Ctrl-click: try on."], 0.6, 0.6, 0.6, true)
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function(self) self.hl:Hide(); GameTooltip:Hide() end)
    r:SetScript("OnClick", function(self)
        if not self.id then return end
        local _, link = GetItemInfo(self.id)
        link = link or ("item:" .. self.id)
        if IsModifiedClick and IsModifiedClick("CHATLINK") and ChatEdit_InsertLink then
            ChatEdit_InsertLink(link)
        elseif IsModifiedClick and IsModifiedClick("DRESSUP") and DressUpItemLink then
            DressUpItemLink(link)
        end
    end)
    parent.rows[i] = r
    return r
end

local function SlotByID(id)
    for _, s in ipairs(SLOTS) do if s.id == id then return s end end
    return SLOTS[1]
end

-- recollect: the slot or a filter changed (else only scores that arrived are drawn)
function GSI_UI:UpdateRecommendations(parent, recollect)
    if not parent or not parent.rows then return end
    local T = self.THEME
    local st = State()
    local slot = SlotByID(st.slot)
    if parent.dirty then recollect = true; parent.dirty = nil end

    for _, b in ipairs(parent.slotButtons) do
        local on = b.slot.id == slot.id
        b.pill:SetShown(on)
        b.bg:SetVertexColor(1, 1, 1, on and 0.06 or 0)
        b.text:SetTextColor(unpack(on and T.textPrimary or T.textSecondary))
        local link = GetInventoryItemLink("player", b.slot.id)
        local icon = link and select(5, GetItemInfoInstant(link))
        b.icon:SetTexture(icon or "Interface\\PaperDoll\\UI-Backpack-EmptySlot")
    end
    for _, fb in ipairs(parent.filterButtons or {}) do fb:Refresh() end

    local cat = LFID() and LFID().Catalog
    if not cat then
        parent.status:SetText(L["The item catalog is not loaded: restart the game client after updating GearSetImprover."])
        for _, r in ipairs(parent.rows) do r:Hide() end
        return
    end

    local guide = BiSGuide()
    if recollect or not parent.candidates or parent.candidateSlot ~= slot.id or parent.candidateGuide ~= guide then
        parent.candidates, parent.total = Collect(slot, st, guide)
        parent.candidateSlot = slot.id
        parent.candidateGuide = guide
        parent.cursor = 1
    end

    -- Score a few per frame; draw what is known
    local pending = 0
    local function Pass()
        local done = 0
        for _, c in ipairs(parent.candidates) do
            if c.gsi == nil then
                local s = Score(c.id)
                if s == nil then
                    pending = pending + 1
                else
                    c.gsi = s
                    done = done + 1
                    if done >= PER_TICK then break end
                end
            end
        end
        return done
    end
    if Pass() >= PER_TICK and not parent.ticking then
        parent.ticking = true
        C_Timer.After(0, function()
            parent.ticking = nil
            if parent:IsVisible() then GSI_UI:UpdateRecommendations(parent, false) end
        end)
    end

    -- Rows: the items of the spec's BiS list for the slot first, in its order (tier, then place), then the rest by
    -- GSI gain; those still loading are left out until they are scored.
    local scored, loading = {}, 0
    for _, c in ipairs(parent.candidates) do
        if c.gsi then
            scored[#scored + 1] = c
        elseif c.gsi == nil then
            loading = loading + 1
        end
    end
    table.sort(scored, function(a, b)
        if a.bisPos or b.bisPos then
            if not a.bisPos then return false end
            if not b.bisPos then return true end
            if a.bisTier ~= b.bisTier then return a.bisTier < b.bisTier end
            if a.bisPos ~= b.bisPos then return a.bisPos < b.bisPos end
        end
        return a.gsi.delta > b.gsi.delta
    end)
    local ups = 0
    for _, c in ipairs(scored) do if c.gsi.delta > 0 then ups = ups + 1 end end

    local slotName = slot.label
    local text = string.format(L["%s: %d items for you in WoW Forever, %d better than what you wear among the best %d."],
        slotName, parent.total or 0, ups, #parent.candidates)
    if loading > 0 then text = text .. " " .. string.format(L["Loading %d items..."], loading) end
    parent.status:SetText(text)

    local y = 0
    local n = math.min(#scored, SHOWN)
    for i = 1, n do
        local c = scored[i]
        local r = Row(parent, i)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 0, -y)
        r.id, r.opens = c.id, c.opens
        local name, _, quality = GetItemInfo(c.id)
        local _, _, _, _, icon = GetItemInfoInstant(c.id)
        r.icon:SetTexture(icon)
        local qc = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality or c.entry.q or 1]
        r.name:SetText(name or ("#" .. c.id))
        if qc then r.name:SetTextColor(qc.r, qc.g, qc.b) end
        -- sources: the first one on the row, all of them in the tooltip
        local lines = {}
        for _, s in ipairs(c.src or {}) do lines[#lines + 1] = SourceText(cat, s) end
        if #lines == 0 then lines[1] = L["World drop or unknown source"] end
        r.sources = lines
        r.src:SetText(lines[1] .. ((#lines > 1) and string.format(" |cff888888(+%d)|r", #lines - 1) or ""))
        local d = c.gsi.delta
        local pct = (c.gsi.base and c.gsi.base > 0) and string.format(" |cff888888(%+.0f%%)|r", d / c.gsi.base * 100) or ""
        if d > 0 then
            r.delta:SetText(string.format("|cff33ff33%+.1f|r%s", d, pct))
        else
            r.delta:SetText(string.format("|cff888888%+.1f|r", d))
        end
        local note = string.format(L["Level %d"], c.entry.r or 0)
        if c.opens then note = string.format(L["from %s"], date("%d.%m", c.opens)) .. "  " .. note end
        r.bis = nil
        if c.bisPos then
            local label, line = BiSTexts(c.bisPos, c.bisTier, c.bisPct, c.bisSrc, c.bisSimmed)
            note = string.format("|cff%s%s|r  %s", BIS_COLORS[c.bisTier] or "888888", label, note)
            r.bis = line
        end
        r.note:SetText(note)
        r:Show()
        y = y + 42
    end
    for i = n + 1, #parent.rows do parent.rows[i]:Hide() end
    parent.child:SetHeight(math.max(y, 10))
end
