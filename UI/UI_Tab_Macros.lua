-- ============================================================
-- GearSetImprover -- UI_Tab_Macros.lua (WoW Forever)
-- The Macros & Sets tab, two pages under one title: "Macros" with a card for
-- each macro of the class (MacroPresets.lua) and "Sets" with the spec cards
-- (UI_SpecCards.lua). Also /gsi command parsing and help, and the Equipment
-- Sets GSI saves for presets (names: SpecSets.lua, GSI_SpecSets).
-- ============================================================

GSI_UI = GSI_UI or {}

local L = GSI_L

local BACKDROP_TEMPLATE = _G.BackdropTemplateMixin and "BackdropTemplate" or nil
local T = GSI_UI.THEME

local print = function(...)
    if GSI_Print then
        GSI_Print(...)
    elseif not (GearSetImproverDB and (GearSetImproverDB.disableChatOutput or GearSetImproverDB.disableChat)) then
        _G.print(...)
    end
end

-- The width a page's content scrolls in, in the smallest window: the tab (748) less its left margin
-- and the scroll bar's side. A wider window widens the content (GSI_UI:FitScrollChild).
local PAGE_WIDTH = 704

-- ---------------------------------------------------------------
-- The Macros page: a card for each macro, two in a row
-- ---------------------------------------------------------------
local CARD_W, CARD_H, CARD_GAP_X, CARD_GAP_Y = 345, 60, 14, 4
local CARD_BTN_W = 116
-- A card's texts start after its icon and end where its buttons begin
local CARD_TEXT_W = CARD_W - 60 - (CARD_BTN_W + 16)

-- The macro's name, the command it runs and what that does; on the icon also how to take it
local function ShowMacroTooltip(owner, def, onIcon)
    if not def then return end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:AddLine(GSI_UI:GetPresetTitle(def), 1, 0.82, 0)
    if onIcon then
        GameTooltip:AddLine(L["Left-Click or Drag to place on Action Bar"], 0, 1, 0)
    end
    GameTooltip:AddLine(def.command, 0.4, 0.8, 1)
    if def.desc then
        GameTooltip:AddLine(L[def.desc], 0.85, 0.85, 0.85, true)
    end
    GameTooltip:Show()
end

-- A card: the macro's icon to click or drag to the action bar, its name, whether it exists, and
-- two buttons, one that does now what the macro does and one that makes the macro
local function CreateMacroCard(tab)
    local card = CreateFrame("Frame", nil, tab.cardHolder)
    card:SetSize(CARD_W, CARD_H)
    card:EnableMouse(true)

    card.hoverBg = card:CreateTexture(nil, "BACKGROUND")
    card.hoverBg:SetAllPoints()
    card.hoverBg:SetColorTexture(1, 1, 1, 0)

    card.divider = card:CreateTexture(nil, "ARTWORK")
    card.divider:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 4, 0)
    card.divider:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -4, 0)
    card.divider:SetHeight(GSI_UI:PP(1))
    card.divider:SetColorTexture(1, 1, 1, 0.08)

    GSI_UI:AddGlassSheen(card)

    card:HookScript("OnEnter", function(self)
        self.hoverBg:SetColorTexture(1, 1, 1, 0.04)
        self.divider:SetColorTexture(1, 1, 1, 0.22)
        ShowMacroTooltip(self, self.def)
    end)
    card:HookScript("OnLeave", function(self)
        self.hoverBg:SetColorTexture(1, 1, 1, 0)
        self.divider:SetColorTexture(1, 1, 1, 0.08)
        GameTooltip:Hide()
    end)

    -- The macro itself: a click or a drag puts it on the cursor (and makes it first when it is missing)
    local macroBtn = CreateFrame("Button", nil, card, BACKDROP_TEMPLATE)
    macroBtn:SetSize(40, 40)
    macroBtn:SetPoint("LEFT", 10, 0)
    GSI_UI:SkinFrame(macroBtn)
    macroBtn:SetBackdropColor(0.08, 0.08, 0.10, 1)
    macroBtn:SetBackdropBorderColor(0.22, 0.22, 0.28, 1)

    macroBtn.icon = macroBtn:CreateTexture(nil, "ARTWORK")
    macroBtn.icon:SetSize(36, 36)
    macroBtn.icon:SetPoint("CENTER")
    macroBtn.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    local highlight = macroBtn:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints(macroBtn.icon)
    highlight:SetColorTexture(1, 1, 1, 0.25)

    macroBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    macroBtn:RegisterForDrag("LeftButton")
    local function Pickup()
        if card.def then GSI_UI:PickupMacroDef(card.def) end
    end
    macroBtn:SetScript("OnClick", Pickup)
    macroBtn:SetScript("OnDragStart", Pickup)
    macroBtn:SetScript("OnEnter", function(self) ShowMacroTooltip(self, card.def, true) end)
    macroBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    card.macroBtn = macroBtn

    -- The tooltips of the two buttons are hooked after the skin, which hooks its hover look
    local equipBtn = CreateFrame("Button", nil, card, BACKDROP_TEMPLATE)
    equipBtn:SetSize(CARD_BTN_W, 22)
    equipBtn:SetPoint("TOPRIGHT", -8, -7)
    equipBtn:SetText(L["Equip best gear"])
    GSI_UI:SkinButton(equipBtn, nil, "SECONDARY")
    equipBtn:SetScript("OnClick", function()
        if card.def then GSI_UI:EquipPreset(card.def) end
    end)
    equipBtn:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(L["Equip best gear"], 1, 0.82, 0)
        GameTooltip:AddLine(L["Does now what the macro does: puts on the best gear you have for this spec and mode and saves it as an Equipment Set."], 1, 1, 1, true)
        GameTooltip:Show()
    end)
    equipBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)
    card.equipBtn = equipBtn

    local createBtn = CreateFrame("Button", nil, card, BACKDROP_TEMPLATE)
    createBtn:SetSize(CARD_BTN_W, 22)
    createBtn:SetText(L["Create"])
    GSI_UI:SkinButton(createBtn, nil, "SECONDARY")
    createBtn:SetScript("OnClick", function()
        if card.def then
            GSI_UI:EnsureMacro(card.def)
            GSI_UI:UpdateMacros(tab)
        end
    end)
    createBtn:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if card.exists then
            GameTooltip:AddLine(L["Update"], 1, 0.82, 0)
            GameTooltip:AddLine(L["Writes this macro again with GSI's command and icon."], 1, 1, 1, true)
        else
            GameTooltip:AddLine(L["Create"], 1, 0.82, 0)
            GameTooltip:AddLine(L["Makes this macro. Then click or drag its icon to put it on your action bar."], 1, 1, 1, true)
        end
        GameTooltip:Show()
    end)
    createBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)
    card.createBtn = createBtn

    card.nameText = GSI_UI:CreateText(card, "CARD_TITLE", "", "LEFT")
    card.nameText:SetPoint("TOPLEFT", macroBtn, "TOPRIGHT", 10, -5)
    card.nameText:SetWidth(CARD_TEXT_W)
    card.nameText:SetWordWrap(false)

    card.statusDot = card:CreateTexture(nil, "ARTWORK")
    card.statusDot:SetSize(6, 6)
    card.statusDot:SetPoint("TOPLEFT", card.nameText, "BOTTOMLEFT", 0, -9)
    card.statusDot:SetColorTexture(1, 1, 1, 1)

    card.statusText = GSI_UI:CreateText(card, "SMALL", "", "LEFT")
    card.statusText:SetPoint("LEFT", card.statusDot, "RIGHT", 6, 0)
    card.statusText:SetWidth(CARD_TEXT_W - 12)
    card.statusText:SetWordWrap(false)

    return card
end

-- The cards in as many columns as the page's width holds (two in the smallest window), then the
-- line about macro slots; again when the window's width changes
local function LayoutCards(tab)
    local count = tab.cardCount or 0
    local width = tab.cardHolder:GetWidth() or PAGE_WIDTH
    local columns = math.max(2, math.floor((width + CARD_GAP_X) / (CARD_W + CARD_GAP_X)))
    for i = 1, count do
        local col, line = (i - 1) % columns, math.floor((i - 1) / columns)
        local card = tab.cards[i]
        card:ClearAllPoints()
        card:SetPoint("TOPLEFT", tab.cardHolder, "TOPLEFT", col * (CARD_W + CARD_GAP_X), -line * (CARD_H + CARD_GAP_Y))
    end
    tab.cardHolder:SetHeight(math.ceil(count / columns) * (CARD_H + CARD_GAP_Y) + 34)
end

-- Which macros exist is read from the client each time: after a click here, when the window or
-- the page opens, and when macros change elsewhere
local function UpdateMacrosPage(tab)
    local playerClass = (GSI_ClassicData and GSI_ClassicData.GetPlayerClass and GSI_ClassicData:GetPlayerClass()) or select(2, UnitClass("player")) or "WARRIOR"
    local presets = GSI_UI:GetClassMacroPresets(playerClass)
    local maxAccount = MAX_ACCOUNT_MACROS or 120
    local maxCharacter = MAX_CHARACTER_MACROS or 18

    local created = 0
    for i, def in ipairs(presets) do
        local card = tab.cards[i]
        if not card then
            card = CreateMacroCard(tab)
            tab.cards[i] = card
        end
        card.def = def
        card.macroBtn.icon:SetTexture(def.icon or 134400)
        card.nameText:SetText(GSI_UI:GetPresetTitle(def))

        -- The client numbers the character's own macros after the account's
        local macroIdx = GSI_UI:FindMacro(def.name)
        card.exists = macroIdx ~= nil
        if macroIdx then
            created = created + 1
            card.statusDot:SetVertexColor(unpack(T.success))
            card.statusText:SetText(macroIdx > maxAccount and L["Created (this character)"] or L["Created (all characters)"])
            card.statusText:SetTextColor(unpack(T.success))
            card.createBtn:SetText(L["Update"])
            card.macroBtn:SetBackdropBorderColor(0, 0.8, 0, 1)
        else
            card.statusDot:SetVertexColor(unpack(T.textMuted))
            card.statusText:SetText(L["Not created yet"])
            card.statusText:SetTextColor(unpack(T.textMuted))
            card.createBtn:SetText(L["Create"])
            card.macroBtn:SetBackdropBorderColor(0.3, 0.3, 0.3, 1)
        end

        -- A macro without a set of its own (dual spec) has nothing to equip: one button, in the middle
        card.createBtn:ClearAllPoints()
        if def.noSet then
            card.equipBtn:Hide()
            card.createBtn:SetPoint("RIGHT", card, "RIGHT", -8, 0)
        else
            card.equipBtn:Show()
            card.createBtn:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -8, 7)
        end
        card:Show()
    end
    for i = #presets + 1, #tab.cards do
        tab.cards[i]:Hide()
    end
    tab.cardCount = #presets
    LayoutCards(tab)

    tab.statusText:SetText(string.format(L["%d of %d macros created."], created, #presets))
    tab.statusText:SetTextColor(unpack(created == #presets and T.success or T.textPrimary))

    local numAccount, numCharacter = GetNumMacros()
    tab.slotsText:SetText(string.format(L["Macro slots in use: %d of %d for this character, %d of %d for all your characters."],
        numCharacter or 0, maxCharacter, numAccount or 0, maxAccount))

    tab.deMacroBtn:SetShown((GSI_UI.HasDisenchantSpell and GSI_UI:HasDisenchantSpell()) and true or false)
end

local function DrawMacrosPage(tab, page)
    -- How many of the macros exist, and the buttons that are not about one card
    local strip = CreateFrame("Frame", nil, page)
    strip:SetPoint("TOPLEFT", 16, 0)
    strip:SetPoint("TOPRIGHT", -16, 0)
    strip:SetHeight(30)

    local stripLine = strip:CreateTexture(nil, "ARTWORK")
    stripLine:SetPoint("BOTTOMLEFT", strip, "BOTTOMLEFT", 0, 0)
    stripLine:SetPoint("BOTTOMRIGHT", strip, "BOTTOMRIGHT", 0, 0)
    stripLine:SetHeight(GSI_UI:PP(1))
    stripLine:SetColorTexture(1, 1, 1, 0.08)

    local createAllBtn = CreateFrame("Button", nil, strip, BACKDROP_TEMPLATE)
    createAllBtn:SetSize(150, 24)
    createAllBtn:SetPoint("RIGHT", 0, 2)
    createAllBtn:SetText(L["Create All Macros"])
    GSI_UI:SkinButton(createAllBtn, nil, "PRIMARY")
    createAllBtn:SetScript("OnClick", function()
        GSI_UI:CreateAllMacros()
    end)
    createAllBtn:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
        GameTooltip:AddLine(L["Create All Macros"], 1, 0.82, 0)
        GameTooltip:AddLine(L["Makes every macro of this page that is missing and updates the others."], 1, 1, 1, true)
        GameTooltip:Show()
    end)
    createAllBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)

    -- The Clean-up tab's disenchant macro, shown to characters who can disenchant
    local deMacroBtn = CreateFrame("Button", nil, strip, BACKDROP_TEMPLATE)
    deMacroBtn:SetSize(180, 24)
    deMacroBtn:SetPoint("RIGHT", createAllBtn, "LEFT", -8, 0)
    deMacroBtn:SetText(L["Take disenchant macro"])
    GSI_UI:SkinButton(deMacroBtn, nil, "SECONDARY")
    deMacroBtn:RegisterForDrag("LeftButton")
    local function PickupDE() if GSI_UI.PickupDisenchantMacro then GSI_UI:PickupDisenchantMacro() end end
    deMacroBtn:SetScript("OnDragStart", PickupDE)
    deMacroBtn:SetScript("OnClick", PickupDE)
    deMacroBtn:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
        GameTooltip:AddLine(L["|cffffcc00Disenchant Clean-up Macro|r"], 1, 1, 1)
        GameTooltip:AddLine(L["Click or drag to place a macro ('GSI: DE Clean') on your Action Bar that disenchants obsolete gear items from the Clean-up list one by one."], 0.9, 0.9, 0.9, true)
        GameTooltip:AddLine(L["|cff00ff00Click / Drag:|r Attach macro to cursor"], 0, 1, 0)
        GameTooltip:Show()
    end)
    deMacroBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)
    tab.deMacroBtn = deMacroBtn

    local status = GSI_UI:CreateText(strip, "CARD_TITLE", "", "LEFT")
    status:SetPoint("LEFT", 2, 2)
    status:SetPoint("RIGHT", deMacroBtn, "LEFT", -10, 0)
    status:SetWordWrap(false)
    tab.statusText = status

    local scroll = CreateFrame("ScrollFrame", "GSI_MacrosScroll", page, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", strip, "BOTTOMLEFT", 0, -10)
    scroll:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -26, 12)
    GSI_UI:SkinScrollBar(scroll)

    local holder = CreateFrame("Frame", nil, scroll)
    holder:SetSize(PAGE_WIDTH, 10)
    scroll:SetScrollChild(holder)
    tab.cardHolder = holder
    tab.cards = {}
    GSI_UI:FitScrollChild(scroll, holder, 2)
    holder:HookScript("OnSizeChanged", function() LayoutCards(tab) end)

    local slots = GSI_UI:CreateText(holder, "SMALL", "", "LEFT")
    slots:SetPoint("BOTTOMLEFT", holder, "BOTTOMLEFT", 2, 6)
    slots:SetPoint("RIGHT", holder, "RIGHT", -2, 0)
    slots:SetWordWrap(false)
    tab.slotsText = slots

    -- Macros made, renamed or deleted elsewhere (the game's macro window, another addon): the
    -- open page follows, once for a burst of changes
    local watcher = CreateFrame("Frame", nil, page)
    pcall(watcher.RegisterEvent, watcher, "UPDATE_MACROS")
    local queued = false
    watcher:SetScript("OnEvent", function()
        if queued or not page:IsVisible() then return end
        queued = true
        C_Timer.After(0.1, function()
            queued = false
            if page:IsVisible() then UpdateMacrosPage(tab) end
        end)
    end)
end

-- ---------------------------------------------------------------
-- The Sets page: the spec cards (UI_SpecCards.lua)
-- ---------------------------------------------------------------
local function DrawSetsPage(tab, page)
    local scroll = CreateFrame("ScrollFrame", "GSI_SetsScroll", page, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 16, 0)
    scroll:SetPoint("BOTTOMRIGHT", -26, 12)
    GSI_UI:SkinScrollBar(scroll)

    local holder = CreateFrame("Frame", nil, scroll)
    holder:SetSize(PAGE_WIDTH, 10)
    scroll:SetScrollChild(holder)
    GSI_UI:FitScrollChild(scroll, holder, 2)

    tab.specCards = GSI_UI:DrawSpecCards(holder, page)
end

local function DrawTooltipOrderPage(tab, page)
    local autoCheck = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
    autoCheck:SetPoint("TOPLEFT", 14, -4)
    autoCheck:SetSize(24, 24)
    local autoLabel = GSI_UI:CreateText(page, "BODY", L["Auto (active spec first)"])
    autoLabel:SetPoint("LEFT", autoCheck, "RIGHT", 6, 0)

    local scroll = CreateFrame("ScrollFrame", "GSI_TooltipOrderScroll", page, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 16, -34)
    scroll:SetPoint("BOTTOMRIGHT", -26, 12)
    GSI_UI:SkinScrollBar(scroll)

    local holder = CreateFrame("Frame", nil, scroll)
    holder:SetSize(PAGE_WIDTH, 10)
    scroll:SetScrollChild(holder)
    GSI_UI:FitScrollChild(scroll, holder, 2)

    local rows = {}

    local function GetOrderedProfiles()
        local _, playerClass = UnitClass("player")
        local allAvailable = (GSI_UI.GetClassProfiles and GSI_UI:GetClassProfiles(playerClass)) or {}
        if not GearSetImproverDB then GearSetImproverDB = {} end
        if not GearSetImproverDB.tooltipProfileOrder then GearSetImproverDB.tooltipProfileOrder = {} end

        local cfgProfiles = GearSetImproverDB.tooltipProfiles and GearSetImproverDB.tooltipProfiles[playerClass]
        local available = {}
        if cfgProfiles and type(cfgProfiles) == "table" then
            for _, p in ipairs(allAvailable) do
                if cfgProfiles[p.key] then
                    available[#available + 1] = p
                end
            end
        end
        if #available == 0 then
            available = allAvailable
        end

        local saved = GearSetImproverDB.tooltipProfileOrder[playerClass]
        if not saved or #saved == 0 then
            local list = {}
            for _, p in ipairs(available) do list[#list + 1] = p end
            return list, playerClass
        end
        local byKey = {}
        for _, p in ipairs(available) do byKey[p.key] = p end
        local list, seen = {}, {}
        for _, k in ipairs(saved) do
            if byKey[k] and not seen[k] then
                list[#list + 1] = byKey[k]
                seen[k] = true
            end
        end
        for _, p in ipairs(available) do
            if not seen[p.key] then
                list[#list + 1] = p
            end
        end
        return list, playerClass
    end

    local function SaveOrder(list, playerClass)
        local keys = {}
        for _, p in ipairs(list) do keys[#keys + 1] = p.key end
        GearSetImproverDB.tooltipProfileOrder[playerClass] = keys
    end

    local function RefreshList()
        for _, r in ipairs(rows) do r:Hide() end
        local list, playerClass = GetOrderedProfiles()
        local isAuto = not (GearSetImproverDB and GearSetImproverDB.tooltipProfileOrder and GearSetImproverDB.tooltipProfileOrder[playerClass] and #GearSetImproverDB.tooltipProfileOrder[playerClass] > 0)
        autoCheck:SetChecked(isAuto)
        local y = -4
        for i, p in ipairs(list) do
            local row = rows[i]
            if not row then
                row = CreateFrame("Frame", nil, holder, _G._BACKDROP_TEMPLATE)
                row:SetHeight(28)
                GSI_UI:SkinCard(row, 0.14, 0.14, 0.16, 0.7)

                row._label = GSI_UI:CreateText(row, "BODY", "")
                row._label:SetPoint("LEFT", 10, 0)
                row._label:SetJustifyH("LEFT")

                row._down = CreateFrame("Button", nil, row, _G._BACKDROP_TEMPLATE)
                row._down:SetSize(24, 22)
                row._down:SetPoint("RIGHT", -8, 0)
                GSI_UI:SkinButton(row._down, nil, "SECONDARY")
                local downTex = row._down:CreateTexture(nil, "ARTWORK")
                downTex:SetSize(12, 12)
                downTex:SetPoint("CENTER", 0, 0)
                downTex:SetTexture("Interface\\AddOns\\GearSetImprover\\Textures\\OverlayChevron.png")
                downTex:SetRotation(math.pi)

                row._up = CreateFrame("Button", nil, row, _G._BACKDROP_TEMPLATE)
                row._up:SetSize(24, 22)
                row._up:SetPoint("RIGHT", row._down, "LEFT", -4, 0)
                GSI_UI:SkinButton(row._up, nil, "SECONDARY")
                local upTex = row._up:CreateTexture(nil, "ARTWORK")
                upTex:SetSize(12, 12)
                upTex:SetPoint("CENTER", 0, 0)
                upTex:SetTexture("Interface\\AddOns\\GearSetImprover\\Textures\\OverlayChevron.png")

                rows[i] = row
            end
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", 0, y)
            row:SetPoint("TOPRIGHT", -12, y)
            row:Show()

            local label
            if p.specName and p.mode and p.mode ~= "" then
                label = p.specName .. " " .. p.mode
            else
                label = p.label or p.key or ""
            end
            row._label:SetText(label)

            row._up:SetEnabled(i > 1)
            row._down:SetEnabled(i < #list)
            row._up:SetScript("OnClick", function()
                if i > 1 then
                    list[i], list[i - 1] = list[i - 1], list[i]
                    SaveOrder(list, playerClass)
                    RefreshList()
                end
            end)
            row._down:SetScript("OnClick", function()
                if i < #list then
                    list[i], list[i + 1] = list[i + 1], list[i]
                    SaveOrder(list, playerClass)
                    RefreshList()
                end
            end)

            y = y - 32
        end
        holder:SetHeight(math.max(10, -y + 8))
    end

    autoCheck:SetScript("OnClick", function(self)
        local _, playerClass = UnitClass("player")
        if not GearSetImproverDB then GearSetImproverDB = {} end
        if not GearSetImproverDB.tooltipProfileOrder then GearSetImproverDB.tooltipProfileOrder = {} end
        if self:GetChecked() then
            GearSetImproverDB.tooltipProfileOrder[playerClass] = nil
        else
            local list = GetOrderedProfiles()
            SaveOrder(list, playerClass)
        end
        RefreshList()
    end)

    page:SetScript("OnShow", RefreshList)
    RefreshList()
end

-- ---------------------------------------------------------------
-- The tab: the title, the switch between the pages, a line that says
-- what the open page is for, and the page
-- ---------------------------------------------------------------
local PAGES = {
    { id = "MACROS", label = L["Macros"], hint = L["A macro is a button for your action bar. One press puts on the best gear you have for its spec and mode and saves it as a set."], draw = DrawMacrosPage },
    { id = "SETS",   label = L["Sets"],   hint = L["A spec's set is saved gear that goes on when you switch to that spec. With several sets, GSI asks which one."], draw = DrawSetsPage },
    { id = "ORDER",  label = L["Tooltip Order"], hint = L["Arrange the order in which spec values appear in item tooltips."], draw = DrawTooltipOrderPage },
}

-- Opens a page: its segment of the switch looks chosen, its line and its frame show. The choice
-- stays on the tab for the session.
local function SelectPage(tab, id)
    tab.page = id
    for _, info in ipairs(PAGES) do
        local chosen = (info.id == id)
        tab.pages[info.id]:SetShown(chosen)
        GSI_UI:SkinButton(tab.pageButtons[info.id], nil, chosen and "PRIMARY" or "SECONDARY")
        if chosen then tab.hintText:SetText(info.hint) end
    end
end

function GSI_UI:DrawMacros(parent)
    local title = self:CreateText(parent, "TITLE", L["Macros & Sets"], "LEFT")
    title:SetPoint("TOPLEFT", 16, -18)

    -- Under the title and the switch, as wide as the tab; the pages start under it
    local hint = self:CreateText(parent, "SMALL", "", "LEFT")
    hint:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -10)
    hint:SetPoint("RIGHT", parent, "RIGHT", -16, 0)
    hint:SetWordWrap(true)
    parent.hintText = hint

    -- The switch sits in the top right corner and is laid out from the right edge, so the pages
    -- are made last to first: for each its segment, its frame and what is on it
    parent.pages, parent.pageButtons = {}, {}
    local toTheRight
    for i = #PAGES, 1, -1 do
        local info = PAGES[i]

        local segment = CreateFrame("Button", nil, parent, BACKDROP_TEMPLATE)
        segment:SetSize(96, 24)
        if toTheRight then
            segment:SetPoint("RIGHT", toTheRight, "LEFT", 0, 0)
        else
            segment:SetPoint("TOPRIGHT", -16, -12)
        end
        segment:SetText(info.label)
        segment:SetScript("OnClick", function()
            SelectPage(parent, info.id)
            GSI_UI:UpdateMacros(parent)
        end)
        parent.pageButtons[info.id] = segment
        toTheRight = segment

        local page = CreateFrame("Frame", nil, parent)
        page:SetPoint("TOPLEFT", hint, "BOTTOMLEFT", -16, -10)
        page:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)
        parent.pages[info.id] = page
        info.draw(parent, page)
    end

    SelectPage(parent, PAGES[1].id)
end

-- Fills the open page; the other one is filled when it opens
function GSI_UI:UpdateMacros(parent)
    if not parent or not parent.pages then return end
    if parent.page == "SETS" then
        parent.specCards:Refresh()
    else
        UpdateMacrosPage(parent)
    end
end

-- Opens the window on this tab and on one of its pages ("MACROS" for /gsi macros)
function GSI_UI:OpenMacrosPage(id)
    self:SelectTab("MACROS")
    local tab = self.mainFrame and self.mainFrame.tabFrames and self.mainFrame.tabFrames["MACROS"]
    if tab and tab.pages and tab.pages[id] and tab.page ~= id then
        SelectPage(tab, id)
        self:UpdateMacros(tab)
    end
end

-- ===============================================================
-- SLASH COMMANDS & MACRO SUPPORT: BEST AVAILABLE
-- ===============================================================

local CLASS_SPEC_ALIASES = {
    WARRIOR = {
        [1] = { "arms", "waffen" },
        [2] = { "fury", "furor" },
        [3] = { "protection", "prot", "schutz", "tank" },
    },
    PALADIN = {
        [1] = { "holy", "heilig", "heal", "healer" },
        [2] = { "protection", "prot", "schutz", "tank" },
        [3] = { "retribution", "ret", "vergeltung", "dps" },
    },
    HUNTER = {
        [1] = { "beast mastery", "beastmastery", "bm", "beast", "tierherrschaft" },
        [2] = { "marksmanship", "mm", "marks", "treffsicherheit" },
        [3] = { "survival", "surv", "überleben", "ueberleben", "melee" },
    },
    ROGUE = {
        [1] = { "assassination", "assa", "meucheln", "dagger" },
        [2] = { "combat", "kampf", "sword", "mace" },
        [3] = { "subtlety", "sub", "täuschung", "taeuschung" },
    },
    PRIEST = {
        [1] = { "discipline", "disc", "disziplin" },
        [2] = { "holy", "heilig", "heal", "healer" },
        [3] = { "shadow", "schatten", "spriest", "dps" },
    },
    SHAMAN = {
        [1] = { "elemental", "ele", "elementar", "caster" },
        [2] = { "enhancement", "enh", "verstärkung", "verstaerkung", "melee" },
        [3] = { "restoration", "resto", "wiederherstellung", "heal", "healer" },
    },
    MAGE = {
        [1] = { "arcane", "arkan" },
        [2] = { "fire", "feuer" },
        [3] = { "frost" },
    },
    WARLOCK = {
        [1] = { "affliction", "affli", "aff", "gebrechen", "dot" },
        [2] = { "demonology", "demo", "dämonologie", "daemonologie", "pet" },
        [3] = { "destruction", "destro", "zerstörung", "zerstoerung", "burst" },
    },
    DRUID = {
        [1] = { "balance", "moonkin", "boomkin", "gleichgewicht", "owl" },
        [2] = { "feral bear", "bear", "baer", "bär", "tank", "feral tank", "guardian", "feral" },
        [3] = { "feral cat", "cat", "katze", "kitty", "feral dps", "dps" },
        [4] = { "restoration", "resto", "wiederherstellung", "heal", "healer", "tree" },
    },
}

local TANK_MODE_ALIASES = {
    survival      = "Survival",
    surv          = "Survival",
    def           = "Survival",
    defense       = "Survival",
    mitigation    = "Survival",
    ehp           = "Survival",
    ["überleben"] = "Survival",
    ueberleben    = "Survival",
    threat        = "DMG",
    aggro         = "DMG",
    dmg           = "DMG",
    dps           = "DMG",
    offtank       = "DMG",
    ot            = "DMG",
}

local DPS_MODE_ALIASES = {
    st            = "ST",
    single        = "ST",
    singletarget  = "ST",
    boss          = "ST",
    aoe           = "AOE",
    trash         = "AOE",
    multi         = "AOE",
    multitarget   = "AOE",
    cleave        = "AOE",
    swipe         = "AOE",
    smite         = "DPS", -- Discipline played for damage
}

local function ParseSpecAndModeTokens(tokens)
    local targetSpec = nil
    local targetMode = nil
    local playerClass = (GSI_ClassicData and GSI_ClassicData.GetPlayerClass and GSI_ClassicData:GetPlayerClass()) or select(2, UnitClass("player")) or "WARRIOR"

    -- Combine multi-word spec and mode phrases before single-token parsing
    local normalized = {}
    local idx = 1
    while idx <= #tokens do
        local t1 = tostring(tokens[idx]):lower()
        local t2 = tokens[idx + 1] and tostring(tokens[idx + 1]):lower()
        local pair = t2 and (t1 .. " " .. t2)
        if pair and (pair == "feral bear" or pair == "feral tank" or pair == "feral cat" or pair == "feral dps"
            or pair == "beast mastery" or pair == "single target" or pair == "multi target") then
            table.insert(normalized, pair)
            idx = idx + 2
        else
            table.insert(normalized, t1)
            idx = idx + 1
        end
    end

    for _, token in ipairs(normalized) do
        if token == "1" or token == "2" or token == "3" or token == "4" then
            targetSpec = tonumber(token)
        elseif token == "dps" and targetSpec and GSI_Config and GSI_Config.SpecHasMode
            and GSI_Config:SpecHasMode(playerClass, targetSpec, "DPS") then
            -- "disc dps": Discipline's damage mode (a priest's "dps" alone is Shadow)
            targetMode = { type = "dps", value = "DPS" }
        elseif token == "single target" then
            targetMode = { type = "dps", value = "ST" }
        elseif token == "multi target" then
            targetMode = { type = "dps", value = "AOE" }
        elseif playerClass == "DRUID" and (token == "bear" or token == "baer" or token == "bär" or token == "feral bear" or token == "feral tank" or token == "guardian") then
            targetSpec = 2
            if not targetMode or targetMode.type ~= "tank" then
                targetMode = { type = "tank", value = "Survival" }
            end
        elseif playerClass == "DRUID" and (token == "cat" or token == "katze" or token == "kitty" or token == "feral cat" or token == "feral dps") then
            targetSpec = 3
            if not targetMode or targetMode.type ~= "dps" then
                targetMode = { type = "dps", value = "ST" }
            end
        elseif playerClass == "DRUID" and (token == "resto" or token == "restoration" or token == "wiederherstellung" or token == "tree" or token == "heal") then
            targetSpec = 4
            if targetMode and targetMode.type == "tank" then
                targetMode = nil
            end
        elseif playerClass == "DRUID" and (token == "balance" or token == "moonkin" or token == "boomkin" or token == "gleichgewicht" or token == "owl") then
            targetSpec = 1
            if targetMode and targetMode.type == "tank" then
                targetMode = nil
            end
        elseif playerClass == "DRUID" and token == "feral" then
            if not targetSpec then
                targetSpec = 2
                if not targetMode then
                    targetMode = { type = "tank", value = "Survival" }
                end
            end
        else
            local matchedSpec = false
            local classSpecs = CLASS_SPEC_ALIASES[playerClass]
            if classSpecs then
                for sIdx, aliasList in pairs(classSpecs) do
                    for _, alias in ipairs(aliasList) do
                        if token == alias then
                            targetSpec = sIdx
                            matchedSpec = true
                            break
                        end
                    end
                    if matchedSpec then break end
                end
            end

            if not matchedSpec then
                if TANK_MODE_ALIASES[token] then
                    targetMode = { type = "tank", value = TANK_MODE_ALIASES[token] }
                elseif DPS_MODE_ALIASES[token] then
                    targetMode = { type = "dps", value = DPS_MODE_ALIASES[token] }
                end
            end
        end
    end

    return targetSpec, targetMode
end
GSI_UI.ParseSpecAndModeTokens = ParseSpecAndModeTokens
_G.GSI_ParseSpecAndModeTokens = ParseSpecAndModeTokens

function GSI_UI:PrintSlashHelp()
    print(L["|cffffcc00[GearSetImprover]|r Commands & Help:"])
    print(L["  |cff00ff00/gsi|r - Open / close main window"])
    print(L["  |cff00ff00/gsi gear|r - Open 'Gear'"])
    print(L["  |cff00ff00/gsi get|r - Open 'Gear to get'"])
    print(L["  |cff00ff00/gsi wish|r - Show or hide your wish list on screen"])
    print(L["  |cff00ff00/gsi cleanup|r (or |cff00ff00/gsi junk|r) - Open 'Clean-up'"])
    print(L["  |cff00ff00/gsi weights|r - Open 'Stat Weights'"])
    print(L["  |cff00ff00/gsi options|r (or |cff00ff00/gsi settings|r) - Open Addon Settings"])
    print(L["  |cff00ff00/gsi tutorial|r - Open interactive tutorial"])
    print(L["  |cff00ff00/gsi whatsnew|r - What is new in this version, in short"])
    print(L["  |cff00ff00/gsi changelog|r - Show release notes (Changelog)"])
    print(L["  |cff00ff00/gsi credits|r - View credits & acknowledgments"])
    print(L["  |cff00ff00/gsi log|r - Open Log Export window"])
    print(L["  |cff00ff00/gsi equip|r (or |cff00ff00/gsiequip|r) - Equip Best Available Gear"])
    print(L["  |cff00ff00/gsi equip <spec> [mode]|r - Equip Best Available Gear for a specific profile"])
    print(L["    |cffffffaaExamples:|r"])
    print(L["      |cffffff00/gsi equip arms|r or |cffffff00/gsi equip fury aoe|r"])
    print(L["      |cffffff00/gsi equip prot survival|r or |cffffff00/gsi equip prot threat|r"])
    print(L["      |cffffff00/gsiequip bear survival|r or |cffffff00/gsiequip cat st|r (Druid)"])
    print(L["  |cff00ff00/gsi macros|r - Open 'Macros & Sets'"])
    print(L["  |cff00ff00/gsi spec <1-3|name>|r - Pin a specialization (scores stop following your talents)"])
    print(L["  |cff00ff00/gsi spec auto|r - Follow your current talent specialization (default)"])
    print(L["  |cff00ff00/gsi set|r - Equip the current spec's Equipment Set (asks which one when there are several)"])
    print(L["  |cff00ff00/gsi toggle|r - Dual spec: switch to the other talent group, then put on that spec's set (the 'GSI Dual Spec' macro)"])
    print(L["  |cff00ff00/gsi go <spec> [mode]|r - Switch to the spec's talent group (dual spec) and put on its set, e.g. |cffffff00/gsi go bear|r"])
    print(L["  |cff00ff00/gsi dump|r - Save item/tooltip/spec diagnostics to SavedVariables (then /reload)"])
    print(L["  |cff00ff00/gsi mode <survival|threat|st|aoe|dps>|r - Switch active mode"])
    print(L["  |cff00ff00/gsi toast|r (or |cff00ff00/gsi testtoast|r) - Test on-screen upgrade toast alert"])
    print(L["  |cff00ff00/gsi anchor|r - Toggle movable screen anchor for upgrade toasts"])
    print(L["  |cff00ff00/gsi help|r - Show this command list"])
end

function GSI_UI:GetEquipmentSetNameAndIcon(specIndex, targetMode, explicitPreset)
    if explicitPreset and explicitPreset.name and not explicitPreset.noSet then
        return GSI_SpecSets.PresetSetName(explicitPreset), explicitPreset.icon or 134400
    end

    local playerClass = (GSI_ClassicData and GSI_ClassicData.GetPlayerClass and GSI_ClassicData:GetPlayerClass()) or select(2, UnitClass("player")) or "WARRIOR"
    local activeSpec = tonumber(specIndex) or GSI_StatWeights:GetActiveSpecIndex()
    local role = GSI_StatWeights:GetRole()
    local modeVal = nil

    if targetMode then
        modeVal = type(targetMode) == "table" and targetMode.value or targetMode
    else
        if role == "tank" then
            modeVal = (GearSetImproverDB and GearSetImproverDB.tankMode) or "Survival"
        else
            modeVal = (GearSetImproverDB and GearSetImproverDB.weightMode) or "ST"
        end
    end
    if modeVal and GSI_Config and GSI_Config.NormalizeWeightMode then
        modeVal = GSI_Config:NormalizeWeightMode(playerClass, activeSpec, modeVal) -- DPS: Discipline only
    end

    local presets = GSI_MACRO_PRESETS[playerClass]
    if presets then
        -- 1. Try exact match on both spec and mode
        for _, p in ipairs(presets) do
            if p.specIndex == activeSpec and p.mode and modeVal and (p.mode:upper() == modeVal:upper()) then
                return GSI_SpecSets.PresetSetName(p), p.icon or 134400
            end
        end

        -- 2. Try match on specIndex where preset has no specific mode restriction
        for _, p in ipairs(presets) do
            if p.specIndex == activeSpec and not p.mode then
                return GSI_SpecSets.PresetSetName(p), p.icon or 134400
            end
        end

        -- 3. Try match on mode only (e.g. AoE presets)
        for _, p in ipairs(presets) do
            if not p.specIndex and p.mode and modeVal and (p.mode:upper() == modeVal:upper()) then
                return GSI_SpecSets.PresetSetName(p), p.icon or 134400
            end
        end
    end

    -- Fallback: Use class spec data
    local classData = GSI_ClassicData and GSI_ClassicData.Classes and GSI_ClassicData.Classes[playerClass]
    local specData = classData and classData.specs and classData.specs[activeSpec]
    local rawSpec = specData and (specData.name or specData.nameDE) or ("Spec " .. tostring(activeSpec))
    local icon = specData and specData.icon or 134400
    return GSI_SpecSets.SpecSetNameNow(rawSpec), icon
end

function GSI_UI:SaveEquipmentSetForProfile(specIndex, targetMode, explicitPreset)
    if InCombatLockdown and InCombatLockdown() then
        return false, "in_combat"
    end

    if GearSetImproverDB and GearSetImproverDB.autoSaveEquipmentSet == false then
        return false, "disabled"
    end

    if not C_EquipmentSet then
        return false, "no_api"
    end

    local setName, icon = self:GetEquipmentSetNameAndIcon(specIndex, targetMode, explicitPreset)
    if not setName or string.len(setName) == 0 then
        return false, "invalid_name"
    end
    setName = GSI_SpecSets.Trim16(setName)
    icon = icon or 134400

    local ok, res = pcall(function()
        local setID = C_EquipmentSet.GetEquipmentSetID and C_EquipmentSet.GetEquipmentSetID(setName)

        if setID ~= nil then
            -- Set already exists: clear ignored slots and update
            if C_EquipmentSet.ClearIgnoredSlotsForSave then
                pcall(C_EquipmentSet.ClearIgnoredSlotsForSave)
            end
            local saveOk = pcall(C_EquipmentSet.SaveEquipmentSet, setID, icon)
            if not saveOk then
                pcall(C_EquipmentSet.SaveEquipmentSet, setID)
            end
            if C_EquipmentSet.ModifyEquipmentSet then
                pcall(C_EquipmentSet.ModifyEquipmentSet, setID, setName, icon)
            end
            return true, "updated", setID
        else
            -- Set does not exist yet: check capacity limit
            local maxSets = MAX_EQUIPMENT_SETS_PER_PLAYER or 10
            local numSets = (C_EquipmentSet.GetNumEquipmentSets and C_EquipmentSet.GetNumEquipmentSets()) or 0
            if numSets >= maxSets then
                print(string.format(L["|cffff0000[GearSetImprover]|r Cannot save Equipment Set: maximum limit of %d sets reached! Please delete an unused set in your Character Profile."], maxSets))
                return false, "full"
            end

            if C_EquipmentSet.CreateEquipmentSet then
                local newID = C_EquipmentSet.CreateEquipmentSet(setName, icon)
                if newID == nil and C_EquipmentSet.GetEquipmentSetID then
                    newID = C_EquipmentSet.GetEquipmentSetID(setName)
                end
                if newID ~= nil and C_EquipmentSet.SaveEquipmentSet then
                    if C_EquipmentSet.ClearIgnoredSlotsForSave then
                        pcall(C_EquipmentSet.ClearIgnoredSlotsForSave)
                    end
                    local saveOk = pcall(C_EquipmentSet.SaveEquipmentSet, newID, icon)
                    if not saveOk then
                        pcall(C_EquipmentSet.SaveEquipmentSet, newID)
                    end
                end
                return true, "created", newID
            end
        end
        return false, "unsupported"
    end)

    if ok and res then
        print(string.format(L["|cff00ff00[GearSetImprover]|r Saved Equipment Set '|cffffcc00%s|r' in Character Profile."], setName))
        if PaperDollEquipmentManagerPane_Update then
            pcall(PaperDollEquipmentManagerPane_Update)
        end
        if GearManagerDialog_Update then
            pcall(GearManagerDialog_Update)
        end
        return true, setName
    elseif not ok then
        print(string.format(L["|cffff0000[GearSetImprover]|r Error saving equipment set: %s"], tostring(res)))
        return false, tostring(res)
    end

    return false
end

function GSI_UI:EquipPreset(macroDef)
    if not macroDef or macroDef.noSet then return end
    if InCombatLockdown and InCombatLockdown() then
        print(L["|cffff0000[GearSetImprover]|r Cannot equip gear while in combat!"])
        return
    end

    local tokens = {}
    for word in (macroDef.command or ""):gmatch("%S+") do
        table.insert(tokens, word:lower())
    end
    if tokens[1] == "/gsi" then table.remove(tokens, 1) end
    if tokens[1] == "equip" or tokens[1] == "bib" then table.remove(tokens, 1) end

    local targetSpec, targetMode = ParseSpecAndModeTokens(tokens)
    if macroDef.specIndex then targetSpec = macroDef.specIndex end
    if macroDef.mode then
        local role = GSI_StatWeights:GetRole(macroDef.specIndex)
        if role == "tank" or (macroDef.mode == "Survival" or macroDef.mode == "Threat" or macroDef.mode == "DMG") then
            targetMode = { type = "tank", value = (macroDef.mode == "Threat" and "DMG" or macroDef.mode) }
        else
            targetMode = { type = "dps", value = macroDef.mode }
        end
    end

    self:EquipBestInBag(targetSpec, targetMode, nil, macroDef)
end
