-- Headless window check (Lua 5.1, no game): loads every file of the TOC against a stand-in for the
-- client, logs in, opens the main window and walks through its tabs and the pages of the Settings
-- tab, then puts old gear into the bags and fills the Clean-up list with it. The first locale runs
-- once more with the Blizzard window style saved, so both branches of the skin functions are run.
--   lua5.1 tools/check/ui.lua [locale ...]        from the repository root; no locale: enUS and ruRU
--
-- What it catches: a Lua error at load, at login, or while a tab is built, filled, clicked or its
-- sliders are moved (a nil call, a missing helper, a text formatted with the wrong arguments). The
-- window swallows most errors in game (RefreshPanel runs the tabs in pcall), so here every pcall
-- that fails with a Lua runtime error is reported too.
-- What it cannot catch: anything visual (sizes, anchors, overlaps, fonts, textures) and anything that
-- depends on what the real client returns. The client here is a stand-in: frames accept every method,
-- the API list comes from tools/luacheck/wow_forever.lua, and only the calls the addon needs an answer
-- from are answered (STUBS below). A new unguarded call may need a line there.

local TOC = "GearSetImprover.toc"
local DEFAULT_LOCALES = { "enUS", "ruRU" }
local unpack = unpack or table.unpack

local problems = {}
local stage = "start"
local function problem(msg)
    problems[#problems + 1] = string.format("[%s] %s", stage, msg)
end

-- ---------------------------------------------------------------------------
-- Widgets: an object that takes any method. Fields the addon sets are plain fields; a name that
-- starts with a capital letter and was never set is a method (or a template's child), answered by
-- its name: Create* gives a widget, Is* false, a few Get* a number or what was stored.
-- ---------------------------------------------------------------------------
local Widget = {}
local created = {}   -- every widget, in creation order
local named = {}     -- global name -> widget

local function newWidget(kind, name, parent)
    local w = setmetatable({}, Widget)
    rawset(w, "__kind", kind or "Frame")
    rawset(w, "__name", name)
    rawset(w, "__parent", parent)
    rawset(w, "__shown", true)
    rawset(w, "__scripts", {})
    rawset(w, "__events", {})
    rawset(w, "__attr", {})
    created[#created + 1] = w
    if type(name) == "string" then
        named[name] = w
        rawset(_G, name, w)
    end
    return w
end

local function fire(w, script, ...)
    local fn = rawget(w, "__scripts")[script]
    if fn then return fn(w, ...) end
end

local function isVisible(w)
    while w do
        if not rawget(w, "__shown") then return false end
        w = rawget(w, "__parent")
    end
    return true
end

local function setShown(w, shown)
    shown = shown and true or false
    if rawget(w, "__shown") == shown then return end
    rawset(w, "__shown", shown)
    fire(w, shown and "OnShow" or "OnHide")
end

local METHODS = {
    Show = function(w) setShown(w, true) end,
    Hide = function(w) setShown(w, false) end,
    SetShown = function(w, shown) setShown(w, shown) end,
    IsShown = function(w) return rawget(w, "__shown") end,
    IsVisible = function(w) return isVisible(w) end,
    SetScript = function(w, script, fn) rawget(w, "__scripts")[script] = fn end,
    GetScript = function(w, script) return rawget(w, "__scripts")[script] end,
    HasScript = function() return true end,
    HookScript = function(w, script, fn)
        local scripts = rawget(w, "__scripts")
        local old = scripts[script]
        scripts[script] = old and function(...) old(...); return fn(...) end or fn
    end,
    RegisterEvent = function(w, event) rawget(w, "__events")[event] = true end,
    RegisterUnitEvent = function(w, event) rawget(w, "__events")[event] = true end,
    UnregisterEvent = function(w, event) rawget(w, "__events")[event] = nil end,
    UnregisterAllEvents = function(w) rawset(w, "__events", {}) end,
    IsEventRegistered = function(w, event) return rawget(w, "__events")[event] or false end,
    SetParent = function(w, parent) rawset(w, "__parent", parent) end,
    GetParent = function(w) return rawget(w, "__parent") end,
    GetName = function(w) return rawget(w, "__name") end,
    GetObjectType = function(w) return rawget(w, "__kind") end,
    IsObjectType = function(w, kind) return rawget(w, "__kind") == kind end,
    SetText = function(w, text) rawset(w, "__text", text) end,
    SetFormattedText = function(w, fmt, ...) rawset(w, "__text", string.format(fmt, ...)) end,
    GetText = function(w) return rawget(w, "__text") end,
    SetChecked = function(w, checked) rawset(w, "__checked", checked and true or false) end,
    GetChecked = function(w) return rawget(w, "__checked") or false end,
    -- a slider tells its script when its value changes, as the client does
    SetValue = function(w, value)
        local changed = rawget(w, "__value") ~= value
        rawset(w, "__value", value)
        if changed and rawget(w, "__kind") == "Slider" then fire(w, "OnValueChanged", value, false) end
    end,
    GetValue = function(w) return rawget(w, "__value") or 0 end,
    SetMinMaxValues = function(w, lo, hi) rawset(w, "__min", lo); rawset(w, "__max", hi) end,
    GetMinMaxValues = function(w) return rawget(w, "__min") or 0, rawget(w, "__max") or 100 end,
    SetAttribute = function(w, key, value) rawget(w, "__attr")[key] = value end,
    GetAttribute = function(w, key) return rawget(w, "__attr")[key] end,
    SetEnabled = function(w, on) rawset(w, "__disabled", not on) end,
    Enable = function(w) rawset(w, "__disabled", false) end,
    Disable = function(w) rawset(w, "__disabled", true) end,
    IsEnabled = function(w) return not rawget(w, "__disabled") end,
    Click = function(w, button) fire(w, "PreClick", button or "LeftButton", false); fire(w, "OnClick", button or "LeftButton", false); fire(w, "PostClick", button or "LeftButton", false) end,
    -- a text or font object tells the font it was given, as the client does
    SetFont = function(w, path, size, flags) rawset(w, "__font", { path, size, flags }); return true end,
    GetFont = function(w)
        local f = rawget(w, "__font")
        if f then return f[1], f[2], f[3] end
        return "Fonts\\FRIZQT__.TTF", 12, ""
    end,
    GetTextColor = function() return 1, 1, 1, 1 end,
    GetVertexColor = function() return 1, 1, 1, 1 end,
    GetBackdropColor = function() return 0, 0, 0, 1 end,
    GetBackdropBorderColor = function() return 0, 0, 0, 1 end,
    GetFrameStrata = function() return "MEDIUM" end,
    GetNumPoints = function() return 0 end,
    GetNumChildren = function() return 0 end,
    GetNumRegions = function() return 0 end,
    GetChildren = function() end,
    GetRegions = function() end,
    GetPoint = function() end,
    GetCenter = function() return 400, 300 end,
    GetCursorPosition = function() return 0 end,
    GetID = function() return 0 end,
    NumLines = function() return 0 end,
    GetItem = function() end,
    GetSpell = function() end,
    GetUnit = function() end,
    GetOwner = function() end,
    GetAnchorType = function() end,
    GetTexture = function() end,
    GetAtlas = function() end,
    SetTexture = function() return true end,
}
-- Methods that answer with a number
for _, name in ipairs({ "GetWidth", "GetHeight", "GetStringWidth", "GetStringHeight", "GetUnboundedStringWidth",
    "GetWrappedWidth", "GetLineHeight", "GetFrameLevel", "GetEffectiveScale", "GetScale", "GetAlpha",
    "GetEffectiveAlpha", "GetLeft", "GetRight", "GetTop", "GetBottom", "GetVerticalScroll",
    "GetHorizontalScroll", "GetVerticalScrollRange", "GetHorizontalScrollRange", "GetNumLines",
    "GetNumLetters", "GetCursorPosition", "GetValueStep", "GetSpacing", "GetDrawLayer", "GetTextWidth",
    "GetTextHeight", "GetMaxLines", "GetFontHeight", "GetRotation", "GetFacing", "GetModelScale" }) do
    METHODS[name] = METHODS[name] or function() return 100 end
end
METHODS.GetScale = function() return 1 end
METHODS.GetEffectiveScale = function() return 1 end
METHODS.GetAlpha = function() return 1 end
METHODS.GetFrameLevel = function() return 1 end
METHODS.GetSize = function() return 100, 100 end

-- A method (or a template's child) the addon asked for by name
local memberCache = {}
local function member(name)
    local m = memberCache[name]
    if m then return m end
    local fn = METHODS[name]
    if not fn then
        if name:find("^Create") or name:find("^Get%u%l+Texture$") or name == "GetFontString"
            or name == "GetThumbTexture" or name == "GetScrollChild" or name == "GetAnimationGroups" then
            fn = function(w) return newWidget(name, nil, w) end
        elseif name:find("^Is") or name:find("^Has") or name:find("^Can") then
            fn = function() return false end
        else
            fn = function() end
        end
    end
    -- callable (a method) and indexable (a child such as .Text or .ScrollBar)
    m = setmetatable({}, { __call = function(_, ...) return fn(...) end, __index = Widget.__index })
    rawset(m, "__shown", true)
    rawset(m, "__scripts", {})
    rawset(m, "__events", {})
    rawset(m, "__attr", {})
    memberCache[name] = m
    return m
end

Widget.__call = function() end
Widget.__index = function(_, key)
    -- a GSI... field is the addon's own mark on a frame (button.GSIRatingOverlay): nil until it is set
    if type(key) == "string" and key:find("^%u") and not key:find("^GSI") then
        return member(key)
    end
    return nil
end

-- ---------------------------------------------------------------------------
-- The client's globals
-- ---------------------------------------------------------------------------
local timers = {}
local now = 1000
-- What a run changes about the player while it goes: the backpack (slot -> item id) and the spells known
local bagItems = {}
local knownSpells = {}

local function fakeLink(id)
    return string.format("|cff0070dd|Hitem:%d::::::::60:::::|h[Test item %d]|h|r", id, id)
end
local EQUIP_LOC = { [1] = "INVTYPE_HEAD", [2] = "INVTYPE_NECK", [3] = "INVTYPE_SHOULDER", [5] = "INVTYPE_CHEST",
    [6] = "INVTYPE_WAIST", [7] = "INVTYPE_LEGS", [8] = "INVTYPE_FEET", [9] = "INVTYPE_WRIST", [10] = "INVTYPE_HAND",
    [11] = "INVTYPE_FINGER", [13] = "INVTYPE_TRINKET", [15] = "INVTYPE_CLOAK", [16] = "INVTYPE_2HWEAPON" }
local function itemId(item)
    if type(item) == "number" then return item end
    if type(item) == "string" then return tonumber(item:match("item:(%d+)")) or tonumber(item) end
end
-- Items 10001..10018 are the worn ones (10000 + slot); 20000 + slot sit in the bags, plate like the
-- worn ones. The player is a warrior, so 30000 + slot (white cloth) is armor lighter than his own and
-- 40000 + slot (a wand) is nothing he can use. 50000 + slot is a one-hand sword, for the weapons'
-- temporary enchantments (only below 50100: the catalog's items keep what they are). SET_ITEM + set ID
-- * 100 + slot is plate as the bag items are, a piece of that item set (the 16th value of GetItemInfo).
local SET_ITEM = 1000000
-- The gear catalog's items (LibForeverItemData) while a check needs them as they are, else nil: an ID of the catalog
-- then answers with its own slot, type and levels
local realItems
local CATALOG_LOC = { "INVTYPE_HEAD", "INVTYPE_NECK", "INVTYPE_SHOULDER", "INVTYPE_CLOAK", "INVTYPE_CHEST", "INVTYPE_WRIST",
    "INVTYPE_HAND", "INVTYPE_WAIST", "INVTYPE_LEGS", "INVTYPE_FEET", "INVTYPE_FINGER", "INVTYPE_TRINKET" }
local CATALOG_HAND = { "INVTYPE_WEAPONMAINHAND", "INVTYPE_WEAPON", "INVTYPE_WEAPONOFFHAND", "INVTYPE_2HWEAPON" }
-- the client's weapon subclass by wowsims' weapon type: one-handed, two-handed
local CATALOG_WEAPON = { { 0, 1 }, { 15, 15 }, { 13, 13 }, { 4, 5 }, nil, { 6, 6 }, nil, { 10, 10 }, { 7, 8 } }
local CATALOG_RANGED = { 2, 18, 3, 16, 19 }
local CATALOG_RELIC = { [6] = 8, [7] = 7, [8] = 9 }
local function catalogInfo(id, e)
    local loc, class, subclass = CATALOG_LOC[e.t], 4, e.a or 0
    if e.t == 13 then
        loc = CATALOG_HAND[e.h]
        local weapon = CATALOG_WEAPON[e.w or 0]
        if e.w == 7 then
            loc, subclass = "INVTYPE_SHIELD", 6
        elseif weapon then
            class, subclass = 2, weapon[e.h == 4 and 2 or 1]
        else
            loc, subclass = "INVTYPE_HOLDABLE", 0
        end
    elseif e.t == 14 and CATALOG_RELIC[e.rw] then
        loc, subclass = "INVTYPE_RELIC", CATALOG_RELIC[e.rw]
    elseif e.t == 14 then
        loc, class, subclass = e.rw == 1 and "INVTYPE_RANGED" or "INVTYPE_RANGEDRIGHT", 2, CATALOG_RANGED[e.rw]
    end
    return "Catalog item " .. id, fakeLink(id), e.q, e.l, e.r or 0, "Gear", "Gear", 1, loc, 134400, 12345, class, subclass,
        1, 0, e.set
end
local function itemInfo(item)
    local id = itemId(item)
    if not id then return end
    if realItems and realItems[id] then return catalogInfo(id, realItems[id]) end
    local loc = EQUIP_LOC[id % 100] or "INVTYPE_HEAD"
    if id >= SET_ITEM then
        return "Test set item " .. id, fakeLink(id), 3, 60, 55, "Armor", "Plate", 1, loc, 134400, 12345, 4, 4,
            1, 0, math.floor((id - SET_ITEM) / 100)
    elseif id >= 50000 and id < 50100 then
        return "Test sword " .. id, fakeLink(id), 3, 60, 55, "Weapon", "One-Handed Swords", 1, "INVTYPE_WEAPON", 134400, 12345, 2, 7
    elseif id >= 40000 then
        return "Test wand " .. id, fakeLink(id), 3, 60, 55, "Weapon", "Wands", 1, "INVTYPE_RANGEDRIGHT", 134400, 12345, 2, 19
    elseif id >= 30000 then
        return "Test cloth " .. id, fakeLink(id), 1, 60, 55, "Armor", "Cloth", 1, loc, 134400, 12345, 4, 1
    end
    return "Test item " .. id, fakeLink(id), 3, 60, 55, "Armor", "Plate", 1, loc, 134400, 12345, 4, 4
end
-- What is on an item: the worn ones have more of it than anything in the bags, so the plate there
-- scores worse than what is worn
local statsNow   -- a check's own stats (item) while it needs them, else nil: the addon keeps itemStats from load
local function itemStats(item)
    if statsNow then return statsNow(item) end
    local id = itemId(item)
    if id then return { ITEM_MOD_STRENGTH_SHORT = (id < 20000) and 40 or 10 } end
end

local STUBS = {
    GetLocale = function() return "enUS" end,   -- replaced per run
    GetTime = function() return now end,
    GetTimePreciseSec = function() return now end,
    debugprofilestop = function() return now * 1000 end,
    time = os.time,
    date = os.date,
    GetBuildInfo = function() return "1.60.1", "71139", "Jan 1 2026", 16001 end,
    GetRealmName = function() return "Test" end,
    UnitName = function() return "Tester" end,
    UnitClass = function() return "Warrior", "WARRIOR", 1 end,
    UnitRace = function() return "Human", "Human", 1 end,
    UnitLevel = function() return 60 end,
    UnitGUID = function() return "Player-1-00000001" end,
    UnitFactionGroup = function() return "Alliance", "Alliance" end,
    UnitExists = function() return false end,
    UnitSex = function() return 2 end,
    InCombatLockdown = function() return false end,
    IsShiftKeyDown = function() return false end,
    IsControlKeyDown = function() return false end,
    IsAltKeyDown = function() return false end,
    IsModifiedClick = function() return false end,
    GetCursorPosition = function() return 0, 0 end,
    GetScreenWidth = function() return 1920 end,
    GetScreenHeight = function() return 1080 end,
    GetPhysicalScreenSize = function() return 1920, 1080 end,
    GetNumAddOns = function() return 0 end,
    IsAddOnLoaded = function() return false end,
    GetAddOnMetadata = function() return "0.0.0" end,
    GetInventoryItemLink = function(_, slot) if EQUIP_LOC[slot] then return fakeLink(10000 + slot) end end,
    GetInventoryItemID = function(_, slot) if EQUIP_LOC[slot] then return 10000 + slot end end,
    GetInventoryItemTexture = function(_, slot) if EQUIP_LOC[slot] then return 134400 end end,
    GetInventoryItemQuality = function(_, slot) if EQUIP_LOC[slot] then return 3 end end,
    GetInventorySlotInfo = function(token) return 1, "Interface\\PaperDoll\\UI-PaperDoll-Slot-" .. tostring(token) end,
    GetItemInfo = itemInfo,
    GetItemInfoInstant = function(item)
        local name, _, _, _, _, class, subclass, _, loc, icon, _, classID, subClassID = itemInfo(item)
        if name then return itemId(item), class, subclass, loc, icon, classID, subClassID end
    end,
    GetItemStats = itemStats,
    GetItemIcon = function() return 134400 end,
    GetItemQualityColor = function() return 0, 0.44, 0.87, "ff0070dd" end,
    GetItemCount = function() return 1 end,
    GetNumMacros = function() return 3, 2 end,
    GetMacroInfo = function() end,
    GetMacroIndexByName = function() return 0 end,
    GetNumTalentTabs = function() return 3 end,
    GetNumTalentGroups = function() return 1 end,
    GetActiveTalentGroup = function() return 1 end,
    GetNumSpecGroups = function() return 1 end,
    GetActiveSpecGroup = function() return 1 end,
    GetMoney = function() return 0 end,
    GetCoinTextureString = function(n) return tostring(n) end,
    GetMerchantNumItems = function() return 0 end,
    GetNumSkillLines = function() return 0 end,
    GetNumSpellTabs = function() return 0 end,
    IsSpellKnown = function(id) return knownSpells[id] or false end,
    IsPlayerSpell = function() return false end,
    GetUnitSpeed = function() return 0 end,
    IsEquippableItem = function() return true end,
    IsInInstance = function() return false, "none" end,
    PlaySound = function() end,
    PlaySoundFile = function() end,
    hooksecurefunc = function() end,
    issecurevariable = function() return true end,
    securecallfunction = function(fn, ...) return fn(...) end,
    geterrorhandler = function() return function() end end,   -- what reaches it was reported where it happened
    seterrorhandler = function() end,
    strsplit = function(sep, text, limit)
        local out, from = {}, 1
        while true do
            local a, b = string.find(text, sep, from, true)
            if not a or (limit and #out + 1 >= limit) then break end
            out[#out + 1] = string.sub(text, from, a - 1)
            from = b + 1
        end
        out[#out + 1] = string.sub(text, from)
        return unpack(out)
    end,
    strjoin = function(sep, ...) return table.concat({ ... }, sep) end,
    strtrim = function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end,
    strlen = string.len, strlower = string.lower, strupper = string.upper, strrep = string.rep,
    strmatch = string.match, strfind = string.find, strsub = string.sub, strbyte = string.byte,
    strchar = string.char, gsub = string.gsub, gmatch = string.gmatch, format = string.format,
    tinsert = table.insert, tremove = table.remove, sort = table.sort, wipe = function(t) for k in pairs(t) do t[k] = nil end return t end,
    tContains = function(t, v) for _, x in pairs(t) do if x == v then return true end end return false end,
    CopyTable = function(t) local c = {} for k, v in pairs(t) do c[k] = v end return c end,
    floor = math.floor, ceil = math.ceil, abs = math.abs, max = math.max, min = math.min,
    Round = function(x) return math.floor(x + 0.5) end,
    Clamp = function(x, lo, hi) return math.max(lo, math.min(hi, x)) end,
    CreateColor = function(r, g, b, a) return { r = r, g = g, b = b, a = a, GetRGB = function() return r, g, b end, GetRGBA = function() return r, g, b, a end } end,
    CreateFrame = function(kind, name, parent) return newWidget(kind, name, parent) end,
    CreateFont = function(name) return newWidget("Font", name) end,
    Mixin = function(obj) return obj end,
    BackdropTemplateMixin = {},
    INVSLOT_HEAD = 1, INVSLOT_NECK = 2, INVSLOT_SHOULDER = 3, INVSLOT_BODY = 4, INVSLOT_CHEST = 5,
    INVSLOT_WAIST = 6, INVSLOT_LEGS = 7, INVSLOT_FEET = 8, INVSLOT_WRIST = 9, INVSLOT_HAND = 10,
    INVSLOT_FINGER1 = 11, INVSLOT_FINGER2 = 12, INVSLOT_TRINKET1 = 13, INVSLOT_TRINKET2 = 14,
    INVSLOT_BACK = 15, INVSLOT_MAINHAND = 16, INVSLOT_OFFHAND = 17, INVSLOT_RANGED = 18,
    INVSLOT_TABARD = 19, INVSLOT_FIRST_EQUIPPED = 1, INVSLOT_LAST_EQUIPPED = 19,
    NUM_BAG_SLOTS = 4, NUM_TOTAL_EQUIPPED_BAG_SLOTS = 5, NUM_BANKBAGSLOTS = 7, BANK_CONTAINER = -1, BACKPACK_CONTAINER = 0,
    MAX_PLAYER_LEVEL = 60, MAX_ACCOUNT_MACROS = 120, MAX_CHARACTER_MACROS = 18,
    MERCHANT_ITEMS_PER_PAGE = 10, LOOTFRAME_NUMBUTTONS = 4,
    LE_ITEM_QUALITY_COMMON = 1, WOW_PROJECT_ID = 2, WOW_PROJECT_CLASSIC = 2, WOW_PROJECT_MAINLINE = 1,
    RAID_CLASS_COLORS = setmetatable({}, { __index = function() return { r = 0.78, g = 0.61, b = 0.43, colorStr = "ffc79c6e" } end }),
    ITEM_QUALITY_COLORS = setmetatable({}, { __index = function() return { r = 0, g = 0.44, b = 0.87, hex = "|cff0070dd" } end }),
    StaticPopupDialogs = {}, SlashCmdList = {}, UISpecialFrames = {},
    SOUNDKIT = setmetatable({}, { __index = function() return 856 end }),
    Enum = setmetatable({}, { __index = function(t, k) local v = setmetatable({}, { __index = function() return 0 end }); rawset(t, k, v); return v end }),
}
STUBS.C_Timer = {
    After = function(delay, fn) timers[#timers + 1] = { at = now + (delay or 0), fn = fn } end,
    NewTimer = function(delay, fn)
        local t = { at = now + (delay or 0), fn = fn }
        function t:Cancel() self.cancelled = true end
        function t:IsCancelled() return self.cancelled or false end
        timers[#timers + 1] = t
        return t
    end,
    NewTicker = function() return { Cancel = function() end, IsCancelled = function() return true end } end,
}
STUBS.C_Item = {
    GetItemInfo = itemInfo,
    GetItemInfoInstant = STUBS.GetItemInfoInstant,
    GetItemIconByID = function() return 134400 end,
    GetItemQualityColor = STUBS.GetItemQualityColor,
    GetItemCount = function() return 1 end,
    GetItemStats = itemStats,
    IsEquippableItem = function() return true end,
    DoesItemExistByID = function() return true end,
    GetDetailedItemLevelInfo = function() return 60 end,
    RequestLoadItemDataByID = function() end,
}
-- The backpack holds what bagItems says (nothing, most of the time); the other bags are empty
STUBS.C_Container = {
    GetContainerNumSlots = function(bag) return bag == 0 and #bagItems or 0 end,
    GetContainerNumFreeSlots = function() return 0, 0 end,
    GetContainerItemLink = function(bag, slot)
        local item = bag == 0 and bagItems[slot]
        if type(item) == "string" then return item end
        if item then return fakeLink(item) end
    end,
    GetContainerItemID = function(bag, slot)
        local item = bag == 0 and bagItems[slot]
        if item then return itemId(item) end
    end,
}
STUBS.C_AddOns = {
    GetAddOnMetadata = function() return "0.0.0" end,
    IsAddOnLoaded = function() return false end,
    GetNumAddOns = function() return 0 end,
}
STUBS.C_EquipmentSet = {
    GetEquipmentSetIDs = function() return {} end,
    GetNumEquipmentSets = function() return 0 end,
    GetEquipmentSetID = function() end,
    GetEquipmentSetInfo = function() end,
    CanUseEquipmentSets = function() return true end,
}

-- The names the client has (tools/luacheck/wow_forever.lua): one that is not answered above exists
-- but answers nothing; an ALL_CAPS name is a text constant; a name the client lacks is nil.
local clientNames, clientSpaces = {}, {}
do
    local chunk = loadfile("tools/luacheck/wow_forever.lua")
    local std = chunk and chunk() or { read_globals = {} }
    for k, v in pairs(std.read_globals or {}) do
        if type(k) == "number" then
            clientNames[v] = true
        else
            clientNames[k] = true
            clientSpaces[k] = v.fields or {}
        end
    end
    for _, extra in ipairs({ std.globals or {} }) do
        for k, v in pairs(extra) do clientNames[type(k) == "number" and v or k] = true end
    end
end

-- The list was dumped from a client with addons loaded: their globals are not the client's
local OTHER_ADDONS = { LibStub = true, EllesmereUI = true, ElvUI = true, Baganator = true, CCS = true,
    option = true, CUSTOM_CLASS_COLORS = true, TradeSkillMaster = true, Auctionator = true }
local function notTheClients(name)
    return OTHER_ADDONS[name] or name:find("^GSI") or name:find("^GearSetImprover") or name:find("^EUI_")
        or name:find("^SLASH_GSI") or name:find("^SLASH_GEARSET") or name:find("^Lib%u") or name:find("^TSM")
end

local luaGlobals = {}
for k in pairs(_G) do luaGlobals[k] = true end

local function installGlobals()
    for k in pairs(_G) do
        if not luaGlobals[k] then rawset(_G, k, nil) end
    end
    for k, v in pairs(STUBS) do rawset(_G, k, v) end
    setmetatable(_G, { __index = function(t, name)
        if type(name) ~= "string" or not clientNames[name] or notTheClients(name) then return nil end
        local value
        if clientSpaces[name] then
            -- a namespace (C_Something): its functions exist and answer nothing
            value = {}
            for _, field in ipairs(clientSpaces[name]) do value[field] = function() end end
        elseif name:find("^NUM_") or name:find("^MAX_") or name:find("^MIN_") or name:find("^LE_") then
            value = 10
        elseif name:find("^[%u%d_]+$") then
            value = name
        else
            -- a function, a frame or a mixin: something that can be called and indexed, and is not shown
            value = newWidget("Global", name)
            rawset(value, "__shown", false)
        end
        rawset(t, name, value)
        return value
    end })
    -- A namespace answered in part above: the client's other functions of it exist too
    for name, fields in pairs(clientSpaces) do
        local have = rawget(_G, name)
        if type(have) == "table" then
            for _, field in ipairs(fields) do
                if have[field] == nil then have[field] = function() end end
            end
        end
    end
end

-- Errors a pcall swallowed: the addon guards whole tab updates with pcall, so a Lua runtime error
-- in one would pass unnoticed in game. An error raised in the addon's own Lua names its file and
-- line (a nil call, a bad argument to format); what a client function refuses has no such prefix.
local realPcall = pcall
local function watchedPcall(fn, ...)
    local res = { realPcall(fn, ...) }
    if not res[1] and type(res[2]) == "string" and res[2]:find("^[%w_/%.%-]+%.lua:%d+: ") then
        problem("swallowed by pcall: " .. res[2])
    end
    return unpack(res)
end

local function runTimers()
    local rounds = 0
    while #timers > 0 and rounds < 2000 do
        rounds = rounds + 1
        local due = timers
        timers = {}
        table.sort(due, function(a, b) return a.at < b.at end)
        for _, t in ipairs(due) do
            if not t.cancelled then
                if t.at > now then now = t.at end
                local ok, err = xpcall(t.fn, debug.traceback)
                if not ok then problem("timer: " .. tostring(err)) end
            end
        end
    end
    if #timers > 0 then problem("timers never ran dry") end
end

-- Calls OnEvent of every frame registered for the event, with the event's payload. In Lua 5.1
-- xpcall passes no arguments to the function it calls, so the payload (nils included) reaches the
-- handler through the closure.
local function fireEvent(event, ...)
    local args, nargs = { ... }, select("#", ...)
    local n = #created
    for i = 1, n do
        local w = created[i]
        if rawget(w, "__events")[event] then
            local fn = rawget(w, "__scripts").OnEvent
            if fn then
                local ok, err = xpcall(function() fn(w, event, unpack(args, 1, nargs)) end, debug.traceback)
                if not ok then problem(event .. ": " .. tostring(err)) end
            end
        end
    end
end

-- The files the client loads for a language, in order
local function tocFiles(locale)
    local files = {}
    for line in io.lines(TOC) do
        line = line:gsub("\r$", ""):gsub("^%s+", ""):gsub("%s+$", "")
        if line ~= "" and line:sub(1, 1) ~= "#" then
            local path, cond = line:match("^(.-)%s*%[AllowLoadTextLocale%s+([^%]]+)%]$")
            path = path or line
            local allowed = true
            if cond then
                allowed = false
                for l in cond:gmatch("%a+") do
                    if l == locale then allowed = true end
                end
            end
            if allowed then
                path = path:gsub("\\", "/")
                if path:match("%.xml$") then
                    local dir = path:match("^(.*)/[^/]+$")
                    for xmlLine in io.lines(path) do
                        local script = xmlLine:match('<Script%s+file="([^"]+)"')
                        if script then files[#files + 1] = dir .. "/" .. script:gsub("\\", "/") end
                    end
                else
                    files[#files + 1] = path
                end
            end
        end
    end
    return files
end

local function try(what, fn, ...)
    local ok, err = xpcall(fn, debug.traceback, ...)
    if not ok then problem(what .. ": " .. tostring(err)) end
    return ok
end

local function isInside(w, frame)
    while w do
        if w == frame then return true end
        w = rawget(w, "__parent")
    end
    return false
end

-- Clicks every button made since widget number `from` that is on screen, and moves every slider
-- to both ends and back. With `inside`, only what is on that frame.
local function clickNew(from, what, inside)
    local clicked = 0
    for i = from + 1, #created do
        local w = created[i]
        local scripts = rawget(w, "__scripts")
        local onScreen = isVisible(w) and not rawget(w, "__disabled") and (not inside or isInside(w, inside))
        if onScreen and rawget(w, "__kind") == "Slider" and scripts.OnValueChanged then
            local lo, hi = w:GetMinMaxValues()
            local was = w:GetValue()
            for _, value in ipairs({ lo, hi, was }) do
                try(what .. ": slider at " .. tostring(value), function() w:SetValue(value) end)
            end
            runTimers()
        end
        if (scripts.OnClick or scripts.PostClick) and onScreen then
            clicked = clicked + 1
            -- a checkbox is ticked and unticked again: both branches of its handler run, its state stays
            local times = rawget(w, "__kind") == "CheckButton" and 2 or 1
            for _ = 1, times do
                if times == 2 then rawset(w, "__checked", not rawget(w, "__checked")) end
                try(what .. ": click on \"" .. tostring(rawget(w, "__text") or rawget(w, "__name") or "?") .. "\"", function()
                    if scripts.PreClick then scripts.PreClick(w, "LeftButton", false) end
                    if scripts.OnClick then scripts.OnClick(w, "LeftButton", false) end
                    if scripts.PostClick then scripts.PostClick(w, "LeftButton", false) end
                end)
            end
            try(what .. ": hover", function()
                if scripts.OnEnter then scripts.OnEnter(w) end
                if scripts.OnLeave then scripts.OnLeave(w) end
            end)
            runTimers()
        end
    end
    return clicked
end

local TABS = {
    { id = "GEAR",    draw = "DrawGear",            update = "UpdateGear" },
    { id = "RECS",    draw = "DrawRecommendations", update = "UpdateRecommendations" },
    { id = "WEIGHTS", draw = "DrawWeights",         update = "UpdateWeights" },
    { id = "MACROS",  draw = "DrawMacros",          update = "UpdateMacros" },
    { id = "JUNK",    draw = "DrawJunk",            update = "UpdateJunkList" },
    -- its pages are built when they are first opened: each is opened and clicked on its own
    { id = "SETTINGS", draw = "DrawSettings",       update = "UpdateSettings",
      open = "OpenSettingsPage", pages = { "GENERAL", "LOOK", "RATING", "TOASTS", "CLEANUP" } },
}

-- style: the window style saved before login ("blizzard"); without it the addon starts in its own, Flat
local function run(locale, style)
    local label = style and (locale .. " " .. style) or locale
    created, named, memberCache, timers = {}, {}, {}, {}
    bagItems, knownSpells = {}, {}
    installGlobals()
    STUBS.GetLocale = function() return locale end
    rawset(_G, "GetLocale", STUBS.GetLocale)
    rawset(_G, "pcall", watchedPcall)
    rawset(_G, "print", function() end)
    newWidget("Frame", "UIParent")
    newWidget("GameTooltip", "GameTooltip")
    newWidget("Frame", "Minimap")
    newWidget("Frame", "CharacterFrame")
    newWidget("Frame", "UIErrorsFrame")
    -- Lists the client keeps on its frames and the addon walks with pairs(): empty, not a stand-in
    newWidget("Frame", "QuestInfoRewardsFrame").RewardButtons = {}
    newWidget("Frame", "MapQuestInfoRewardsFrame").RewardButtons = {}

    stage = label .. " load"
    -- Every file of an addon gets the same table, as in the client
    local addonTable = {}
    for _, path in ipairs(tocFiles(locale)) do
        local chunk, err = loadfile(path)
        if not chunk then
            problem(tostring(err))
        else
            try(path, function() chunk("GearSetImprover", addonTable) end)
        end
    end
    if type(rawget(_G, "GSI_UI")) ~= "table" then
        problem("GSI_UI is missing after load")
        return
    end

    stage = label .. " login"
    -- The client has read the SavedVariables by now: the shell of the window, built Flat while the
    -- files ran, is drawn again in the saved style, and everything built later is made in it. The
    -- run with another style also has the largest text size, so every tab is built with it once.
    if style then rawset(_G, "GearSetImproverDB", { windowStyle = style, textScale = 1.4 }) end
    fireEvent("ADDON_LOADED", "GearSetImprover")
    fireEvent("PLAYER_LOGIN")
    fireEvent("PLAYER_ENTERING_WORLD", true, false)
    runTimers()
    if style and GSI_UI.style ~= style then problem("the saved window style is not in effect") end

    stage = label .. " window"
    try("open the window", function() GSI_UI:Toggle() end)
    runTimers()
    if not (GSI_UI.mainFrame and GSI_UI.mainFrame:IsShown()) then problem("the window did not open") end

    stage = label .. " window size and place"
    -- The grip resizes the window and the header moves it; both save the size and place for every
    -- character. They are put back from what is saved, whatever it holds, and Reset forgets them.
    try("resize, move and reset the window", function()
        local f = GSI_UI.mainFrame
        local saved = rawget(_G, "GearSetImproverDB")
        if not f.resizeGrip then problem("the window has no resize grip") return end
        saved.window = nil
        fire(f.resizeGrip, "OnMouseDown", "LeftButton")
        fire(f.resizeGrip, "OnMouseUp", "LeftButton")
        local w = saved.window
        if type(w) ~= "table" or not (w.width and w.height and w.left and w.top) then
            problem("resizing did not save the window's size and place")
        end
        saved.window = nil
        fire(f.header, "OnDragStart", "LeftButton")
        fire(f.header, "OnDragStop")
        if type(saved.window) ~= "table" then problem("moving did not save the window's place") end
        for _, value in ipairs({ { width = 1200, height = 800, left = 40, top = 900 },
            { width = 99999, height = -5, left = -300, top = 99999 }, { width = "wide" }, "junk" }) do
            saved.window = value
            GSI_UI:ApplyWindowGeometry()
        end
        GSI_UI:ResetWindowGeometry()
        if saved.window ~= nil then problem("Reset size and position kept the saved size and place") end
    end)

    stage = label .. " shared settings"
    -- GSI's page in the shared settings window (/daddons): it opens, every switch goes on and off,
    -- and the values are the ones they were
    try("shared settings", function()
        local shared = rawget(_G, "LibDanpielUI_1")
        shared:Menu("GearSetImprover")
        local host = shared.frame.hosts.GearSetImprover
        local switches = 0
        for _, w in ipairs({ unpack(created) }) do
            if rawget(w, "__kind") == "CheckButton" and rawget(w, "__parent") == host then
                switches = switches + 1
                local was = w:GetChecked()
                w:Click()
                if w:GetChecked() == was then problem("switch " .. switches .. " of the shared settings does not change") end
                w:Click()
                if w:GetChecked() ~= was then problem("switch " .. switches .. " of the shared settings does not change back") end
            end
        end
        if switches ~= 10 then problem("the shared settings have " .. switches .. " switches, not 10") end
        shared.frame:Hide()
    end)

    stage = label .. " text size"
    -- The saved text size reaches the texts made before login; a new one sets every text again at
    -- once and the ones made after it; it stays within its range, and 100% is saved as no value
    try("text size", function()
        local saved = rawget(_G, "GearSetImproverDB")
        local was = GSI_UI:GetTextScale()
        local function size(w) return select(2, w:GetFont()) end
        local function near(a, b) return type(a) == "number" and math.abs(a - b) < 0.01 end
        if not near(size(GSI_UI.FontNormal), 11 * was) then
            problem("the saved text size did not reach the texts made before login")
        end
        local probe = GSI_UI:CreateText(GSI_UI.mainFrame, "BODY", "x")
        GSI_UI:SetTextScale(1.2)
        if not (near(size(probe), 13.2) and near(size(GSI_UI.FontNormal), 13.2)) then
            problem("a new text size did not set the texts made before it again")
        end
        if not near(size(GSI_UI:CreateText(GSI_UI.mainFrame, "SMALL", "y")), 12) then
            problem("a text made after a new text size is not of that size")
        end
        GSI_UI:SetTextScale(5)
        if saved.textScale ~= GSI_UI.TEXT_SCALE_MAX then problem("the text size goes past its range") end
        GSI_UI:SetTextScale(1)
        if saved.textScale ~= nil or not near(size(probe), 11) then
            problem("100% is not saved as no value, or the texts did not go back to their size")
        end
        GSI_UI:SetTextScale(was)
    end)

    stage = label .. " what's new"
    -- This login was a first install: it got the guide, and the news of this version count as seen.
    -- An account that ran an older version sees them once, at its next login, and not again.
    local db = rawget(_G, "GearSetImproverDB")
    if type(db) ~= "table" or (db.whatsNewSeen or "") == "" then problem("a first install left What's new unseen") end
    if GSI_UI.whatsNewFrame and GSI_UI.whatsNewFrame:IsShown() then problem("What's new opened on a first install") end
    try("What's new after an update", function()
        db.tutorialSeen, db.whatsNewSeen = true, "1.6.6"
        if not GSI_UI:ShowWhatsNewOnce(2.0) then problem("What's new is not to open after an update") end
        runTimers()
        if not (GSI_UI.whatsNewFrame and GSI_UI.whatsNewFrame:IsShown()) then problem("What's new did not open after an update") end
        GSI_UI.whatsNewFrame:Hide()
        if GSI_UI:ShowWhatsNewOnce(2.0) then problem("What's new is to open a second time") end
        runTimers()
        if GSI_UI.whatsNewFrame:IsShown() then problem("What's new opened a second time") end
    end)
    if GSI_UI.mainFrame.whatsNewBtn then problem("What's new is still in the sidebar") end
    try("What's new: Full changelog and Got it", function()
        local f = GSI_UI.whatsNewFrame
        f.changelogBtn:Click()
        if f:IsShown() or not (GSI_UI.changelogFrame and GSI_UI.changelogFrame:IsShown()) then
            problem("Full changelog did not swap What's new for the Changelog window")
        end
        GSI_UI.changelogFrame:Hide()
        GSI_UI:OpenWhatsNew()
        f.okBtn:Click()
        if f:IsShown() then problem("Got it did not close What's new") end
    end)
    runTimers()

    -- Something better in the bags for two slots, one of them locked: the Gear tab's arrows, panel and list
    local function withUpgrades()
        GSI_UI.lastScanned, GSI_UI.scanStale = true, false
        GSI_UI.lastUpgrades = {
            [1]  = { slotID = 1,  itemLink = fakeLink(20001), bag = 0, slot = 1, delta = 5.5 },
            [11] = { slotID = 11, itemLink = fakeLink(20011), bag = 1, slot = 3, delta = 2.25, isLocked = true },
        }
        GSI_UI.lastTotalGain = 7.75
        GSI_UI.lastScanStats = { equippableFound = 12, bankFound = 3 }
    end

    for _, tab in ipairs(TABS) do
        stage = label .. " tab " .. tab.id
        local before = #created
        -- the way the window does it
        try("SelectTab", function() GSI_UI:SelectTab(tab.id) end)
        runTimers()
        if GSI_UI.activeTab ~= tab.id then problem("the tab was not selected") end
        if not (GSI_UI.mainFrame.tabFrames and GSI_UI.mainFrame.tabFrames[tab.id]) then problem("the tab was not built") end
        -- and once more outside the window's pcall, on a frame of its own
        if type(GSI_UI[tab.draw]) ~= "function" or type(GSI_UI[tab.update]) ~= "function" then
            problem("GSI_UI:" .. tab.draw .. " or GSI_UI:" .. tab.update .. " is missing")
        else
            local frame = newWidget("Frame", nil, GSI_UI.mainFrame.content)
            if try(tab.draw, function() GSI_UI[tab.draw](GSI_UI, frame) end) then
                try(tab.update, function() GSI_UI[tab.update](GSI_UI, frame, true) end)
                if tab.id == "GEAR" then
                    withUpgrades()
                    try(tab.update .. " with upgrades", function() GSI_UI[tab.update](GSI_UI, frame) end)
                    -- The slot icons show inline upgrades and preserve each slot's lock state.
                    try("the doll with upgrades", function()
                        local doll = frame.views.doll
                        local slots = doll.slots
                        if not doll:IsShown() or frame.views.list then problem("the tab does not open in the character window layout") end
                        if not (slots[1].upgradeButton:IsShown() and slots[11].upgradeButton:IsShown()) then problem("a slot with something better has no upgrade icon") end
                        if slots[2].upgradeButton:IsShown() then problem("a slot with nothing better has an upgrade icon") end
                        if slots[1].upgradeRow.upgrade ~= GSI_UI.lastUpgrades[1] then problem("the first slot does not show its suggested item") end
                        if slots[11].upgradeButton:IsEnabled() then problem("the locked slot's suggested item can be equipped") end
                        if doll.slotCard then problem("the removed slot detail card is still present") end
                    end)
                    -- The same scan in the list layout (Settings > General): a row per slot, Equip in
                    -- the rows with something better, disabled in the locked one; its buttons are
                    -- clicked here, while it is the layout on screen
                    try("the list layout with upgrades", function()
                        GSI_UI:SetGearLayout("list")
                        GSI_UI[tab.update](GSI_UI, frame)
                        local list, doll = frame.views.list, frame.views.doll
                        if not (list and list:IsShown()) or doll:IsShown() then problem("the list layout is not the one shown") return end
                        local rows = {}
                        for _, row in ipairs(list.rows) do rows[row.slotID] = row end
                        if rows[4] or rows[19] or #list.rows ~= 17 then problem("the list does not hold the 17 slots that score") end
                        if not (rows[1].equipBtn:IsShown() and rows[1].equipBtn:IsEnabled()) then problem("the row with something better has no Equip button") end
                        if not rows[11].equipBtn:IsShown() or rows[11].equipBtn:IsEnabled() then problem("the locked row does not show a disabled Equip button") end
                        if rows[2].equipBtn:IsShown() then problem("a row with nothing better has an Equip button") end
                        if not list.equipAllBtn:IsShown() then problem("the list layout has no Equip All") end
                        if not rows[1].lock:IsObjectType("Button") then problem("the list row does not use a clickable slot-lock button") end
                        local oldMouseButtonDown = _G.IsMouseButtonDown
                        local function clickCell(cell)
                            _G.IsMouseButtonDown = function(button) return button == "LeftButton" end
                            fire(cell, "OnMouseDown", "LeftButton")
                            fire(list.bagDropdown, "OnUpdate", 0)
                            _G.IsMouseButtonDown = function() return false end
                            cell:Click()
                            fire(list.bagDropdown, "OnUpdate", 0)
                            _G.IsMouseButtonDown = oldMouseButtonDown
                        end
                        clickCell(rows[1].worn)
                        if not (list.bagDropdown:IsShown() and list.pickedSlot == 1) then problem("clicking a worn item does not open its slot dropdown") end
                        clickCell(rows[1].worn)
                        if list.bagDropdown:IsShown() or list.pickedSlot ~= nil then problem("clicking the same worn item does not close its dropdown") end
                        clickCell(rows[1].up)
                        if not (list.bagDropdown:IsShown() and list.pickedSlot == 1) then problem("clicking an upgrade item does not open its slot dropdown") end
                        clickCell(rows[11].worn)
                        if not (list.bagDropdown:IsShown() and list.pickedSlot == 11) then problem("clicking a different row does not switch the open dropdown") end
                        clickCell(rows[11].worn)
                        if list.bagDropdown:IsShown() or list.pickedSlot ~= nil then problem("clicking the selected row does not close its dropdown") end
                        clickCell(rows[1].worn)
                        _G.IsMouseButtonDown = function(button) return button == "LeftButton" end
                        fire(list.bagDropdown, "OnUpdate", 0)
                        _G.IsMouseButtonDown = function() return false end
                        fire(list.bagDropdown, "OnUpdate", 0)
                        _G.IsMouseButtonDown = oldMouseButtonDown
                        if list.bagDropdown:IsShown() or list.pickedSlot ~= nil then problem("clicking outside does not close the dropdown") end
                        local specIndex = GSI_StatWeights:GetActiveSpecIndex()
                        local class = GSI_ClassicData:GetPlayerClass()
                        local mode = GSI_StatWeights:ResolveActiveMode(class, specIndex)
                        local lockedItem, otherItem = fakeLink(30001), fakeLink(30002)
                        GSI_Config:SetGearSlotLockMode(99, "build", specIndex, mode, lockedItem)
                        if GSI_Config:GetGearSlotLockMode(99, specIndex, mode, lockedItem) ~= "build" then
                            problem("a build lock does not stay attached to its item")
                        end
                        if GSI_Config:GetGearSlotLockMode(99, specIndex, mode, otherItem) ~= nil then
                            problem("a different item inherits the build lock")
                        end
                        local targetKey, targetMode = GSI_Config:GetGearSlotLockTarget(99, specIndex, mode)
                        if targetKey ~= lockedItem:match("|H(item:[^|]+)|h") or targetMode ~= "build"
                            or not GSI_Config:IsGearSlotLockTarget(99, specIndex, mode, lockedItem)
                            or GSI_Config:IsGearSlotLockTarget(99, specIndex, mode, otherItem) then
                            problem("the pinned item is not retained when another item is worn")
                        end
                        if GSI_Config:GetGearSlotLockTarget(99, specIndex + 1, mode) ~= nil then
                            problem("a build pin leaks into another specialization")
                        end
                        if GSI_Config:GetGearSlotLockTarget(99, specIndex, mode) ~= targetKey then
                            problem("switching back to the specialization loses its pinned item")
                        end
                        GSI_Config:SetGearSlotLockMode(99, "all", specIndex, mode, targetKey)
                        if GSI_Config:GetGearSlotLockMode(99, specIndex, mode, otherItem) ~= nil then
                            problem("a different item inherits the all-build lock")
                        end
                        local allTarget, allMode = GSI_Config:GetGearSlotLockTarget(99, specIndex, mode)
                        if allTarget ~= targetKey or allMode ~= "all" then
                            problem("the all-build lock target is not retained")
                        end
                        GSI_Config:SetGearSlotLockMode(99, nil, specIndex, mode)
                        local db = GearSetImproverDB
                        GSI_Config:SetGearSlotLockMode(99, "build", specIndex, mode, lockedItem)
                        local buildLocks
                        for _, locks in pairs(db.lockedGearSlotsByBuild) do
                            if locks[99] ~= nil then buildLocks = locks end
                        end
                        if buildLocks then
                            buildLocks[99] = true
                            buildLocks["99"] = true
                            if GSI_Config:GetGearSlotLockMode(99, specIndex, mode, lockedItem) ~= nil
                                or buildLocks[99] ~= nil or buildLocks["99"] ~= nil then
                                problem("an old slot-only build lock was not cleared safely")
                            end
                        else
                            problem("the test could not find the stored build lock")
                        end
                        GSI_Config:SetGearSlotLockMode(99, nil, specIndex, mode)
                        db.lockedGearSlots[99] = true
                        db.lockedGearSlots["99"] = true
                        if GSI_Config:GetGearSlotLockMode(99, specIndex, mode, lockedItem) ~= nil
                            or db.lockedGearSlots[99] ~= nil or db.lockedGearSlots["99"] ~= nil then
                            problem("an old slot-only all-build lock was not cleared safely")
                        end
                        GSI_Config:SetGearSlotLockMode(99, nil, specIndex, mode)
                    end)
                    clickNew(before, "tab " .. tab.id .. ", list layout")
                    runTimers()
                    withUpgrades()
                    GSI_UI:SetGearLayout("doll")
                    try(tab.update .. " back in the character window layout", function() GSI_UI[tab.update](GSI_UI, frame) end)
                    local views = frame.views
                    if (views.list and views.list:IsShown()) or not views.doll:IsShown() then problem("the character window layout did not come back") end
                    if (rawget(_G, "GearSetImproverDB") or {}).gearLayout ~= nil then problem("the default layout is saved as a value") end
                    GSI_UI.scanStale = true
                    try(tab.update .. " with a stale scan", function() GSI_UI[tab.update](GSI_UI, frame) end)
                    withUpgrades()
                    try(tab.update .. " with upgrades", function() GSI_UI[tab.update](GSI_UI, frame) end)
                end
                if tab.id == "RECS" then
                    -- Where the items drop comes from LibForeverLoot where it knows them: the candidates carry its
                    -- bosses, and the rows name the boss and its dungeon or raid in the client's language, with how
                    -- often players saw the item drop
                    runTimers()
                    try("drops from LibForeverLoot", function()
                        local loot = LibStub("LibForeverLoot-1.0", true)
                        if not loot then problem("LibForeverLoot is not loaded") return end
                        local fromLib = 0
                        for _, c in ipairs(frame.candidates or {}) do
                            for _, s in ipairs(c.src or {}) do
                                if s.boss then fromLib = fromLib + 1 end
                            end
                        end
                        if fromLib == 0 then problem("no candidate has a drop from LibForeverLoot") end
                        local lines, withChance = 0, 0
                        for _, r in ipairs(frame.rows or {}) do
                            if r:IsShown() then
                                for _, line in ipairs(r.sources or {}) do
                                    lines = lines + 1
                                    if line:find(" %(<?[%d%.]+%%%)$") then withChance = withChance + 1 end
                                end
                            end
                        end
                        if lines == 0 then problem("the list shows no item with its sources") end
                        if withChance == 0 then problem("no row shows a drop with the chance players saw") end
                    end)
                    -- The source filter: raids and dungeons are kinds of their own, apart from the creatures out in
                    -- the world. With one of them ticked every item has a drop of that kind, and it is the source the
                    -- row names; what was chosen for drops before they were three kinds holds for all three
                    try("the raid and dungeon filters", function()
                        local db = rawget(_G, "GearSetImproverDB").recs
                        local saved = db.hideKinds
                        local KINDS = { "raid", "dungeon", "d", "q", "v", "c", "r", "p", "world" }
                        -- this stand-in takes every newer item (an ID above 40000, the raids' loot among them) for
                        -- a wand, which a warrior cannot use: the rules on that are left out meanwhile
                        local usable = GSI_OptimizationEngine.IsItemUsableForPlayer
                        GSI_OptimizationEngine.IsItemUsableForPlayer = function() return true end
                        for _, only in ipairs({ "raid", "dungeon", "d" }) do
                            db.hideKinds = {}
                            for _, k in ipairs(KINDS) do if k ~= only then db.hideKinds[k] = true end end
                            GSI_UI[tab.update](GSI_UI, frame, true)
                            runTimers()
                            if #(frame.candidates or {}) == 0 then problem("no item drops in: " .. only) end
                            for _, c in ipairs(frame.candidates or {}) do
                                local s = c.src and c.src[1]
                                local kind = s and s.instance and s.instance.kind
                                if not s or s[1] ~= "d" or (only ~= "d" and kind and kind ~= only) or (only == "d" and kind) then
                                    problem(string.format("item %d is listed for \"%s\" and its first source is not one", c.id, only))
                                    break
                                end
                            end
                        end
                        GSI_OptimizationEngine.IsItemUsableForPlayer = usable
                        db.hideKinds, db.dropsSplit = { d = true }, nil
                        GSI_UI[tab.update](GSI_UI, frame, true)
                        if not (db.hideKinds.raid and db.hideKinds.dungeon) then problem("drops were hidden, and raids or dungeons are shown") end
                        db.hideKinds, db.kind, db.dropsSplit = nil, "d", nil
                        GSI_UI[tab.update](GSI_UI, frame, true)
                        if db.hideKinds.raid or db.hideKinds.dungeon or db.hideKinds.d or not db.hideKinds.q then
                            problem("only drops were shown, and the filter does not show raids, dungeons and the open world alone")
                        end
                        db.hideKinds = saved
                        GSI_UI[tab.update](GSI_UI, frame, true)
                        runTimers()
                    end)
                    -- The wish list: a row's star puts its item on the list with the row's sources, the list's
                    -- entry in the slot list shows it, the on-screen list holds it, and the star takes it off
                    -- again. The bags of this stand-in hold one of every item, so they are emptied meanwhile.
                    try("the wish list", function()
                        local WL = rawget(_G, "GSI_WishList")
                        if not WL then problem("GSI_WishList is not loaded") return end
                        local row
                        for _, r in ipairs(frame.rows or {}) do
                            if r:IsShown() and r.id and r.star then row = r; break end
                        end
                        if not row then problem("no row of the list has a star") return end
                        local count = rawget(_G, "GetItemCount")
                        rawset(_G, "GetItemCount", function() return 0 end)
                        local id = row.id
                        row.star:GetScript("OnClick")(row.star, "LeftButton")
                        runTimers()
                        local entry = WL:Items()[1]
                        if not WL:Has(id) or not entry then
                            problem("the star did not put the item on the wish list")
                        elseif not (entry.src and entry.src[1] == row.sources[1]) then
                            problem("the wish list did not keep where the item comes from")
                        end
                        local tracker = rawget(_G, "GSI_WishListTracker")
                        if not (tracker and tracker:IsShown()) then problem("the wish list is not on screen") end
                        local wishButton
                        for _, b in ipairs(frame.slotButtons or {}) do if b.slot.wish then wishButton = b end end
                        if not wishButton then problem("the slot list has no entry for the wish list") return end
                        wishButton:GetScript("OnClick")(wishButton, "LeftButton")
                        runTimers()
                        local shown
                        for _, r in ipairs(frame.rows or {}) do if r:IsShown() and r.id == id then shown = r end end
                        if not shown then
                            problem("the wish list's entry does not show the starred item")
                        else
                            shown.star:GetScript("OnClick")(shown.star, "LeftButton")
                            runTimers()
                            if WL:Has(id) then problem("the star did not take the item off the wish list") end
                        end
                        if tracker and tracker:IsShown() then problem("the empty wish list is still on screen") end
                        rawset(_G, "GetItemCount", count)
                        -- back to the slot the tab opened on, for the clicks below
                        frame.slotButtons[1]:GetScript("OnClick")(frame.slotButtons[1], "LeftButton")
                        runTimers()
                    end)
                    -- The best set: its entry in the slot list plans a whole set out of the candidates and the
                    -- gear worn, a row for each slot, never below what is worn; a lock keeps a slot's item through
                    -- the next plan, the star button puts the set on the wish list, and the export shows the set as
                    -- wowsims' JSON
                    try("the best set", function()
                        local P, WL = rawget(_G, "GSI_SetPlanner"), rawget(_G, "GSI_WishList")
                        if not P then problem("GSI_SetPlanner is not loaded") return end
                        local planButton
                        for _, b in ipairs(frame.slotButtons or {}) do if b.slot.plan then planButton = b end end
                        if not planButton then problem("the slot list has no entry for the best set") return end
                        planButton:GetScript("OnClick")(planButton, "LeftButton")
                        runTimers()
                        local plan = frame.plan
                        if not plan then
                            problem("the best set was not planned: " .. tostring(frame.status:GetText()))
                            return
                        end
                        local rows, row = 0, nil
                        for _, r in ipairs(frame.rows or {}) do
                            if r:IsShown() and r.planSlot then
                                rows = rows + 1
                                if r.id and not row then row = r end
                            end
                        end
                        if rows ~= #P.SLOTS then problem(string.format("the best set shows %d slots, not %d", rows, #P.SLOTS)) end
                        if not row then problem("the best set has no item") return end
                        if plan.score < plan.base - 0.01 then
                            problem(string.format("the best set scores %.2f, below the %.2f of the gear worn", plan.score, plan.base))
                        end
                        -- a lock: the item stays in its slot when the set is planned again
                        local slotID, id = row.planSlot, row.id
                        row.lock:GetScript("OnClick")(row.lock, "LeftButton")
                        runTimers()
                        local again = frame.plan
                        if again == plan then problem("locking a slot did not plan the set again") end
                        if not (again and again.setup[slotID] and again.setup[slotID].id == id) then
                            problem("the locked slot did not keep its item")
                        end
                        local locked
                        for _, r in ipairs(frame.rows or {}) do if r:IsShown() and r.planSlot == slotID then locked = r end end
                        if not (locked and locked.locked) then problem("the locked slot does not show its lock") end
                        if locked then
                            locked.lock:GetScript("OnClick")(locked.lock, "LeftButton")
                            runTimers()
                        end
                        local buttons = frame.planFilters or {}
                        for _, b in ipairs(buttons) do
                            if not b:IsShown() then problem("a button of the best set is not shown") end
                        end
                        -- the export: the set in wowsims' slot order, one entry for each of the 17 slots
                        local sim = buttons[3]
                        if sim then
                            sim:GetScript("OnClick")(sim, "LeftButton")
                            local box = rawget(_G, "GSI_PlanExportFrame")
                            local text = box and box:IsShown() and box.text
                            if not text then
                                problem("the export to wowsims is not on screen")
                            else
                                local items = text:match('^{"items":%[(.*)%]}$')
                                local n = 0
                                for _ in (items or ""):gmatch("{[^}]*}") do n = n + 1 end
                                if n ~= 17 then problem("the export to wowsims is not 17 slots: " .. text) end                                box:Hide()
                            end
                        end
                        -- the whole set on the wish list: every item not worn, then off it again
                        local wishAll = buttons[2]
                        if WL and wishAll then
                            local count = rawget(_G, "GetItemCount")
                            rawset(_G, "GetItemCount", function() return 0 end)
                            local want = {}
                            for _, o in pairs(frame.plan.setup) do if not o.worn then want[o.id] = true end end
                            wishAll:GetScript("OnClick")(wishAll, "LeftButton")
                            runTimers()
                            for wid in pairs(want) do
                                if not WL:Has(wid) then problem("an item of the best set is not on the wish list") end
                                WL:Remove(wid)
                            end
                            runTimers()
                            rawset(_G, "GetItemCount", count)
                        end
                        -- back to the slot the tab opened on, for the clicks below
                        frame.slotButtons[1]:GetScript("OnClick")(frame.slotButtons[1], "LeftButton")
                        runTimers()
                        if P:IsRunning() then problem("the search for the best set goes on in another slot's list") end
                    end)
                    -- The enchantments: their entry in the slot list shows a row for each item worn that takes
                    -- one, with the best for the spec, where it comes from and a tooltip; an enchantment costs its
                    -- reagents, at the auction price Auctionator saw where that is lower, else at a vendor's
                    try("the enchantments", function()
                        local A = rawget(_G, "GSI_EnchantAdvisor")
                        local lib = LibStub("LibForeverItemData-1.0", true)
                        -- kept as text until the picks are first shown (the scores read lib.EnchantStats only)
                        if lib and rawget(lib, "Enchants") then problem("the enchantment list was built before the picks were shown") end
                        if not (lib and lib.EnchantStats) then problem("the enchantment stats are not loaded") end
                        local data = lib and lib.Enchants
                        if not (A and data) then problem("the enchantment data is not loaded") return end
                        local button
                        for _, b in ipairs(frame.slotButtons or {}) do if b.slot.ench then button = b end end
                        if not button then problem("the slot list has no entry for the enchantments") return end
                        button:GetScript("OnClick")(button, "LeftButton")
                        runTimers()
                        local row
                        for _, r in ipairs(frame.rows or {}) do
                            if r:IsShown() and r.ench then row = r; break end
                        end
                        if not row then
                            problem("the enchantments show no row: " .. tostring(frame.status:GetText()))
                            return
                        end
                        if not (row.sources and row.sources[1]) then problem("an enchantment row does not say where it comes from") end
                        row:GetScript("OnEnter")(row)
                        row:GetScript("OnLeave")(row)
                        local x
                        for _, e in ipairs(data.list) do
                            if e.r and not e.item and #e.r >= 4 then x = e; break end
                        end
                        if not x then problem("no enchanting recipe has reagents") return end
                        local count, vendorTotal, allVendor = 0, 0, true
                        for i = 1, #x.r - 1, 2 do
                            count = count + x.r[i + 1]
                            local v = data.vendor[x.r[i]]
                            if v then vendorTotal = vendorTotal + v * x.r[i + 1] else allVendor = false end
                        end
                        local cost = A:Cost(x)
                        if not (cost and cost.total == vendorTotal and cost.complete == allVendor) then
                            problem("without Auctionator an enchantment does not cost what vendors ask for its reagents")
                        end
                        rawset(_G, "Auctionator", { API = { v1 = { GetAuctionPriceByItemID = function() return 1 end } } })
                        cost = A:Cost(x)
                        rawset(_G, "Auctionator", nil)
                        if not (cost and cost.complete and cost.total == count) then
                            problem("an enchantment does not cost its reagents at Auctionator's prices")
                        end
                        -- The two picks: the cheaper one keeps at least half of the gain and saves the most for what
                        -- it gives up; none where nothing does, or where the best one has no price
                        local function option(gain, gold, complete)
                            local cost = gold and { total = gold * 10000, complete = complete ~= false, parts = {} } or false
                            return { x = { e = 0, n = "?", t = {} }, score = gain, gain = gain, cost = cost }
                        end
                        local function picks(what, opts, best, cheaper)
                            local b, c = A:Picks(opts)
                            if b ~= opts[best] or c ~= opts[cheaper or 0] then problem("the enchantment picks are wrong: " .. what) end
                        end
                        picks("two thirds of the gain for a tenth of the price", { option(15, 200), option(14, 150), option(10, 14), option(3, 1) }, 1, 3)
                        picks("less than half of the gain", { option(25, 15), option(9, 2) }, 1)
                        picks("the cheapest of equal ones is the best", { option(16, 55), option(16, 2), option(9, 1.9) }, 2)
                        picks("a best one without a price", { option(10), option(9, 1) }, 1)
                        picks("a best one priced in part", { option(10, 5, false), option(9, 6), option(8, 1), option(8, 0, false) }, 1, 3)
                        picks("the best one is on the item already", { option(0, 5), option(-2, 1) }, 1)
                        -- and on screen: both sets' buttons with what they add and cost, the cheaper set's rows with
                        -- what they save
                        local best, cheaper = unpack(frame.enchFilters or {})
                        if not (best and cheaper and best:IsShown() and cheaper:IsShown()) then
                            problem("the buttons of the two sets of enchantments are not shown")
                            return
                        end
                        -- dear reagents for the better ones: the price grows with the reagent's ID
                        rawset(_G, "Auctionator", { API = { v1 = { GetAuctionPriceByItemID = function(_, id) return id * id end } } })
                        local function total(set)
                            set:GetScript("OnClick")(set, "LeftButton")
                            runTimers()
                            local gain, swapped = 0, 0
                            for _, r in ipairs(frame.rows or {}) do
                                if r:IsShown() and r.ench then
                                    gain = gain + r.ench.gain
                                    if r.cheaper then swapped = swapped + 1 end
                                    r:GetScript("OnEnter")(r)
                                    r:GetScript("OnLeave")(r)
                                end
                            end
                            return gain, swapped
                        end
                        local cheapGain, swapped = total(cheaper)
                        local bestGain, none = total(best)
                        if swapped == 0 then problem("the cheaper set of enchantments has no cheaper one") end
                        if none ~= 0 then problem("the best set of enchantments shows cheaper ones") end
                        if not (cheapGain < bestGain and cheapGain >= bestGain / 2) then
                            problem(string.format("the cheaper set of enchantments adds %.1f, the best one %.1f", cheapGain, bestGain))
                        end
                        if (best.sum:GetText() or "") == "" or best.sum:GetText() == cheaper.sum:GetText() then
                            problem("the two sets of enchantments do not show what each adds and costs")
                        end
                        rawset(_G, "Auctionator", nil)
                        total(cheaper)
                        total(best)
                        -- The whole list for an item: a click on the chest's row opens it, with the armor kits, what
                        -- the score has nothing for and what is not to be had yet, which is never a pick; a second
                        -- click closes it. An armor kit asks the player's level its tooltip names, not its item level.
                        local kit
                        for _, e in ipairs(data.list) do if e.e == 8719 then kit = e end end
                        if not (kit and kit.lv == 60 and kit.il == 45) then
                            problem("Wild Leather Armor Kit does not ask level 60 and an item of level 45")
                        end
                        local function listed(opts)
                            local by = {}
                            for _, o in ipairs(opts or {}) do by[o.x.e] = o end
                            return by
                        end
                        local picksOf, allOf = listed(A:Options(5)), listed(A:Options(5, nil, nil, true))
                        if not (picksOf[8719] and picksOf[8491]) then problem("the chest's picks have no armor kits") end
                        if picksOf[2503] then problem("Core Armor Kit is a pick before its raid opens") end
                        if not (allOf[2503] and A:IsLater(allOf[2503].x)) then problem("the chest's whole list has no Core Armor Kit") end
                        if not listed(A:Options(8, nil, nil, true))[911] then problem("the feet's whole list has no Minor Speed") end
                        local function shown()
                            local count, chest = 0, nil
                            for _, r in ipairs(frame.rows or {}) do
                                if r:IsShown() and r.ench then
                                    count = count + 1
                                    if r.foldKey == "slot5" then chest = r end
                                    r:GetScript("OnEnter")(r)
                                    r:GetScript("OnLeave")(r)
                                end
                            end
                            return count, chest
                        end
                        local whole = 0
                        for _ in pairs(allOf) do whole = whole + 1 end
                        local closed, chest = shown()
                        if not chest then problem("the chest has no enchantment row") return end
                        chest:GetScript("OnClick")(chest, "LeftButton")
                        runTimers()
                        local opened, again = shown()
                        if opened ~= closed + whole then
                            problem(string.format("the chest's row opens to %d enchantments, not %d", opened - closed, whole))
                        end
                        again:GetScript("OnClick")(again, "LeftButton")
                        runTimers()
                        if shown() ~= closed then problem("a second click does not close the list of enchantments") end
                        -- back to the slot the tab opened on, for the clicks below
                        frame.slotButtons[1]:GetScript("OnClick")(frame.slotButtons[1], "LeftButton")
                        runTimers()
                    end)
                    -- The level range and the stat goal, for a protection warrior and with the catalog's items as they
                    -- are: the gear for a range is picked and scored for its top level, and with a goal the best set
                    -- reaches it before it looks at the score
                    local IS, SW, OE, CD = GSI_ItemScore, GSI_StatWeights, GSI_OptimizationEngine, GSI_ClassicData
                    local parsed, weapon, spec = IS.GetParsedStats, IS.GetWeaponInfo, SW.GetActiveSpecIndex
                    local function NewScores()
                        IS:ResetCache()
                        OE:ResetCache()
                        GSI_UI.ClearRecommendationScores()
                    end
                    try("the level range and the stat goal", function()
                        local items = LibStub("LibForeverItemData-1.0").Catalog.items
                        realItems = items
                        IS.GetParsedStats = function(_, link)
                            local e = items[itemId(link)]
                            return e and (e.s or {}) or { Strength = 1 }
                        end
                        IS.GetWeaponInfo = function(_, link)
                            local e = items[itemId(link)]
                            return { dps = e and e.dps or 1, speed = 2.6 }
                        end
                        SW.GetActiveSpecIndex = function() return 3 end
                        -- Lighter armor is offered unless the player turned it off; turned off, every
                        -- piece of a best set is of the main armor type of its level, which is checked here
                        if not OE:AllowsLowerArmor() then problem("lighter armor is not offered by default") end
                        rawget(_G, "GearSetImproverDB").allowLowerArmor = false
                        NewScores()
                        local function typed(box, text)
                            box:SetText(text)
                            box:GetScript("OnEditFocusLost")(box)
                            runTimers()
                        end
                        local function open(view)
                            for _, b in ipairs(frame.slotButtons) do
                                if b.slot.id == view then b:GetScript("OnClick")(b, "LeftButton") end
                            end
                            runTimers()
                        end
                        local function planned(what)
                            open("plan")
                            if not frame.plan or frame.planning or frame.planFailed then error("no best set " .. what, 0) end
                            return frame.plan
                        end
                        -- a quest reward that asks for level 1 is for the level its item level tells
                        local function levelOf(e)
                            for _, s in ipairs(e.src or {}) do if s[1] ~= "q" then return e.r or 0 end end
                            return (e.r or 0) > 1 and e.r or math.max(e.r or 0, math.min(60, (e.l or 0) - 5))
                        end
                        local BODY = { [1] = true, [3] = true, [5] = true, [6] = true, [7] = true, [8] = true, [9] = true, [10] = true }
                        -- the armor type every piece of a plan is of: the main one of the level
                        local function checkPlan(plan, top, armor)
                            local n = 0
                            for _, o in pairs(plan.setup) do
                                local e = items[o.id]
                                if o.worn then
                                    problem("the best set keeps an item worn that level " .. top .. " cannot wear")
                                elseif levelOf(e) > top then
                                    problem(string.format("item %d of the best set for level %d is for level %d", o.id, top, levelOf(e)))
                                elseif BODY[e.t] and e.a ~= armor then
                                    problem(string.format("item %d of the best set for level %d is of armor type %s", o.id, top, tostring(e.a)))
                                end
                                n = n + 1
                            end
                            if n < 12 then problem(string.format("the best set for level %d has only %d items", top, n)) end
                        end

                        -- One level typed: the other is the end of its ten levels; the worn items ask for level 55
                        local from, to = unpack(frame.rangeBoxes)
                        typed(from, "20")
                        if from:GetText() ~= "20" or to:GetText() ~= "29" then
                            problem(string.format("a range from 20 shows %s-%s", tostring(from:GetText()), tostring(to:GetText())))
                        end
                        local shown = 0
                        for _, slotID in ipairs({ 1, 2, 5, 7, 11, 16 }) do
                            open(slotID)
                            local inRange = false
                            for _, r in ipairs(frame.rows) do
                                if r:IsShown() and r.id then
                                    shown = shown + 1
                                    local level = levelOf(items[r.id])
                                    if level > 29 then problem(string.format("item %d for level %d is listed for levels 20-29", r.id, level)) end
                                    if level < 20 and inRange then
                                        problem(string.format("item %d for level %d is listed below gear of the range 20-29", r.id, level))
                                    end
                                    inRange = inRange or level >= 20
                                end
                            end
                        end
                        if shown < 30 then problem(string.format("the range 20-29 lists only %d items in six slots", shown)) end
                        checkPlan(planned("for levels 20-29"), 29, 3)
                        if CD:GetLevel() ~= 60 then problem("the level looked at is not put back") end
                        typed(to, "49")
                        if from:GetText() ~= "20" then problem("typing the second level moved the first") end
                        checkPlan(planned("for levels 20-49"), 49, 4)
                        typed(from, "55")
                        if to:GetText() ~= "55" then problem("a first level above the second does not take it along") end
                        typed(to, "19")
                        if from:GetText() ~= "19" then problem("a second level under the first does not take it along") end
                        typed(to, "99")
                        if to:GetText() ~= "60" then problem("the range goes past level 60") end

                        -- The goal: what the best set has without one, then more of it, then more than there is
                        typed(from, "50")
                        typed(to, "59")
                        local free = planned("for levels 50-59")
                        local have = CD:AtLevel(59, function() return select(3, OE:EvaluateSetup(free.setup, nil, nil, "Defense")) end)
                        if have < 295 then problem(string.format("a level 59 warrior has %.0f defense", have)) end
                        local pick
                        for _, w in ipairs(created) do if rawget(w, "_val") == "Defense" then pick = w end end
                        pick:GetScript("OnClick")(pick, "LeftButton")
                        runTimers()
                        if frame.goalBox:GetText() ~= "435" then
                            problem("defense as the goal does not start at what a level 59 tank needs: " .. tostring(frame.goalBox:GetText()))
                        end
                        local want = math.floor(have) + 25
                        typed(frame.goalBox, tostring(want))
                        local plan = planned("with a defense goal")
                        if not (plan.goal and plan.goal.met and plan.goal.have >= want) then
                            problem(string.format("the best set has %s of %d defense", tostring(plan.goal and plan.goal.have), want))
                        end
                        if plan.score > free.score + 0.01 then problem("the best set scores more with a goal than without one") end
                        if (frame.goalText:GetText() or "") == "" then problem("the goal's progress is not shown") end
                        typed(frame.goalBox, "9999")
                        local most = planned("with a goal out of reach")
                        if most.goal.met or most.goal.have < plan.goal.have or most.score > plan.score then
                            problem("a goal out of reach does not get the most of its stat")
                        end
                        -- a slot's list: what leaves less of the goal missing first
                        open(11)
                        local missing, byID = -1, {}
                        for _, c in ipairs(frame.candidates) do byID[c.id] = c.gsi end
                        for _, r in ipairs(frame.rows) do
                            local s = r:IsShown() and byID[r.id]
                            if s then
                                if s.missing < missing then problem("the list does not go by the goal first") break end
                                missing = s.missing
                            end
                        end
                        if missing < 0 then problem("the list with a goal shows no item") end
                        typed(frame.goalBox, "")
                        if planned("after the goal").goal then problem("an emptied goal is still planned for") end
                        typed(to, "")
                        if from:GetText() ~= "" or next(rawget(_G, "GearSetImproverDB").levelRanges) then
                            problem("an emptied level does not end the range")
                        end
                    end)
                    realItems = nil
                    IS.GetParsedStats, IS.GetWeaponInfo, SW.GetActiveSpecIndex = parsed, weapon, spec
                    rawget(_G, "GearSetImproverDB").allowLowerArmor = nil
                    NewScores()
                    frame.slotButtons[1]:GetScript("OnClick")(frame.slotButtons[1], "LeftButton")
                    runTimers()
                end
            end
            runTimers()
            local clicked = clickNew(before, "tab " .. tab.id)
            if clicked == 0 then problem("no button of the tab could be clicked") end
        end
        runTimers()

        -- The pages of the window's own tab, opened the way a slash command opens them. A click
        -- on the tab's page switch leaves one page on screen, so each page is clicked by itself.
        local tabFrame = GSI_UI.mainFrame.tabFrames and GSI_UI.mainFrame.tabFrames[tab.id]
        for _, pageId in ipairs(tab.pages or {}) do
            stage = label .. " tab " .. tab.id .. " page " .. pageId
            try(tab.open, function() GSI_UI[tab.open](GSI_UI, pageId) end)
            runTimers()
            local page = tabFrame and tabFrame.pages and tabFrame.pages[pageId]
            if not (page and tabFrame.page == pageId and page:IsVisible()) then
                problem("the page did not open")
            else
                local clicked = clickNew(before, "page " .. pageId, page)
                -- "Window look" is filled by UI_Style.lua and is empty without its BuildStylePage
                local mayBeEmpty = (pageId == "LOOK" and type(GSI_UI.BuildStylePage) ~= "function")
                if clicked == 0 and not mayBeEmpty then problem("no button of the page could be clicked") end
            end
            runTimers()
        end
    end

    stage = label .. " spec-pinned gear recommendation"
    local originalInventoryLink = GetInventoryItemLink
    local originalBags = bagItems
    local pinSpec = GSI_StatWeights:GetActiveSpecIndex()
    local pinClass = GSI_ClassicData:GetPlayerClass()
    local pinMode = GSI_StatWeights:ResolveActiveMode(pinClass, pinSpec)
    local pinnedItem = fakeLink(20001)
    local pinResult
    try("the locked item is suggested again after changing gear", function()
        bagItems = { pinnedItem }
        GetInventoryItemLink = function(unit, slot)
            if slot == 1 then return fakeLink(10001) end
            return originalInventoryLink(unit, slot)
        end
        GSI_Config:SetGearSlotLockMode(1, "build", pinSpec, pinMode, pinnedItem)
        GSI_OptimizationEngine:ResetCache()
        GSI_OptimizationEngine:OptimizeBagGearAsync(nil, function(_, _, upgrades)
            pinResult = upgrades and upgrades[1]
        end, pinSpec, pinMode)
        runTimers()
        if not (pinResult and pinResult.itemLink == pinnedItem and pinResult.isLocked and pinResult.isPinnedTarget
            and pinResult.delta < 0) then
            problem("the lower-scoring pinned item is not suggested after the worn item changes")
        end
    end)
    GetInventoryItemLink = originalInventoryLink
    bagItems = originalBags
    GSI_Config:SetGearSlotLockMode(1, nil, pinSpec, pinMode)
    GSI_OptimizationEngine:ResetCache()

    -- Lines the text fallbacks read: hit with ranged weapons only counts for a hunter; health per 5 sec is read,
    -- health restored on a kill is not; health per 5 sec weighs 1.8 Stamina where no profile weighs it.
    stage = label .. " tooltip text stats"
    try("ranged hit and health per 5 sec", function()
        GSI_ItemScore:GetParsedStats(fakeLink(29900)) -- makes the scan tooltip
        local tip = _G.GSI_ScanTooltip
        assert(tip, "no scan tooltip")
        local lines = {}
        rawset(tip, "NumLines", function() return #lines end)
        for i = 1, 3 do
            if not _G["GSI_ScanTooltipTextLeft" .. i] then CreateFrame("Frame", "GSI_ScanTooltipTextLeft" .. i) end
        end
        local nextID = 29901
        local function parse(text)
            lines = { "Test item", text }
            for i = 1, 3 do _G["GSI_ScanTooltipTextLeft" .. i]:SetText(lines[i]) end
            nextID = nextID + 1
            return GSI_ItemScore:GetParsedStats(fakeLink(nextID))
        end
        local ranged = "Equip: Improves your chance to hit with ranged weapons by 3.0%."
        local ok, err = pcall(function()
            local warrior = parse(ranged)
            if warrior.Hit ~= 0 then problem("a warrior takes " .. tostring(warrior.Hit) .. "% hit from ranged weapons") end
            local plain = parse("Equip: Improves your chance to hit by 1.0%.")
            if plain.Hit ~= 1 then problem("the plain hit line reads " .. tostring(plain.Hit) .. "% hit, not 1") end
            GSI_ClassicData._cachedPlayerClass = "HUNTER"
            local hunter = parse(ranged)
            if hunter.Hit ~= 3 then problem("a hunter takes " .. tostring(hunter.Hit) .. "% hit from ranged weapons, not 3") end
            GSI_ClassicData._cachedPlayerClass = nil
            local regen = parse("Equip: Restores 15 health per 5 sec.")
            if regen.HP5 ~= 15 then problem("health per 5 sec reads " .. tostring(regen.HP5) .. ", not 15") end
            local kill = parse("Equip: Restores 235 Health when you kill a Dragonkin that gives experience.")
            if kill.HP5 ~= 0 then problem("health on a kill reads as " .. tostring(kill.HP5) .. " health per 5 sec") end
        end)
        GSI_ClassicData._cachedPlayerClass = nil
        rawset(tip, "NumLines", nil)
        if not ok then error(err, 0) end
        local w = GSI_StatWeights:GetWeights(1)
        if not (w.Stamina and w.Stamina > 0 and math.abs((w.HP5 or 0) - 1.8 * w.Stamina) < 1e-9) then
            problem(("health per 5 sec weighs %s at %s Stamina, want 1.8 Stamina"):format(tostring(w.HP5), tostring(w.Stamina)))
        end
    end)

    -- An enchantment whose worth depends on the spec (GSI_EnchantBonus.SpecEnchants): Insight is worth its
    -- healing power to a Holy priest, and nothing to the same priest as Shadow or as Discipline played for
    -- damage, nor to the warrior the stand-in plays. The hand-made values alone: the simmed ones
    -- (EnchantSimValues) are set aside, as for an enchantment the sweep has not simmed.
    stage = label .. " enchantment values by spec"
    try("Insight", function()
        local EB = GSI_EnchantBonus
        local LFTD = LibStub("LibForeverTrinketData-1.0")
        local saved = LFTD.EnchantSimValues
        local warrior, holy, shadow, discDamage, weight
        local ok, err = pcall(function()
            LFTD.EnchantSimValues = { specs = {} }
            warrior = EB:ScoreEnchant(8216, nil, 1)
            GSI_ClassicData._cachedPlayerClass = "PRIEST"
            holy = EB:ScoreEnchant(8216, nil, 2)
            shadow = EB:ScoreEnchant(8216, nil, 3)
            discDamage = EB:ScoreEnchant(8216, nil, 1, "DPS")
            weight = GSI_StatWeights:GetWeights(2).HealingPower
        end)
        GSI_ClassicData._cachedPlayerClass = nil
        LFTD.EnchantSimValues = saved
        if not ok then error(err, 0) end
        if warrior ~= 0 then problem("Insight scores for a warrior") end
        local expect = EB.SpecEnchants[8216].PRIEST[2].HealingPower * (weight or 0)
        if not (holy and holy > 0 and math.abs(holy - expect) < 1e-6) then
            problem(("Insight scores %s for a Holy priest, not %s"):format(tostring(holy), tostring(expect)))
        end
        if shadow ~= 0 then problem("Insight scores for a Shadow priest") end
        if discDamage ~= 0 then problem("Insight scores for a Discipline priest played for damage") end
    end)

    -- What an enchantment's stats are worth to the spec: attack speed is nothing to a caster's staff and something
    -- to a warrior's two-hander, a hunter's ranged speed counts for the hunter alone, healing that comes with spell
    -- damage counts for a healer only (Retribution takes Mighty Spell Power over Mighty Healing Power, Holy the
    -- other way round), and the generated stats are the game's (Deflection's 7 defense, the Lesser Arcanum of
    -- Constitution's 150 health as 10 stamina).
    try("enchantments by role", function()
        local EB = GSI_EnchantBonus
        local function As(class, fn)
            GSI_ClassicData._cachedPlayerClass = class
            local ok, a, b = pcall(fn)
            GSI_ClassicData._cachedPlayerClass = nil
            if not ok then error(a, 0) end
            return a, b
        end
        local counterweight, rapidity = 34, 2543
        if not (EB:ScoreEnchant(counterweight, nil, 1) > 0) then problem("Iron Counterweight scores nothing for Arms") end
        local mage, mageRapidity = As("MAGE", function()
            return EB:ScoreEnchant(counterweight, nil, 1), EB:ScoreEnchant(rapidity, nil, 1)
        end)
        if mage ~= 0 or mageRapidity ~= 0 then
            problem(("attack speed scores %s, %s for an Arcane mage"):format(mage, mageRapidity))
        end
        local hunter = As("HUNTER", function() return EB:ScoreEnchant(rapidity, nil, 2) end)
        if not (hunter > 0) then problem("Arcanum of Rapidity scores nothing for a Marksmanship hunter") end
        -- a scope's ranged crit is the Marksmanship hunter's; the Survival profile is the melee build, which takes the
        -- melee attack speed and not the scope
        local scope = 8720
        local mmScope, mmWeight = As("HUNTER", function()
            return EB:ScoreEnchant(scope, nil, 2), EB:ScoreEnchant(counterweight, nil, 2)
        end)
        local svScope, svWeight = As("HUNTER", function()
            return EB:ScoreEnchant(scope, nil, 3), EB:ScoreEnchant(counterweight, nil, 3)
        end)
        if not (mmScope > 0) or mmWeight ~= 0 then
            problem(("a scope scores %s, Iron Counterweight %s for a Marksmanship hunter"):format(mmScope, mmWeight))
        end
        if svScope ~= 0 or not (svWeight > 0) then
            problem(("a scope scores %s, Iron Counterweight %s for a Survival hunter"):format(svScope, svWeight))
        end
        local retSP, retHeal = As("PALADIN", function()
            return EB:ScoreEnchant(8211, nil, 3), EB:ScoreEnchant(8212, nil, 3)
        end)
        local holySP, holyHeal = As("PALADIN", function()
            return EB:ScoreEnchant(8211, nil, 1), EB:ScoreEnchant(8212, nil, 1)
        end)
        if not (retSP > retHeal) then
            problem(("Retribution: Mighty Spell Power %.1f, Mighty Healing Power %.1f"):format(retSP, retHeal))
        end
        if not (holyHeal > holySP) then
            problem(("Holy: Mighty Spell Power %.1f, Mighty Healing Power %.1f"):format(holySP, holyHeal))
        end
        -- the healing of Bracer - Lesser Healing Power (16 healing, 6 damage) is nothing to a Fire mage, its damage is
        local mageHeal, mageWeights = As("MAGE", function()
            return EB:ScoreEnchant(8209, nil, 2), GSI_StatWeights:GetWeights(2)
        end)
        if math.abs(mageHeal - 6 * (mageWeights.SpellPower or 0)) > 1e-6 then
            problem(("Lesser Healing Power scores %.2f for a Fire mage, not its 6 spell damage"):format(mageHeal))
        end
        local deflection, constitution = EB:GetEnchantStats(923), EB:GetEnchantStats(1503)
        if not (deflection and deflection.Defense == 7) then problem("Enchant Bracer - Deflection is not 7 defense") end
        if not (constitution and constitution.Stamina == 10) then
            problem("Lesser Arcanum of Constitution is not 10 stamina")
        end
    end)

    -- The weapons' temporary enchantments: a sword takes sharpening stones and oils, worth weapon damage and crit to a
    -- warrior and spell power to a mage, never the other way round; a weightstone is for blunt weapons only. The
    -- Elemental Sharpening Stone's 2% crit (hand-made: wowsims has it as effect code) beats the Dense one's damage, as
    -- in simbot's sim of a Fury warrior.
    try("temporary enchantments", function()
        local A = GSI_EnchantAdvisor
        local worn = GetInventoryItemLink
        GetInventoryItemLink = function(unit, slot) if slot == 16 then return fakeLink(50016) end return worn(unit, slot) end
        -- a Fury warrior and a Fire mage, single target: the checks before may leave another mode saved
        local function names(kind, specIndex)
            local opts = A:TempOptions(16, kind, specIndex, "ST") or {}
            local out = {}
            for _, o in ipairs(opts) do out[o.x.n] = o.score end
            return out, opts[1] and opts[1].x.n
        end
        local ok, err = pcall(function()
            local warrior, top = names(6, 2)
            if not warrior["Dense Sharpening Stone"] then problem("no sharpening stone for a warrior's sword") end
            if warrior["Dense Weightstone"] then problem("a weightstone for a sword") end
            if warrior["Wizard Oil"] then problem("Wizard Oil scores for a warrior") end
            if top ~= "Elemental Sharpening Stone" then problem("the best stone for a warrior's sword is " .. tostring(top)) end
            if not ((warrior["Dense Sharpening Stone"] or 0) > 0) then problem("Dense Sharpening Stone scores nothing for a warrior") end
            GSI_ClassicData._cachedPlayerClass = "MAGE"
            local mage, mageTop = names(6, 2)
            if mage["Dense Sharpening Stone"] or mage["Elemental Sharpening Stone"] then problem("a sharpening stone scores for a mage") end
            if mageTop ~= "Wizard Oil" then problem("the best oil for a mage's sword is " .. tostring(mageTop)) end
        end)
        GSI_ClassicData._cachedPlayerClass = nil
        GetInventoryItemLink = worn
        if not ok then error(err, 0) end
    end)

    -- A temporary enchantment of procs states no stats, so it is worth what simbot's sweep found it adds
    -- (EnchantSimValues, under the effect ID its item puts on) or nothing. With its value Shadow Oil is the best oil
    -- for a Retribution paladin's sword, over Wizard Oil's 24 spell damage, as in the sweep (134.9 attack power).
    try("simmed temporary enchantments", function()
        local A = GSI_EnchantAdvisor
        local LFTD = LibStub("LibForeverTrinketData-1.0")
        local saved, worn = LFTD.EnchantSimValues, GetInventoryItemLink
        GetInventoryItemLink = function(unit, slot) if slot == 16 then return fakeLink(50016) end return worn(unit, slot) end
        local function scores()
            local opts = A:TempOptions(16, 6, 3, "ST") or {}
            local out = {}
            for _, o in ipairs(opts) do out[o.x.n] = o.score end
            return out, opts[1] and opts[1].x.n
        end
        local unsimmed, simmed, top, ap
        local ok, err = pcall(function()
            GSI_ClassicData._cachedPlayerClass = "PALADIN"
            LFTD.EnchantSimValues = { specs = {} }
            unsimmed = scores()
            LFTD.EnchantSimValues = { specs = {
                paladin_retribution = { ref = "AttackPower", iterations = 1, items = { [25] = 134.9 } },
            } }
            simmed, top = scores()
            ap = GSI_StatWeights:GetWeights(3, "ST").AttackPower
        end)
        GSI_ClassicData._cachedPlayerClass = nil
        LFTD.EnchantSimValues = saved
        GetInventoryItemLink = worn
        if not ok then error(err, 0) end
        if unsimmed["Shadow Oil"] then problem("Shadow Oil scores for Retribution without a simmed value") end
        local shadow, wizard = simmed["Shadow Oil"], simmed["Wizard Oil"]
        if not (shadow and math.abs(shadow - 134.9 * (ap or 0)) < 1e-6) then
            problem(("Shadow Oil scores %s for Retribution, not its simmed 134.9 attack power"):format(tostring(shadow)))
        end
        if not (wizard and wizard > 0) then problem("Wizard Oil scores nothing for Retribution") end
        if top ~= "Shadow Oil" or not ((shadow or 0) > (wizard or 0)) then
            problem(("Retribution's sword: best oil %s, Shadow Oil %s, Wizard Oil %s"):format(tostring(top),
                tostring(shadow), tostring(wizard)))
        end
    end)

    -- A dual wielder's temporary enchantments are simmed on each hand (EnchantSimValues' offHand), and each hand's
    -- row scores by its own: a Combat rogue's main hand takes Instant Poison VI, the off hand Deadly Poison V, as in
    -- simbot's sweep (203.4 and 63.8 attack power on the main hand, 165.9 and 334.5 on the off hand). Without an
    -- off-hand value the off hand scores by the main hand's.
    try("temporary enchantments by hand", function()
        local A = GSI_EnchantAdvisor
        local LFTD = LibStub("LibForeverTrinketData-1.0")
        local saved, worn, class = LFTD.EnchantSimValues, GetInventoryItemLink, UnitClass
        GetInventoryItemLink = function(unit, slot)
            if slot == 16 or slot == 17 then return fakeLink(50000 + slot) end
            return worn(unit, slot)
        end
        UnitClass = function() return "Rogue", "ROGUE", 4 end
        local function scores(slotID)
            local opts = A:TempOptions(slotID, 13, 2, "ST") or {}
            local out = {}
            for _, o in ipairs(opts) do out[o.x.n] = o.score end
            return out, opts[1] and opts[1].x.n
        end
        local main, mainTop, off, offTop, mainOnly, mainOnlyTop, ap
        local ok, err = pcall(function()
            GSI_ClassicData._cachedPlayerClass = "ROGUE"
            LFTD.EnchantSimValues = { specs = {
                rogue_dps = { ref = "AttackPower", iterations = 1, items = { [625] = 203.4, [2630] = 63.8 },
                    offHand = { [625] = 165.9, [2630] = 334.5 } },
            } }
            main, mainTop = scores(16)
            off, offTop = scores(17)
            LFTD.EnchantSimValues = { specs = {
                rogue_dps = { ref = "AttackPower", iterations = 1, items = { [625] = 203.4, [2630] = 63.8 } },
            } }
            mainOnly, mainOnlyTop = scores(17)
            ap = GSI_StatWeights:GetWeights(2, "ST").AttackPower
        end)
        GSI_ClassicData._cachedPlayerClass = nil
        LFTD.EnchantSimValues = saved
        GetInventoryItemLink, UnitClass = worn, class
        if not ok then error(err, 0) end
        assert((ap or 0) > 0, "Combat gives attack power no weight")
        local want = {
            { "main hand", main, "Instant Poison VI", 203.4 }, { "main hand", main, "Deadly Poison V", 63.8 },
            { "off hand", off, "Instant Poison VI", 165.9 }, { "off hand", off, "Deadly Poison V", 334.5 },
            { "off hand without its own values", mainOnly, "Deadly Poison V", 63.8 },
        }
        for _, w in ipairs(want) do
            local got = w[2][w[3]]
            if not (got and math.abs(got - w[4] * ap) < 1e-6) then
                problem(("%s on a rogue's %s scores %s, not its simmed %s attack power"):format(w[3], w[1],
                    tostring(got), tostring(w[4])))
            end
        end
        if mainTop ~= "Instant Poison VI" then problem("the best poison for a rogue's main hand is " .. tostring(mainTop)) end
        if offTop ~= "Deadly Poison V" then problem("the best poison for a rogue's off hand is " .. tostring(offTop)) end
        if mainOnlyTop ~= "Instant Poison VI" then
            problem("without off-hand values the best poison for a rogue's off hand is " .. tostring(mainOnlyTop))
        end
    end)

    -- A simmed enchantment value (EnchantSimValues: the procs, in points of a reference stat) takes the place of
    -- the hand-made one for the spec it was simmed for, with the survival part of the hand-made value beside it
    -- (Lifestealing's Stamina); never below 0; a tank scored for survival, and a healer tree the sweep did not
    -- sim (Discipline), keep their hand-made values.
    try("simmed enchantment values", function()
        local EB = GSI_EnchantBonus
        local LFTD = LibStub("LibForeverTrinketData-1.0")
        local saved = LFTD.EnchantSimValues
        local results = {}
        local ok, err = pcall(function()
            local handMadeProt = EB:ScoreEnchant(1900, nil, 3, "Survival")
            local handMadeDisc
            GSI_ClassicData._cachedPlayerClass = "PRIEST"
            handMadeDisc = EB:ScoreEnchant(8216, nil, 1)
            GSI_ClassicData._cachedPlayerClass = nil
            LFTD.EnchantSimValues = { specs = {
                warrior_dps = { ref = "AttackPower", iterations = 1, items = { [1900] = 30, [1898] = 12, [803] = -4 } },
                warrior_protection = { ref = "AttackPower", iterations = 1, items = { [1900] = 9 } },
                priest_healer = { ref = "HealingPower", iterations = 1, items = { [8216] = 50 } },
            } }
            local arms = GSI_StatWeights:GetWeights(1)
            results.crusader = { EB:ScoreEnchant(1900, nil, 1), 30 * arms.AttackPower }
            results.lifestealing = { EB:ScoreEnchant(1898, nil, 1), 12 * arms.AttackPower + 5 * (arms.Stamina or 0) }
            results.fiery = { EB:ScoreEnchant(803, nil, 1), 0 }
            results.prot = { EB:ScoreEnchant(1900, nil, 3, "Survival"), handMadeProt }
            GSI_ClassicData._cachedPlayerClass = "PRIEST"
            results.holy = { EB:ScoreEnchant(8216, nil, 2), 50 * (GSI_StatWeights:GetWeights(2).HealingPower or 0) }
            results.disc = { EB:ScoreEnchant(8216, nil, 1), handMadeDisc }
        end)
        GSI_ClassicData._cachedPlayerClass = nil
        LFTD.EnchantSimValues = saved
        if not ok then error(err, 0) end
        assert(results.crusader[2] > 0, "Arms gives attack power no weight")
        for name, r in pairs(results) do
            if math.abs(r[1] - r[2]) > 1e-6 then
                problem(("simmed enchantment %s scores %s, want %s"):format(name, tostring(r[1]), tostring(r[2])))
            end
        end
        if not (results.disc[1] > 0) then problem("Insight is worth nothing to a Discipline priest without a sim") end
    end)

    -- Old gear in the bags. The tabs above saw empty ones, so the rows of the Clean-up list were never
    -- built. Here the backpack holds gear of each kind the list knows (worse than what is worn, lighter
    -- armor, unusable), and the list is filled and clicked in each state its rows have: nothing to do
    -- with the gear here, a merchant to sell it to, Disenchant known. Selling and disenchanting reach
    -- the client as calls that do nothing here, so the gear stays in the bags.
    stage = label .. " clean-up list"
    try("the list", function()
        bagItems = { 20001, 20007, 30005, 40018 }
        local lighterArmor = GearSetImproverDB.junkIncludeOtherArmor
        GearSetImproverDB.junkIncludeOtherArmor = true   -- off by default, and the cloth is listed only with it
        local kinds = {}
        for _, item in ipairs(GSI_UI.ScanBagsForJunk()) do
            kinds[item.isUnusable and "unusable" or item.isOtherArmor and "lighter" or "worse"] = true
        end
        if not (kinds.worse and kinds.lighter and kinds.unusable) then
            problem("the bags do not give the list old gear of all three kinds")
        end

        local before = #created
        local frame = newWidget("Frame", nil, GSI_UI.mainFrame.content)
        GSI_UI:DrawJunk(frame)
        local function fill(state)
            -- the window's own list, the way the window fills it, and one outside the window's pcall
            try("SelectTab, " .. state, function() GSI_UI:SelectTab("JUNK") end)
            try("UpdateJunkList, " .. state, function() GSI_UI:UpdateJunkList(frame) end)
            runTimers()
            clickNew(before, "clean-up list, " .. state)
            GearSetImproverDB.lockedCleanUpItems = nil   -- the clicks locked gear away: the next state lists it again
        end
        fill("no merchant and no Disenchant")
        MerchantFrame:Show()
        fill("at a merchant")
        MerchantFrame:Hide()
        knownSpells[13262] = true   -- Disenchant
        fill("Disenchant known")
        GearSetImproverDB.junkIncludeOtherArmor = lighterArmor
    end)
    bagItems, knownSpells = {}, {}

    stage = label .. " equipment set variants"
    local equipmentSets, decodeLocation = C_EquipmentSet, EquipmentManager_GetLocationData
    try("only the saved suffix is protected", function()
        local saved = "|cff0070dd|Hitem:20001::::::123:0:60:::::|h[Test item of the Bear]|h|r"
        local spare = "|cff0070dd|Hitem:20001::::::456:0:60:::::|h[Test item of the Tiger]|h|r"
        bagItems = { spare, saved }
        C_EquipmentSet = setmetatable({
            GetEquipmentSetIDs = function() return { 1 } end,
            GetEquipmentSetID = function(name) if name == "Variant test" then return 1 end end,
            GetItemIDs = function() return { [INVSLOT_HEAD] = 20001 } end,
            GetItemLocations = function() return { [INVSLOT_HEAD] = 200 } end,
        }, { __index = equipmentSets })
        EquipmentManager_GetLocationData = function()
            return { isPlayer = true, isBags = true, bag = 0, slot = 2 }
        end
        GSI_CompareEngine:ResetCache()
        -- a spec not played: the spec played would take the stronger head worn in its place
        local notPlayed = (GSI_StatWeights:GetActiveSpecIndex() == 1) and 2 or 1
        local setup = GSI_CompareEngine:GetSetSetup("Variant test", notPlayed, "ST")
        assert(setup and setup[INVSLOT_HEAD] and setup[INVSLOT_HEAD].link == saved, "wrong variant used for set scoring")
        local items = GSI_UI:ScanBagsForJunk()
        assert(#items == 1 and items[1].link == spare, "the spare suffix should be listed and the saved suffix protected")
    end)
    -- A set saved before the player had the two-hander and the ring worn now: its main hand is empty (0),
    -- its first ring slot too, and the ring worn there is the set's second one. A weaker two-hander from
    -- the bags loses against the set as it does against the weapon worn, instead of gaining its whole score.
    try("a slot the set left empty keeps the item worn", function()
        local weaker = fakeLink(20016)
        bagItems = { weaker }
        C_EquipmentSet = setmetatable({
            GetEquipmentSetIDs = function() return { 2 } end,
            GetEquipmentSetID = function(name) if name == "Saved earlier" then return 2 end end,
            GetItemIDs = function()
                return { [INVSLOT_HEAD] = 10001, [INVSLOT_MAINHAND] = 0, [INVSLOT_FINGER2] = 10011 }
            end,
            GetItemLocations = function() return {} end,
        }, { __index = equipmentSets })
        GSI_CompareEngine:ResetCache()
        local setup, base = GSI_CompareEngine:GetSetSetup("Saved earlier", 1, "ST")
        assert(setup, "the set has no setup")
        local mh = setup[INVSLOT_MAINHAND]
        assert(mh and mh.link == fakeLink(10016), "the set's empty main hand does not hold the weapon worn")
        assert(setup[INVSLOT_FINGER1] == nil, "the ring worn is counted twice: in both of the set's ring slots")
        local _, _, _, delta = GSI_CompareEngine:Compare(weaker, setup, base, 1, "ST")
        local _, _, _, wornDelta = GSI_CompareEngine:Compare(weaker, nil, nil, 1, "ST")
        assert(delta and delta < 0, "a weaker two-hander gains against the set: " .. tostring(delta))
        assert(math.abs(delta - wornDelta) < 0.01,
            string.format("against the set %.2f, against the gear worn %.2f", delta, wornDelta))
    end)
    -- A set saved long ago, behind the gear worn in every slot, each slot one of the ways a set falls behind:
    -- the slot empty, ignored, an item the player no longer has (not worn, not in the bags, not in the bank
    -- as last seen) or an older one still in the bags. For the spec played, an item from the bags is compared
    -- with the gear worn in each slot, as its line without the set would; for another spec the set keeps its
    -- older items, and a slot it cannot fill keeps the item worn, as putting the set on leaves it.
    try("a set behind the gear worn compares the spec played with the gear worn, in every slot", function()
        local active = GSI_StatWeights:GetActiveSpecIndex()
        local other = (active == 1) and 2 or 1
        local slots = {}
        for slot in pairs(EQUIP_LOC) do slots[#slots + 1] = slot end
        table.sort(slots)
        local KINDS = { "empty", "ignored", "missing", "older" }
        local ids, ignoredSlots, kindOf = {}, {}, {}
        bagItems = {}
        for i, slot in ipairs(slots) do
            local kind = KINDS[(i - 1) % #KINDS + 1]
            kindOf[slot] = kind
            if kind == "empty" then
                ids[slot] = 0
            elseif kind == "ignored" then
                ids[slot], ignoredSlots[slot] = 1, true
            elseif kind == "missing" then
                ids[slot] = 29000 + slot
            else
                ids[slot] = 20000 + slot
                bagItems[#bagItems + 1] = fakeLink(20000 + slot)
            end
        end
        C_EquipmentSet = setmetatable({
            GetEquipmentSetIDs = function() return { 3 } end,
            GetEquipmentSetID = function(name) if name == "Long ago" then return 3 end end,
            GetItemIDs = function() return ids end,
            GetItemLocations = function() return {} end,
            GetIgnoredSlots = function() return ignoredSlots end,
        }, { __index = equipmentSets })
        local bankWas = GearSetImproverDB.bankLinks
        GearSetImproverDB.bankLinks = { [UnitGUID("player")] = {} }   -- the bank was seen, and it is empty
        GSI_CompareEngine:ResetCache()

        local setup = GSI_CompareEngine:GetSetSetup("Long ago", other, "ST")
        assert(setup, "the set has no setup")
        for _, slot in ipairs(slots) do
            local want = (kindOf[slot] == "older") and fakeLink(20000 + slot) or fakeLink(10000 + slot)
            local got = setup[slot] and setup[slot].link
            if got ~= want then
                problem(string.format("spec not played, slot %d (%s): the set holds %s", slot, kindOf[slot], tostring(got)))
            end
        end

        local setupNow, base = GSI_CompareEngine:GetSetSetup("Long ago", active, "ST")
        for _, slot in ipairs(slots) do
            local hovered = fakeLink(20000 + slot)
            local _, _, _, delta = GSI_CompareEngine:Compare(hovered, setupNow, base, active, "ST")
            local _, _, _, wornDelta = GSI_CompareEngine:Compare(hovered, nil, nil, active, "ST")
            if not (delta and wornDelta and math.abs(delta - wornDelta) < 0.01) then
                problem(string.format("spec played, slot %d (%s): %s against the set, %s against the gear worn",
                    slot, kindOf[slot], tostring(delta), tostring(wornDelta)))
            end
        end
        GearSetImproverDB.bankLinks = bankWas
    end)
    -- The spec played wears something weaker for a while (a riding trinket, a fishing pole): its set's
    -- stronger item stays what an item is compared with
    local wornLink, wornID = GetInventoryItemLink, GetInventoryItemID
    try("a set stronger than the gear worn stays the comparison", function()
        local active = GSI_StatWeights:GetActiveSpecIndex()
        bagItems = { fakeLink(10001) }
        GetInventoryItemLink = function(unit, slot)
            if slot == INVSLOT_HEAD then return fakeLink(20001) end
            return wornLink(unit, slot)
        end
        GetInventoryItemID = function(unit, slot)
            if slot == INVSLOT_HEAD then return 20001 end
            return wornID(unit, slot)
        end
        C_EquipmentSet = setmetatable({
            GetEquipmentSetIDs = function() return { 4 } end,
            GetEquipmentSetID = function(name) if name == "Better" then return 4 end end,
            GetItemIDs = function() return { [INVSLOT_HEAD] = 10001 } end,
            GetItemLocations = function() return {} end,
        }, { __index = equipmentSets })
        GSI_CompareEngine:ResetCache()
        local setup = GSI_CompareEngine:GetSetSetup("Better", active, "ST")
        local head = setup and setup[INVSLOT_HEAD] and setup[INVSLOT_HEAD].link
        assert(head == fakeLink(10001), "the set's stronger head gave way to the weaker one worn: " .. tostring(head))
    end)
    GetInventoryItemLink, GetInventoryItemID = wornLink, wornID
    C_EquipmentSet, EquipmentManager_GetLocationData = equipmentSets, decodeLocation
    bagItems = {}
    GSI_CompareEngine:ResetCache()

    -- Dual spec: a spec's line reads the talents of the group that plays the spec and the gear of its set, not the
    -- talents active now and the gear worn. The set and its spec's talents together pass a cap the set alone does
    -- not reach, and the stat past the cap is worth next to nothing on the item compared: so with either group
    -- active and either gear worn, the score and the difference are the same.
    stage = label .. " set and talents of the spec compared"
    for _, case in ipairs({
        -- a Cat with 6% hit on the set and 4% from Nature's Reach; 8% is the cap
        { what = "hit of a Cat set", class = "DRUID", classID = 11, tree = 1089, spec = 3, lead = 2, other = 4, otherLead = 3,
            node = 104929, ranks = 2, talentGives = 4, stat = "ITEM_MOD_HIT_RATING_SHORT", perItem = 10, rating = 10,
            main = "ITEM_MOD_AGILITY_SHORT", mode = "ST" },
        -- a Protection warrior with 126 defense on the set and 20 from Anticipation; 440 is the cap
        { what = "defense of a tank set", class = "WARRIOR", classID = 1, tree = 1117, spec = 3, lead = 3, other = 1, otherLead = 1,
            node = 105975, ranks = 5, talentGives = 20, stat = "ITEM_MOD_DEFENSE_SKILL_RATING_SHORT", perItem = 21, rating = 1,
            main = "ITEM_MOD_STAMINA_SHORT", mode = "Survival", defense = true },
    }) do
        local SLOTS, CAPPED = { 1, 3, 5, 6, 7, 8, 9, 10 }, { [1] = true, [3] = true, [5] = true, [6] = true, [8] = true, [10] = true }
        local SET, OTHER = 30100, 30200   -- + slot: the spec's set, the other spec's gear
        local HOVERED = fakeLink(30307)
        local db = rawget(_G, "GearSetImproverDB")
        local group, worn, ranks = 1, SET, case.ranks
        local restore = {}
        local function swap(t, name, value)
            restore[#restore + 1] = { t, name, rawget(t, name) }
            rawset(t, name, value)
        end
        local function stats(item)
            local id = itemId(item)
            if not id then return nil end
            local slot = id % 100
            if id == 30307 then return { [case.main] = 5, [case.stat] = case.perItem } end
            if id == SET + slot then return { [case.main] = 20, [case.stat] = CAPPED[slot] and case.perItem or nil } end
            return { ITEM_MOD_INTELLECT_SHORT = 20 }
        end
        local function wornStat() return worn == SET and 6 * case.perItem / case.rating or 0 end
        local function talentStat() return group == 1 and ranks * case.talentGives / case.ranks or 0 end
        swap(_G, "UnitClass", function() return case.class, case.class, case.classID end)
        statsNow = stats
        swap(_G, "GetInventoryItemLink", function(_, slot)
            for _, s in ipairs(SLOTS) do if s == slot then return fakeLink(worn + slot) end end
        end)
        swap(_G, "GetInventoryItemID", function(_, slot)
            for _, s in ipairs(SLOTS) do if s == slot then return worn + slot end end
        end)
        -- the client's own numbers: the talents active and the gear worn
        swap(_G, "GetHitModifier", function() return case.defense and 0 or talentStat() end)
        swap(_G, "GetCombatRatingBonus", function() return case.defense and 0 or wornStat() end)
        swap(_G, "UnitDefenseSkill", function() return 300, case.defense and talentStat() + wornStat() or 0 end)
        swap(_G, "GetNumSpecGroups", function() return 2 end)
        swap(GSI_StatWeights, "GetPrimaryTalentTab", function() return group == 1 and case.lead or case.otherLead end)
        swap(C_SpecializationInfo, "GetActiveSpecGroup", function() return group end)
        swap(C_SpecializationInfo, "GetCombatConfigIDForSpecGroup", function(g) return g end)
        swap(C_ClassTalents, "GetActiveConfigID", function() return group end)
        swap(C_Traits, "GetConfigInfo", function(cfg) if cfg == 1 or cfg == 2 then return { treeIDs = { case.tree } } end end)
        swap(C_Traits, "GetTreeNodes", function() return { case.node } end)
        swap(C_Traits, "GetNodeInfo", function(cfg, node)
            if node == case.node then return { ranksPurchased = cfg == 1 and ranks or 0, maxRanks = case.ranks } end
        end)
        swap(C_Traits, "GetGroupDisplayInfoByTreeID", function()
            return { { groupID = 1, orderIndex = 1 }, { groupID = 2, orderIndex = 2 }, { groupID = 3, orderIndex = 3 } }
        end)
        swap(C_Traits, "GetGroupCurrencyInfo", function(cfg)
            return { { traitNodeGroupID = cfg == 1 and case.lead or case.otherLead, currencyInfos = { { spent = 31 } } } }
        end)
        swap(_G, "C_EquipmentSet", setmetatable({
            GetEquipmentSetIDs = function() return { 5 } end,
            GetEquipmentSetID = function(name) if name == "Of the spec" then return 5 end end,
            GetItemIDs = function()
                local ids = {}
                for _, s in ipairs(SLOTS) do ids[s] = SET + s end
                return ids
            end,
            GetItemLocations = function() return {} end,
        }, { __index = equipmentSets }))
        for _, k in ipairs({ "selectedSpec", "specAuto", "feralSpec", "specTalentGroups", "weightMode", "tankMode" }) do
            swap(db, k, nil)
        end
        db.feralSpec, db.weightMode, db.tankMode = 3, "ST", "Survival"
        local cachedClass = GSI_ClassicData._cachedPlayerClass
        GSI_ClassicData._cachedPlayerClass = nil

        local function forget()
            GSI_TalentIntegration:Invalidate()
            GSI_StatWeights:InvalidateSpecCache()
            GSI_StatWeights:InvalidateCache()
            GSI_ItemScore:ResetCache()
            GSI_OptimizationEngine:ResetCache()
            GSI_CompareEngine:ResetCache()
        end
        local function line(activeGroup, gear)
            group, worn = activeGroup, gear
            bagItems = {}
            for i, s in ipairs(SLOTS) do bagItems[i] = fakeLink((gear == SET and OTHER or SET) + s) end
            forget()
            local setup, base = GSI_CompareEngine:GetSetSetup("Of the spec", case.spec, case.mode)
            assert(setup and setup[7] and setup[7].link == fakeLink(SET + 7), "the set's legs are not in its setup")
            local _, _, score, delta = GSI_CompareEngine:Compare(HOVERED, setup, base, case.spec, case.mode)
            return score, delta
        end
        try(case.what, function()
            local score, delta = line(1, SET)
            if GSI_StatWeights:GetActiveSpecIndex() ~= case.spec then problem("the first group does not play the spec") end
            for _, at in ipairs({
                { "the other spec's talents and gear", 2, OTHER },
                { "the other spec's talents", 2, SET },
                { "the other spec's gear", 1, OTHER },
            }) do
                local s, d = line(at[2], at[3])
                if math.abs(s - score) > 0.01 or math.abs(d - delta) > 0.01 then
                    problem(string.format("%s: %.2f (%+.2f) with its own talents and gear on, %.2f (%+.2f) with %s",
                        case.what, score, delta, s, d, at[1]))
                end
            end
            ranks = 0
            local below = line(2, OTHER)
            if below <= score + 0.01 then
                problem(string.format("%s: %.2f with the talent, %.2f without: the talent does not count", case.what, score, below))
            end
        end)
        for i = #restore, 1, -1 do rawset(restore[i][1], restore[i][2], restore[i][3]) end
        GSI_ClassicData._cachedPlayerClass = cachedClass
        bagItems, statsNow = {}, nil
        forget()
    end

    -- The score lines are made from the items worn when the tooltip is drawn: a chest from the bags shows a
    -- loss against the stronger one worn, and once that very chest is worn, the next tooltip shows no
    -- difference, though no event told the addon of the swap
    stage = label .. " tooltip"
    local wornLink, wornID = GetInventoryItemLink, GetInventoryItemID
    try("tooltip lines follow the gear worn now", function()
        local lines = {}
        local tip = {
            NumLines = function() return #lines end,
            AddLine = function(_, text) lines[#lines + 1] = tostring(text) end,
            AddDoubleLine = function(_, left, right) lines[#lines + 1] = tostring(left) .. "  " .. tostring(right) end,
            Show = function() end,
        }
        local hovered = fakeLink(20005)
        local function draw()
            for i = #lines, 1, -1 do lines[i] = nil end
            GSI_TooltipHook.AppendScoreToTooltip(tip, hovered)
            return table.concat(lines, "\n")
        end
        local before = draw()
        assert(before:find("(-", 1, true), "a weaker chest than the one worn should show a loss:\n" .. before)
        GetInventoryItemLink = function(unit, slot)
            if slot == 5 then return hovered end
            return wornLink(unit, slot)
        end
        GetInventoryItemID = function(unit, slot)
            if slot == 5 then return 20005 end
            return wornID(unit, slot)
        end
        local after = draw()
        assert(after:find("(+0.0)", 1, true), "the chest worn compared with itself should show no difference:\n" .. after)
    end)
    GetInventoryItemLink, GetInventoryItemID = wornLink, wornID
    GSI_CompareEngine:ResetCache()

    -- A ring or a trinket goes where it adds most: in the weaker one's place, whichever slot that is, or in
    -- the empty slot, where it adds its whole score; two equal ones give the first slot. The one worn in the
    -- second slot, compared with itself, shows no difference.
    stage = label .. " paired slots"
    for _, pair in ipairs({
        { name = "ring", first = INVSLOT_FINGER1, second = INVSLOT_FINGER2 },
        { name = "trinket", first = INVSLOT_TRINKET1, second = INVSLOT_TRINKET2 },
    }) do
        local first, second = pair.first, pair.second
        local strong, strong2, weak = fakeLink(10000 + first), fakeLink(10100 + first), fakeLink(20000 + first)
        local candidate = fakeLink(10200 + first)   -- as strong as the strong ones
        local function compare(item, worn1, worn2)
            GetInventoryItemLink = function(unit, slot)
                if slot == first then return worn1 end
                if slot == second then return worn2 end
                return wornLink(unit, slot)
            end
            GetInventoryItemID = function(unit, slot)
                if slot == first or slot == second then return itemId(slot == first and worn1 or worn2) end
                return wornID(unit, slot)
            end
            GSI_CompareEngine:ResetCache()
            local link, _, score, delta, _, slot = GSI_CompareEngine:Compare(item)
            return slot, delta, link, score
        end
        try("a " .. pair.name .. " is compared with both worn", function()
            local slot, gain, link = compare(candidate, strong, weak)
            assert(slot == second and link == weak and gain > 0,
                string.format("the weaker one is second: slot %s, %s", tostring(slot), tostring(gain)))
            local slot1, gain1, link1 = compare(candidate, weak, strong)
            assert(slot1 == first and link1 == weak and math.abs(gain1 - gain) < 0.01,
                string.format("the weaker one is first: slot %s, %s, not %s", tostring(slot1), tostring(gain1), tostring(gain)))
            for empty, want in pairs({ [first] = first, [second] = second }) do
                local at, delta, over, score = compare(weak, empty ~= first and strong or nil,
                    empty ~= second and strong or nil)
                assert(at == want and over == nil and delta > 0 and math.abs(delta - score) < 0.1,
                    string.format("slot %d empty: slot %s, %s of %s", empty, tostring(at), tostring(delta), tostring(score)))
            end
            local tie, none = compare(candidate, strong, strong2)
            assert(tie == first and none == 0, string.format("two equal ones: slot %s, %s", tostring(tie), tostring(none)))
            local own, same = compare(weak, strong, weak)
            assert(own == second and same == 0, string.format("the second one itself: slot %s, %s", tostring(own), tostring(same)))
        end)
    end
    GetInventoryItemLink, GetInventoryItemID = wornLink, wornID
    GSI_CompareEngine:ResetCache()

    -- Set bonuses without stats: the hand-made values (GSI_Overrides.Sets) fit the set data, and a
    -- whole set, a partial one and the next piece's tooltip line count a bonus that changes an
    -- ability (Battlegear of Glory 5: Bloodrage) and one that procs (Battlegear of Heroism 4). The
    -- simmed set bonus values would take their place, so these run without them; their own case
    -- comes last.
    stage = label .. " set bonus effects"
    local LFTD = LibStub("LibForeverTrinketData-1.0")
    local setSimValues = LFTD.SetSimValues
    LFTD.SetSimValues = nil
    try("hand-made set bonus values fit the set data", function()
        local LFID = LibStub("LibForeverItemData-1.0")
        local KEYS = { damagePct = true, healingPct = true, mana = true, rage = true, energy = true, heal = true }
        for setID, set in pairs(GSI_Overrides.Sets) do
            local classInfo = GSI_ClassicData.Classes[set.class or ""]
            assert(classInfo and classInfo.specs, "Overrides.Sets " .. setID .. ": class " .. tostring(set.class))
            assert(LFID:GetSet(setID), "Overrides.Sets " .. setID .. " is not in LibForeverItemData")
            for pieces, bonus in pairs(set) do
                if type(pieces) == "number" then
                    local where = "Overrides.Sets " .. setID .. " bonus " .. pieces
                    local found
                    for _, b in ipairs(LFID:GetSetBonuses(setID)) do
                        if b.pieces == pieces and not b.stats then found = b end
                    end
                    assert(found, where .. ": the set has no bonus without stats at that count")
                    assert(not found.effects, where .. " has procs in the set data; the value would hide them")
                    assert(type(bonus.why) == "string" and bonus.why ~= "", where .. " says not why")
                    for specIndex, value in pairs(bonus.specs or {}) do
                        assert(classInfo.specs[specIndex], where .. ": no spec " .. tostring(specIndex))
                        for k, v in pairs(value) do
                            if k == "stats" then
                                for stat, x in pairs(v) do
                                    assert(type(x) == "number" and x > 0, where .. " " .. stat)
                                end
                            else
                                assert(KEYS[k] and type(v) == "number" and v > 0, where .. " " .. tostring(k))
                            end
                        end
                    end
                end
            end
        end
    end)
    try("set bonuses without stats are scored", function()
        local function piece(setID, slot) return { link = fakeLink(SET_ITEM + setID * 100 + slot) } end
        local function plain(slot) return { link = fakeLink(20000 + slot) } end
        local SLOTS = { 1, 3, 5, 7, 8 }
        -- n pieces of the set in the first n slots, the same plate without a set in the rest
        local function setup(setID, n)
            local s = {}
            for i, slot in ipairs(SLOTS) do s[slot] = (i <= n) and piece(setID, slot) or plain(slot) end
            return s
        end
        local fury = 2
        local mode = GSI_StatWeights:ResolveActiveMode("WARRIOR", fury)
        local weights = GSI_StatWeights:GetWeights(fury, mode)
        local role = GSI_StatWeights:GetRole(fury, mode)
        GSI_OptimizationEngine:ResetCache()

        local function gain(setID, n, spec)
            return GSI_OptimizationEngine:EvaluateSetup(setup(setID, n), spec or fury)
                - GSI_OptimizationEngine:EvaluateSetup(setup(setID, n - 1), spec or fury)
        end
        local bloodrage = GSI_ItemScore:GetHandMadeValueScore(GSI_Overrides:GetSetValue(2102, 5, "WARRIOR", fury), weights, role)
        assert(bloodrage > 0, "Battlegear of Glory 5 is worth nothing to Fury")
        local glory = gain(2102, 5)
        assert(math.abs(glory - bloodrage) < 0.01,
            string.format("the fifth piece of Battlegear of Glory adds %.2f, its bonus is worth %.2f", glory, bloodrage))
        assert(math.abs(gain(2103, 5)) < 0.01, "Last Stand counts for Fury")
        assert(gain(2103, 5, 3) > 0, "Last Stand does not count for Protection")
        assert(gain(1778, 4) > 0, "the proc of Battlegear of Heroism 4 does not count")

        -- the next piece's line: four worn, the fifth adds the bonus
        local worn = setup(2102, 4)
        worn[8] = nil
        local prog = GSI_SetBonus:GetThresholdProgression(piece(2102, 8).link, worn, weights, role, "WARRIOR", fury)
        assert(prog and prog.nextThreshold == 5 and prog.count == 4, "the fifth piece is not the next threshold")
        assert(math.abs(prog.nextScoreDelta - math.floor(bloodrage * 10 + 0.5) / 10) < 0.01,
            "the fifth piece's line does not count its bonus")
    end)
    GSI_OptimizationEngine:ResetCache()

    -- The Recommendations tab's quick sum knows its candidates by catalog entry: a piece of a set by its set
    -- ID adds the bonus it completes with the pieces worn in other slots, as the full score counts it; a
    -- piece that takes a slot of the same set, or is worn already, does not count itself
    try("the next piece of a set by its set ID", function()
        local fury = 2
        local mode = GSI_StatWeights:ResolveActiveMode("WARRIOR", fury)
        local weights = GSI_StatWeights:GetWeights(fury, mode)
        local role = GSI_StatWeights:GetRole(fury, mode)
        local WORN = { [1] = true, [3] = true, [5] = true, [7] = true }
        local function gloryID(slot) return SET_ITEM + 2102 * 100 + slot end
        GetInventoryItemLink = function(unit, slot)
            if WORN[slot] then return fakeLink(gloryID(slot)) end
            return wornLink(unit, slot)
        end
        GetInventoryItemID = function(unit, slot)
            if WORN[slot] then return gloryID(slot) end
            return wornID(unit, slot)
        end
        GSI_SetBonus._equippedSetsDirty = true
        local function byID(slots, itemID)
            return GSI_SetBonus:GetNextPieceScoreByID(2102, itemID, slots, weights, role, "WARRIOR", fury)
        end
        local bloodrage = GSI_ItemScore:GetHandMadeValueScore(GSI_Overrides:GetSetValue(2102, 5, "WARRIOR", fury), weights, role)
        local fifth = byID({ 8 }, gloryID(8))
        assert(math.abs(fifth - bloodrage) < 0.01,
            string.format("the fifth piece by set ID adds %.2f, its bonus is worth %.2f", fifth, bloodrage))
        local def = GSI_SetBonus:GetSetDefinition(GSI_SetBonus:GetSetNameFromLink(fakeLink(gloryID(1))))
        local fourth = GSI_SetBonus:ScoreThresholdStats(def.thresholds[4], weights, role)
            + GSI_SetBonus:ScoreThresholdEffects(def, 4, weights, role, "WARRIOR", fury)
        assert(fourth > 0, "Battlegear of Glory 4 (+24 Attack Power) is worth nothing to Fury")
        assert(math.abs(byID({ 1 }, gloryID(51)) - fourth) < 0.01,
            "a piece in place of one of its own set counts that piece as well")
        assert(math.abs(byID({ 8 }, gloryID(1)) - fourth) < 0.01, "a piece worn counts itself")
        assert(byID({ 8 }, gloryID(8)) == fifth, "the same piece scores differently twice")
        local found = false
        for _, e in pairs(LibStub("LibForeverItemData-1.0").Catalog.items) do
            if e.set == 2102 then found = true break end
        end
        assert(found, "no catalog item is a piece of Battlegear of Glory")
    end)
    GetInventoryItemLink, GetInventoryItemID = wornLink, wornID
    GSI_SetBonus._equippedSetsDirty = true

    -- A simmed set bonus value (SetSimValues: the bonus whole, in points of a reference stat) takes the
    -- place of the hand-made value, its stats at the spec's weights taken off; a stat bonus the sim finds
    -- worth less than its stats keeps its stats only; a tank scored for survival keeps the hand-made value
    try("simmed set bonus values", function()
        local fury, prot = 2, 3
        local mode = GSI_StatWeights:ResolveActiveMode("WARRIOR", fury)
        local weights = GSI_StatWeights:GetWeights(fury, mode)
        local role = GSI_StatWeights:GetRole(fury, mode)
        local def = GSI_SetBonus:GetSetDefinition(GSI_SetBonus:GetSetNameFromLink(fakeLink(SET_ITEM + 2102 * 100 + 1)))
        local lastStand = GSI_SetBonus:GetSetDefinition(GSI_SetBonus:GetSetNameFromLink(fakeLink(SET_ITEM + 2103 * 100 + 1)))
        local function effects(d, pieces, spec, m)
            local w = GSI_StatWeights:GetWeights(spec, m)
            return GSI_SetBonus:ScoreThresholdEffects(d, pieces, w, GSI_StatWeights:GetRole(spec, m), "WARRIOR", spec, nil, m)
        end
        local handMadeProt = effects(lastStand, 5, prot, "Survival")
        assert(handMadeProt > 0, "Last Stand is worth nothing to Protection scored for survival")
        local haste = GSI_SetBonus:ScoreThresholdStats(def.thresholds[2], weights, role)
        assert(haste > 0, "Battlegear of Glory 2 (1% haste) is worth nothing to Fury")
        LFTD.SetSimValues = { specs = {
            warrior_dps = { ref = "AttackPower", iterations = 1, sets = { [2102] = { [2] = 1, [5] = 40 } } },
            warrior_protection = { ref = "AttackPower", iterations = 1, sets = { [2103] = { [5] = 7 } } },
        } }
        local simmed = effects(def, 5, fury, mode)
        assert(math.abs(simmed - 40 * weights.AttackPower) < 0.01,
            string.format("Battlegear of Glory 5 simmed at 40 Attack Power scores %.2f, want %.2f", simmed, 40 * weights.AttackPower))
        assert(effects(def, 2, fury, mode) == 0, "a stat bonus simmed below its stats adds beyond them")
        assert(math.abs(effects(lastStand, 5, prot, "Survival") - handMadeProt) < 0.01,
            "a tank scored for survival takes the simmed (threat) value")
        GSI_OptimizationEngine:ResetCache()
        local function piece(setID, slot) return { link = fakeLink(SET_ITEM + setID * 100 + slot) } end
        local function plain(slot) return { link = fakeLink(20000 + slot) } end
        local five, four = {}, {}
        for i, slot in ipairs({ 1, 3, 5, 7, 8 }) do
            five[slot] = piece(2102, slot)
            four[slot] = (i < 5) and piece(2102, slot) or plain(slot)
        end
        local gain = GSI_OptimizationEngine:EvaluateSetup(five, fury) - GSI_OptimizationEngine:EvaluateSetup(four, fury)
        assert(math.abs(gain - simmed) < 0.01,
            string.format("the fifth piece of Battlegear of Glory adds %.2f with the simmed value %.2f", gain, simmed))
    end)
    LFTD.SetSimValues = setSimValues
    GSI_OptimizationEngine:ResetCache()

    -- The score's colour (Scoring/ScoreColor.lua): every spec has a scale in each of its modes, its sets rise with
    -- their quality, and the qualities start where they should; own weights have none
    do
        local SC, SW = GSI_ScoreColor, GSI_StatWeights
        for class, data in pairs(GSI_ClassicData.Classes) do
            for spec in pairs(data.specs) do
                local tank = SW:ResolveActiveMode(class, spec, "ST") ~= "ST"
                for _, m in ipairs(tank and { "Survival", "DMG" } or { "ST", "AOE", "DPS" }) do
                    local mode = SW:ResolveActiveMode(class, spec, m)
                    local s = GSI_ScoreScale[class .. ":" .. spec .. ":" .. mode]
                    if not (s and 0 < s[1] and s[1] < s[2] and s[2] < s[3]) then
                        problem("no score scale for " .. class .. ":" .. spec .. ":" .. mode .. " (Weights/ScoreScale.lua)")
                    end
                end
            end
        end
        local scale = { 400, 600, 1000 }
        for score, want in pairs({ [0] = 0, [119] = 0, [120] = 1, [239] = 1, [240] = 2, [499] = 2, [500] = 3, [599] = 3,
            [600] = 4, [899] = 4, [900] = 5 }) do
            local got = SC:Quality(score, scale)
            if got ~= want then problem("a score of " .. score .. " has quality " .. got .. ", not " .. want) end
        end
        if SC:Paint("a |cffffffff1.0|r |cffffffffb|r", 5):find("|cffffffff1.0", 1, true) then
            problem("the score's colour code was not changed")
        end
        local db = GearSetImproverDB
        local was = db.customWeights
        db.customWeights = { ["MAGE-3:ST"] = { Intellect = 1 } }
        if SC:GetScale("MAGE", 3, "ST") then problem("own weights have a score scale") end
        if not SC:GetScale("MAGE", 2, "ST") then problem("another spec lost its scale to own weights") end
        db.customWeights = was
    end

    -- Another player under the cursor (Features/InspectScore.lua): once the cursor has rested on them GSI asks for
    -- an inspect, reads the answer and scores their gear for the spec their talents play, and writes it on their
    -- tooltip. The other player is a mage wearing the player's own gear, with the spec number the player's spec
    -- has: the optimizer's per-item cache keys (link, spec, mode, slot) are the same for both, so a score of one
    -- read from or left in the player's caches shows. Nothing is asked while the feature is off, in combat or
    -- while the inspect window is open; without talent data the line says so.
    stage = label .. " inspect score"
    local savedGlobals, savedTraits = {}, {}
    local function setGlobal(name, value)
        if savedGlobals[name] == nil then savedGlobals[name] = { rawget(_G, name) } end
        rawset(_G, name, value)
    end
    local realTooltip = rawget(_G, "GameTooltip")
    local savedMode = rawget(_G, "GearSetImproverDB").weightMode
    local savedIgnore = rawget(_G, "GearSetImproverDB").ignoreEnchants
    try("score another player's gear on their tooltip", function()
        local IS, OE, SW, CD = GSI_InspectScore, GSI_OptimizationEngine, GSI_StatWeights, GSI_ClassicData
        local db = rawget(_G, "GearSetImproverDB")
        -- single target, the mode the other player is scored in (the stages above left AoE on); enchantments left
        -- out of the scores, the default
        db.weightMode = "ST"
        db.ignoreEnchants = true
        local ownSetup = OE:GetCurrentSetup()
        local ownScore = OE:EvaluateSetup(ownSetup)
        local ownSpec = SW:GetActiveSpecIndex()
        local other, asked, hasTalents, combat = "Player-1-00000002", 0, true, false
        local playerLink, playerID = GetInventoryItemLink, GetInventoryItemID
        setGlobal("UnitExists", function(u) return u == "mouseover" or u == "player" end)
        setGlobal("UnitIsPlayer", function() return true end)
        setGlobal("UnitIsUnit", function(a, b) return a == b end)
        setGlobal("UnitGUID", function(u) return u == "mouseover" and other or "Player-1-00000001" end)
        setGlobal("UnitTokenFromGUID", function(g) return g == other and "mouseover" or nil end)
        setGlobal("UnitClass", function(u)
            if u == "mouseover" then return "Mage", "MAGE", 8 end
            return "Warrior", "WARRIOR", 1
        end)
        setGlobal("UnitRace", function(u)
            if u == "mouseover" then return "Gnome", "Gnome", 7 end
            return "Human", "Human", 1
        end)
        setGlobal("InCombatLockdown", function() return combat end)
        setGlobal("CanInspect", function() return true end)
        setGlobal("CheckInteractDistance", function() return true end)
        -- the server answers at once, with the burst of events it sends (fireEvent passes no arguments: the
        -- handler is called as INSPECT_READY calls it)
        setGlobal("NotifyInspect", function(u)
            asked = asked + 1
            assert(u == "mouseover", "the inspect was asked for " .. tostring(u))
            IS:OnInspectReady(other)
            IS:OnInspectReady(other)
        end)
        -- the other player's head carries an enchantment the player's has not: Arcanum of Focus, +8 spell damage
        local function enchanted(link, enchantID)
            return (link:gsub("item:(%d+):", function(id) return "item:" .. id .. ":" .. (enchantID or 2544) end, 1))
        end
        setGlobal("GetInventoryItemLink", function(u, slot)
            local link = playerLink(u == "mouseover" and "player" or u, slot)
            if u == "mouseover" and slot == INVSLOT_HEAD and link then return enchanted(link) end
            return link
        end)
        setGlobal("GetInventoryItemID", function(u, slot) return playerID(u == "mouseover" and "player" or u, slot) end)
        -- the inspected talents: the mage tree's three groups, most points in the tree of the player's spec number
        local ranks = { [1] = 5, [2] = 0, [3] = 3 }
        ranks[ownSpec] = 31
        local traitStubs = {
            HasValidInspectData = function() return hasTalents end,
            GetConfigInfo = function(cfg) if cfg == -1 then return { treeIDs = { 1112 } } end end,
            GetTreeNodes = function(tree) if tree == 1112 then return { 1, 2, 3 } end end,
            GetNodeInfo = function(cfg, id)
                if cfg == -1 and ranks[id] then
                    return { ranksPurchased = ranks[id], maxRanks = 31, posX = id * 1000, posY = 0,
                        groupIDs = { 100 + id }, activeEntry = { entryID = id } }
                end
            end,
            GetGroupDisplayInfoByTreeID = function(tree)
                if tree == 1112 then
                    return { { groupID = 103, orderIndex = 3 }, { groupID = 101, orderIndex = 1 }, { groupID = 102, orderIndex = 2 } }
                end
            end,
        }
        for k, fn in pairs(traitStubs) do
            savedTraits[k] = C_Traits[k]
            C_Traits[k] = fn
        end

        -- GameTooltip showing the hovered player: lines are font strings named as the client names them
        local lines = 0
        local function fontString(text)
            local fs = { text = text }
            function fs:SetText(t) self.text = t end
            function fs:GetText() return self.text end
            function fs:SetTextColor() end
            return fs
        end
        local tip = {}
        function tip:GetUnit() return "Someone", "mouseover" end
        function tip:IsShown() return true end
        function tip:GetName() return "GSI_InspectCheckTip" end
        function tip:NumLines() return lines end
        function tip:AddDoubleLine(left, right)
            lines = lines + 1
            rawset(_G, "GSI_InspectCheckTipTextLeft" .. lines, fontString(left))
            rawset(_G, "GSI_InspectCheckTipTextRight" .. lines, fontString(right))
        end
        function tip:AddLine(text) self:AddDoubleLine(text, nil) end
        function tip:Show() end
        setGlobal("GameTooltip", tip)
        local function shown()
            local out = {}
            for i = 1, lines do
                out[#out + 1] = tostring(rawget(_G, "GSI_InspectCheckTipTextLeft" .. i).text) .. " | "
                    .. tostring(rawget(_G, "GSI_InspectCheckTipTextRight" .. i).text)
            end
            return table.concat(out, "\n")
        end
        -- the tooltip drawn anew for the player under the cursor (OnTooltipCleared, then the post-call)
        local function hover(guid)
            other = guid
            fire(realTooltip, "OnTooltipCleared")
            lines = 0
            IS:OnUnitTooltip(tip)
        end

        hover("Player-1-00000002")
        if asked ~= 0 then problem("the inspect was asked for before the cursor rested on the player") end
        if not shown():find("inspecting", 1, true) and locale == "enUS" then
            problem("the tooltip does not say the player is being inspected:\n" .. shown())
        end
        runTimers()
        if asked ~= 1 then problem("one hover asked for " .. asked .. " inspects") end
        local r = IS:GetResult("Player-1-00000002")
        if not (r and r.state == "done") then
            problem("no score for the inspected player: " .. tostring(r and r.state) .. " " .. tostring(r and r.err))
        else
            if r.class ~= "MAGE" or r.spec ~= ownSpec then
                problem("scored as " .. tostring(r.class) .. " " .. tostring(r.spec) .. ", not as a mage of spec " .. ownSpec)
            end
            if type(r.score) ~= "number" or not shown():find(string.format("%.1f", r.score), 1, true) then
                problem("the tooltip does not show the score " .. tostring(r.score) .. ":\n" .. shown())
            end
            -- its colour: by the mage spec's own scale
            local SC = GSI_ScoreColor
            local scale = SC:GetScale("MAGE", r.spec, SW:ResolveActiveMode("MAGE", r.spec, "ST"))
            if not (scale and r.quality == SC:Quality(r.score, scale) and r.color) then
                problem("the other player's score has quality " .. tostring(r.quality))
            end
            if lines ~= 1 then problem("the tooltip has " .. lines .. " GSI lines, not one:\n" .. shown()) end
            -- the same gear is worth something else to a warrior, who wants its Strength
            if r.score == ownScore then problem("the mage's gear was scored with the warrior's weights") end
            -- one rule for enchantments: the head's counts in neither player's score with "Ignore item enchants"
            -- on, and in both with it off
            local who = { class = "MAGE", level = 60, race = "Gnome", raceName = "Gnome", spec = r.spec,
                talents = GSI_TalentIntegration:ReadInspectSnapshot("MAGE") }
            local mode = SW:ResolveActiveMode("MAGE", r.spec, "ST")
            local worn, bare = {}, {}
            for _, slot in ipairs(CD.EQUIP_SLOTS) do
                local link = GetInventoryItemLink("mouseover", slot)
                if link then
                    worn[slot] = { link = link, source = "inspect", slot = slot }
                    bare[slot] = { link = playerLink("player", slot), source = "inspect", slot = slot }
                end
            end
            local withEnchant = OE:EvaluateFor(who, worn, r.spec, mode)
            local without = OE:EvaluateFor(who, bare, r.spec, mode)
            if math.abs(withEnchant - r.score) > 0.01 then
                problem(string.format("the tooltip's score %.2f is not the worn gear's %.2f", r.score, withEnchant))
            end
            if withEnchant ~= without then
                problem(string.format("the other player's enchantment counted with \"Ignore item enchants\" on: "
                    .. "%.2f with it, %.2f without", withEnchant, without))
            end
            local ownEnchanted = {}
            for slot, item in pairs(ownSetup) do ownEnchanted[slot] = item end
            local head = ownSetup[INVSLOT_HEAD]
            if head then
                local copy = {}
                for k, v in pairs(head) do copy[k] = v end
                copy.link = enchanted(head.link, 1506) -- Arcanum of Voracity, +8 Strength
                ownEnchanted[INVSLOT_HEAD] = copy
            end
            if OE:EvaluateSetup(ownEnchanted) ~= ownScore then
                problem("the player's own enchantment counted with \"Ignore item enchants\" on")
            end

            -- off: both count, and the score kept from before is made again
            db.ignoreEnchants = false
            OE:ResetCache()
            IS:ResetScores()
            local counted = OE:EvaluateFor(who, worn, r.spec, mode)
            if not (counted > without) then
                problem(string.format("the other player's enchantment counts nothing: %.2f with it, %.2f without",
                    counted, without))
            end
            if head and not (OE:EvaluateSetup(ownEnchanted) > OE:EvaluateSetup(ownSetup)) then
                problem("the player's own enchantment counts nothing with \"Ignore item enchants\" off")
            end
            hover("Player-1-00000002")
            runTimers()
            r = IS:GetResult("Player-1-00000002")
            if not (r and r.state == "done" and math.abs(r.score - counted) < 0.01) then
                problem("the kept score did not follow the enchantment setting: " .. tostring(r and r.score))
            end
            -- the colour is of the gear without its enchantments, whether they count or not
            local q = SC:OfSetup(worn, 1e6, r.spec, mode, who)
            if not (r and r.quality == SC:Quality(without, scale) and q == r.quality) then
                problem("the enchantments changed the score's colour: " .. tostring(r and r.quality) .. ", " .. tostring(q))
            end
            db.ignoreEnchants = true
            OE:ResetCache()
            IS:ResetScores()
            hover("Player-1-00000002")
            runTimers()
            r = IS:GetResult("Player-1-00000002")
            asked = 1
        end
        if OE:EvaluateSetup(ownSetup) ~= ownScore then problem("scoring another player changed the player's own score") end
        if CD:GetPlayerClass() ~= "WARRIOR" or SW:GetActiveSpecIndex() ~= ownSpec then
            problem("the player's class or spec is not the player's after scoring another player")
        end

        -- hovered again: the score kept is shown, nothing is asked
        hover("Player-1-00000002")
        runTimers()
        if asked ~= 1 then problem("a player scored a moment ago was inspected again") end
        if r and not shown():find(string.format("%.1f", r.score or -1), 1, true) then
            problem("the kept score is not on the tooltip:\n" .. shown())
        end

        -- off: no line, no request
        db.inspectScores = false
        IS:Apply()
        hover("Player-1-00000003")
        runTimers()
        if lines ~= 0 or asked ~= 1 then problem("the feature asked or wrote while it was off") end
        db.inspectScores = nil
        IS:Apply()

        -- the inspect window open, or combat: nothing is asked
        local inspectFrame = newWidget("Frame", "InspectFrame")
        hover("Player-1-00000004")
        runTimers()
        if asked ~= 1 then problem("an inspect was asked for while the inspect window was open") end
        inspectFrame:Hide()
        rawset(_G, "InspectFrame", nil)
        combat = true
        hover("Player-1-00000005")
        runTimers()
        if asked ~= 1 then problem("an inspect was asked for in combat") end
        combat = false

        -- no talent data: no spec to score for, and the line says so
        hasTalents = false
        hover("Player-1-00000006")
        runTimers()
        local n = IS:GetResult("Player-1-00000006")
        if asked ~= 2 or not (n and n.state == "notalents") then
            problem("a player without talent data: " .. tostring(n and n.state) .. " after " .. asked .. " inspects")
        end
    end)
    for name, value in pairs(savedGlobals) do rawset(_G, name, value[1]) end
    for k, fn in pairs(savedTraits) do C_Traits[k] = fn end
    rawget(_G, "GearSetImproverDB").weightMode = savedMode
    rawget(_G, "GearSetImproverDB").ignoreEnchants = savedIgnore
    GSI_OptimizationEngine:ResetCache()

    -- A druid (Features/SpecSets.lua, UI/UI_SpecCards.lua): Settings has the switch for the forms and the Sets page
    -- a card that picks each form's set. With the switch on, shifting into a form puts on its set: Auto the set of
    -- the form's spec for the mode it is scored in, else the one picked on the card, or none; in combat when the
    -- combat ends, for the form the druid is in then. Leaving a form, travel form and the switch off change nothing.
    stage = label .. " druid forms"
    do
        local L, db = GSI_L, rawget(_G, "GearSetImproverDB")
        -- What the druid's clicks change. The spec lists start empty (Auto) and the weights in single target,
        -- and are put so again after the clicks
        local was, keep = {}, {}
        local KEYS = { "weightMode", "tankMode", "formSets", "formSetAutoEquip", "specSets", "specSetModes",
            "specTalentGroups", "specAuto", "selectedSpec", "feralSpec" }
        for _, k in ipairs(KEYS) do keep[k] = { db[k] } end
        local function freshSpecs()
            db.specSets, db.specSetModes, db.specTalentGroups, db.weightMode, db.tankMode = nil, nil, nil, "ST", nil
        end
        local refreshRows = GSI_UI.RefreshSpecSetRows
        local function swap(name, value)
            if was[name] == nil then was[name] = { rawget(_G, name) } end
            rawset(_G, name, value)
        end
        local function preset(name) return GSI_SpecSets.PresetSetName({ name = name }) end
        local catST, catAoE, bear, balance = preset("GSI: Cat ST"), preset("GSI: Cat AoE"), preset("GSI: Bear Def"),
            preset("GSI: Balance")
        local SETS = { catST, catAoE, bear, balance, "Mine" }
        local ids = {}
        for i, n in ipairs(SETS) do ids[n] = i end
        local formID, combat, used = nil, false, {}
        local cachedClass = GSI_ClassicData._cachedPlayerClass
        GSI_ClassicData._cachedPlayerClass = nil
        swap("UnitClass", function() return "Druid", "DRUID", 11 end)
        swap("GetShapeshiftFormID", function() return formID end)
        swap("InCombatLockdown", function() return combat end)
        swap("C_EquipmentSet", setmetatable({
            GetEquipmentSetIDs = function() local t = {} for i = 1, #SETS do t[i] = i end return t end,
            GetEquipmentSetID = function(name) return ids[name] end,
            GetEquipmentSetInfo = function(id) if SETS[id] then return SETS[id], 134400, id, false end end,
            UseEquipmentSet = function(id) used[#used + 1] = SETS[id] return true end,
        }, { __index = C_EquipmentSet }))
        db.weightMode, db.tankMode, db.formSets, db.formSetAutoEquip = "ST", nil, nil, nil
        freshSpecs()
        GSI_StatWeights:InvalidateSpecCache()
        -- Puts the druid in a form (nil: none) with the event the client sends, and gives the sets that went on
        local function shift(id, event)
            formID = id
            for i = #used, 1, -1 do used[i] = nil end
            fireEvent(event or "UPDATE_SHAPESHIFT_FORM")
            runTimers()
            return table.concat(used, ", ")
        end

        try("the druid's switch for the forms is on Settings, off by default", function()
            local before = #created
            local host = CreateFrame("Frame", nil, UIParent)
            GSI_UI:DrawSettings(host)
            GSI_UI:UpdateSettings(host)
            local label
            for i = before + 1, #created do
                if rawget(created[i], "__text") == L["Shifting into Cat, Bear or Moonkin Form puts on its set"] then label = true end
            end
            if not label then problem("a druid's Settings have no switch for the forms") end
            clickNew(before, "druid settings", host)
            host:Hide()
            if GSI_UI:IsFormSetAutoEquip() then problem("the forms' switch is on by default or stayed on") end
        end)

        GSI_SpecSets:InitFormSets()
        try("the switch off: a shift changes nothing", function()
            shift(nil)
            if shift(1) ~= "" then problem("Cat Form put on a set with the switch off") end
        end)

        try("the Sets page picks each form's set", function()
            local before = #created
            local host = CreateFrame("Frame", nil, UIParent)
            local holder = CreateFrame("Frame", nil, host)
            local cards = GSI_UI:DrawSpecCards(holder, host)
            cards:Refresh()
            runTimers()
            local card = cards.formCard
            if not (card and #card.rows == 3) then problem("a druid's Sets page has no card with three forms") return end
            local cat, bearRow = card.rows[1], card.rows[2]
            if cat.set:GetText() ~= string.format(L["Auto: %s"], catST) then
                problem("Cat Form's Auto is not the Cat ST set: " .. tostring(cat.set:GetText()))
            end
            clickNew(before, "druid sets page", host)
            freshSpecs()
            local picker = GSI_UI.specSetPicker
            -- Opens the form's list and clicks the entry with that text
            local function pick(row, text)
                picker:Hide()
                row.set:Click()
                if not picker:IsShown() then problem("the form's list did not open") return end
                for _, b in ipairs(picker.items) do
                    if b:IsShown() and b:GetText() == text then
                        b:Click()
                        runTimers()
                        return
                    end
                end
                problem("the form's list has no entry " .. text)
            end
            pick(cat, "Mine")
            if GSI_UI:GetFormSetChoice("cat") ~= "Mine" or cat.set:GetText() ~= "Mine" then
                problem("picking a set for Cat Form did not keep it")
            end
            local none = L["None: the gear stays"]
            pick(bearRow, none)
            if GSI_UI:GetFormSetChoice("bear") ~= false or bearRow.set:GetText() ~= "|cff888888" .. none .. "|r" then
                problem("None for Bear Form was not kept")
            end
            pick(bearRow, string.format(L["Auto: the %s set"], L["Feral Bear"]))
            if GSI_UI:GetFormSetChoice("bear") ~= nil then problem("Auto for Bear Form was not kept") end
            pick(bearRow, none)
            host:Hide()
        end)

        try("with the switch on, a shift puts on the form's set", function()
            db.formSetAutoEquip = true
            GSI_SpecSets:ApplyFormSets()
            shift(nil)
            local put = shift(1)
            if put ~= "Mine" then problem("Cat Form put on '" .. put .. "', not the set picked for it") end
            if shift(5) ~= "" then problem("Bear Form with None put on a set") end
            put = shift(31)
            if put ~= balance then problem("Moonkin Form on Auto put on '" .. put .. "', not the Balance set") end
            if shift(3) ~= "" or shift(nil) ~= "" then problem("travel form or leaving a form put on a set") end
            GSI_UI:SetFormSetChoice("cat", nil)
            put = shift(1)
            if put ~= catST then problem("Cat Form on Auto put on '" .. put .. "', not the Cat ST set") end
            db.weightMode = "AOE"
            shift(nil)
            put = shift(1)
            if put ~= catAoE then problem("Cat Form on Auto in AoE put on '" .. put .. "', not the Cat AoE set") end
            db.weightMode = "ST"

            shift(nil)
            combat = true
            if shift(1) .. shift(31) ~= "" then problem("a shift in combat put on a set") end
            combat = false
            put = shift(31, "PLAYER_REGEN_ENABLED")
            if put ~= balance then problem("the end of combat put on '" .. put .. "', not the set of the form the druid is in") end
            if shift(31, "PLAYER_REGEN_ENABLED") ~= "" then problem("a second end of combat put on a set again") end

            -- A client without form IDs, or with another number for the form: its spell says which it is
            swap("GetShapeshiftFormID", nil)
            swap("GetShapeshiftForm", function() return 2 end)
            swap("GetShapeshiftFormInfo", function() return 132276, true, true, 9634 end)
            if GSI_UI:GetDruidForm() ~= "bear" then problem("Dire Bear Form is not read from its spell") end
            swap("GetShapeshiftFormID", function() return 99 end)
            if GSI_UI:GetDruidForm() ~= "bear" then problem("a form with an unknown ID is not read from its spell") end
            swap("GetShapeshiftFormInfo", function() return 132144, true, true, 783 end)
            if GSI_UI:GetDruidForm() ~= nil then problem("travel form is read as one of the three forms") end
            swap("GetShapeshiftFormID", function() return formID end)

            db.formSetAutoEquip = false
            GSI_SpecSets:ApplyFormSets()
            shift(nil)
            if shift(1) ~= "" then problem("a shift put on a set after the switch was turned off") end
        end)

        for name, value in pairs(was) do rawset(_G, name, value[1]) end
        GSI_ClassicData._cachedPlayerClass = cachedClass
        for k, v in pairs(keep) do db[k] = v[1] end
        GSI_UI.RefreshSpecSetRows = refreshRows
        GSI_StatWeights:InvalidateSpecCache()
        GSI_OptimizationEngine:ResetCache()
    end

    stage = label .. " commands"
    for _, cmd in ipairs({ "", "", "gear", "best", "get", "weights", "macros", "cleanup", "help", "tutorial", "whatsnew", "changelog", "credits", "settings", "rating" }) do
        try("/gsi " .. cmd, function() GSI_UI:HandleSlashCommand(cmd) end)
        runTimers()
    end

    stage = label .. " events"
    -- Each with the payload the client sends: the head slot (1) changed; the others carry none.
    for _, e in ipairs({ { "PLAYER_EQUIPMENT_CHANGED", 1, false }, { "BAG_UPDATE_DELAYED" }, { "PLAYER_TALENT_UPDATE" },
        { "BANKFRAME_OPENED" }, { "BANKFRAME_CLOSED" }, { "EQUIPMENT_SETS_CHANGED" }, { "PLAYER_REGEN_DISABLED" },
        { "PLAYER_REGEN_ENABLED" }, { "MERCHANT_SHOW" }, { "MERCHANT_CLOSED" } }) do
        stage = label .. " event " .. e[1]
        fireEvent(unpack(e))
        runTimers()
    end
    print = _G.print
end

local realPrint = print
local locales = { ... }
if #locales == 0 then locales = DEFAULT_LOCALES end
local function report(locale, style)
    local before = #problems
    run(locale, style)
    realPrint(string.format("%s: %d widgets, %s", style and (locale .. ", " .. style .. " style") or locale, #created,
        (#problems == before) and "tabs open and their buttons click" or (#problems - before) .. " problem(s)"))
end
for _, locale in ipairs(locales) do report(locale) end
-- Once more in the other window style (UI_Style.lua): every skin function takes its other branch
report(locales[1], "blizzard")
if #problems > 0 then
    realPrint("")
    for _, p in ipairs(problems) do realPrint("FAIL " .. p) end
    os.exit(1)
end
realPrint("ui check: ok")
