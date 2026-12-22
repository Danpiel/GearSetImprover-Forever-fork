-- ============================================================
-- GearSetImprover -- UI_Tab_Settings.lua (WoW Forever)
-- The Settings tab: every setting of the addon, on five pages under one
-- title. "General" (the addon, scoring, spec and gear), "Window look"
-- (UI_Style.lua builds it), "Rating display" (the options of
-- ItemOverlay.lua), "Upgrade Toasts" and "Clean-up".
-- A page builds its controls when it is first opened, and shows the saved
-- values every time the tab is refreshed: slash commands, the Clean-up tab
-- and the window's header change them too.
-- ============================================================

GSI_UI = GSI_UI or {}

local L = GSI_L

local BACKDROP_TEMPLATE = GSI_UI.BACKDROP_TEMPLATE

-- The width a page's rows take in the smallest window: the tab (748) less its left margin and the
-- scroll bar's side. A wider window widens the rows; their controls stay where they are.
local PAGE_WIDTH = 704
local ROW_H = 28
-- In a row with a button or a slider the label ends and the control starts here
local CONTROL_X, CONTROL_W = 380, 240
local BUTTON_W = 180

-- ---------------------------------------------------------------
-- Saved values and what follows a change
-- ---------------------------------------------------------------
local function DB()
    if not GearSetImproverDB then GearSetImproverDB = {} end
    return GearSetImproverDB
end

-- A switch saved as true or false; `default` while it was never set
local function Flag(key, default)
    local v = GearSetImproverDB and GearSetImproverDB[key]
    if v == nil then return default end
    return v == true
end

local function RefreshTooltips()
    pcall(GSI_TooltipHook.RefreshShownTooltips, GSI_TooltipHook)
end

-- After a change of what counts in a score: the cached scores go, the tooltips on screen and
-- the window follow
local function ResetScores()
    GSI_ItemScore:ResetCache()
    GSI_OptimizationEngine:ResetCache()
    RefreshTooltips()
    GSI_UI:RefreshPanel(true)
end

-- ---------------------------------------------------------------
-- Rows: a page's controls go one under the other, each in a row of a
-- fixed height. A control that shows a saved value adds a function to
-- page.refreshers, which sets it from that value.
-- ---------------------------------------------------------------
local function ShowTip(owner, title, text)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:AddLine(title, 1, 0.82, 0)
    GameTooltip:AddLine(text, 1, 1, 1, true)
    GameTooltip:Show()
end

local function HideTip()
    GameTooltip:Hide()
end

-- The explanation of a row's setting shows over the whole row and over its control. The control
-- is hooked, not set: its look hooks the same scripts.
local function AddTip(row, control, title, text)
    if not text then return end
    local function Enter() ShowTip(control, title, text) end
    row:EnableMouse(true)
    row:SetScript("OnEnter", Enter)
    row:SetScript("OnLeave", HideTip)
    control:HookScript("OnEnter", Enter)
    control:HookScript("OnLeave", HideTip)
end

local function RefreshPage(page)
    for _, refresh in ipairs(page.refreshers) do refresh() end
end

-- Makes a page scroll: its rows go on page.content, from page.y down. `top` leaves room above
-- the scrolling part for what stays in place.
local function MakeScrollPage(page, id, top)
    local scroll = CreateFrame("ScrollFrame", "GSI_SettingsScroll" .. id, page, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 16, -(top or 0))
    scroll:SetPoint("BOTTOMRIGHT", -26, 12)
    GSI_UI:SkinScrollBar(scroll)

    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(PAGE_WIDTH, 10)
    scroll:SetScrollChild(content)
    GSI_UI:FitScrollChild(scroll, content, 2)
    page.content, page.y = content, 0
end

local function AddRow(page, height, gap)
    page.y = page.y + (gap or 0)
    local row = CreateFrame("Frame", nil, page.content)
    row:SetPoint("TOPLEFT", page.content, "TOPLEFT", 0, -page.y)
    row:SetPoint("TOPRIGHT", page.content, "TOPRIGHT", 0, -page.y)
    row:SetHeight(height)
    page.y = page.y + height
    page.content:SetHeight(page.y + 12)
    return row
end

-- A section's name over a line
local function AddHeader(page, text)
    local row = AddRow(page, 26, (page.y > 0) and 10 or 0)
    local label = GSI_UI:CreateText(row, "SECTION", text, "LEFT")
    label:SetPoint("LEFT", row, "LEFT", 2, 0)
    local line = row:CreateTexture(nil, "ARTWORK")
    line:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
    line:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 0)
    line:SetHeight(GSI_UI:PP(1))
    line:SetColorTexture(1, 1, 1, 0.08)
    page.y = page.y + 4
end

-- A few lines of small text
local function AddNote(page, text)
    local row = AddRow(page, 30, 8)
    local note = GSI_UI:CreateText(row, "SMALL", text, "LEFT")
    note:SetPoint("TOPLEFT", row, "TOPLEFT", 4, 0)
    note:SetPoint("RIGHT", row, "RIGHT", -8, 0)
    note:SetWordWrap(true)
    return note
end

-- A switch: the check box, its label, and `tip` on hover. get() gives what is saved, set(v) saves.
-- The label starts at the box's right edge, whatever size the window's look gives the box.
local function AddCheck(page, label, tip, get, set)
    local row = AddRow(page, ROW_H)
    local cb = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
    cb:SetPoint("LEFT", row, "LEFT", 0, 0)
    GSI_UI:SkinCheckbox(cb)

    local text = GSI_UI:CreateText(row, "BODY", label, "LEFT")
    text:SetPoint("LEFT", cb, "RIGHT", 6, 0)
    text:SetPoint("RIGHT", row, "RIGHT", -8, 0)
    text:SetWordWrap(false)

    cb:SetScript("OnClick", function(self)
        set(self:GetChecked() and true or false)
    end)
    -- A click on the label is a click on the box
    row:EnableMouse(true)
    row:SetScript("OnMouseUp", function(_, button)
        if button == "LeftButton" then cb:Click() end
    end)
    AddTip(row, cb, label, tip)

    page.refreshers[#page.refreshers + 1] = function()
        cb:SetChecked(get() and true or false)
    end
    return cb
end

-- A switch saved under GearSetImproverDB[key]; `after` runs once the new value is saved
local function AddFlagCheck(page, label, tip, key, default, after)
    return AddCheck(page, label, tip,
        function() return Flag(key, default) end,
        function(v)
            DB()[key] = v
            if after then after(v) end
        end)
end

-- Buttons in a row, left to right; each of `list` is { text, variant, onClick }
local function AddButtons(page, list, gap)
    local row = AddRow(page, 32, gap)
    local buttons = {}
    for i, def in ipairs(list) do
        local btn = CreateFrame("Button", nil, row, BACKDROP_TEMPLATE)
        btn:SetSize(BUTTON_W, 24)
        if i == 1 then
            btn:SetPoint("LEFT", row, "LEFT", 2, 0)
        else
            btn:SetPoint("LEFT", buttons[i - 1], "RIGHT", 8, 0)
        end
        btn:SetText(def[1])
        GSI_UI:SkinButton(btn, nil, def[2])
        btn:SetScript("OnClick", def[3])
        buttons[i] = btn
    end
    return buttons
end

local function AddControlLabel(row, label)
    local text = GSI_UI:CreateText(row, "BODY", label, "LEFT")
    text:SetPoint("LEFT", row, "LEFT", 4, 0)
    text:SetWidth(CONTROL_X - 14)
    text:SetWordWrap(false)
    return text
end

-- One of several choices: a button that shows the chosen one and steps through them, left click
-- to the next, right click back. `values` is a list of { value, label }.
local function AddSelect(page, label, values, get, set)
    local row = AddRow(page, ROW_H)
    AddControlLabel(row, label)

    local btn = CreateFrame("Button", nil, row, BACKDROP_TEMPLATE)
    btn:SetSize(CONTROL_W, 22)
    btn:SetPoint("LEFT", row, "LEFT", CONTROL_X, 0)
    GSI_UI:SkinButton(btn, nil, "SECONDARY")
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    local function Show()
        local value = get()
        local shown = tostring(value)
        for _, v in ipairs(values) do
            if v[1] == value then shown = v[2] end
        end
        btn:SetText(shown)
    end
    btn:SetScript("OnClick", function(_, mouse)
        local value, at = get(), 1
        for i, v in ipairs(values) do
            if v[1] == value then at = i end
        end
        -- one step on or back, around the ends of the list
        at = (mouse == "RightButton") and ((at - 2) % #values + 1) or (at % #values + 1)
        set(values[at][1])
        Show()
    end)
    AddTip(row, btn, label, L["Left click: next, right click: back."])

    page.refreshers[#page.refreshers + 1] = Show
end

-- A number: the label with the value (and `unit` after it, such as "%"), and a slider. The mouse
-- wheel is left to the page, so scrolling the page over a slider changes nothing.
local function AddSlider(page, label, tip, min, max, step, get, set, unit)
    local row = AddRow(page, ROW_H)
    local text = AddControlLabel(row, label)

    local track = CreateFrame("Frame", nil, row, BACKDROP_TEMPLATE)
    track:SetPoint("LEFT", row, "LEFT", CONTROL_X, 0)
    local slider = CreateFrame("Slider", nil, row)
    slider:SetPoint("LEFT", row, "LEFT", CONTROL_X, 0)
    GSI_UI:SkinSlider(slider, track, CONTROL_W, 8)
    slider:EnableMouse(true)
    slider:SetMinMaxValues(min, max)
    slider:SetValueStep(step)
    if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end

    local function Show(value)
        text:SetText(string.format("%s: |cffffffff%s%s|r", label, string.format((step < 1) and "%.1f" or "%d", value), unit or ""))
    end
    -- While slider.filling is set a new value is not saved: it is the saved one being shown, or
    -- one the client gave the new slider itself (the low end of its range). So nothing is saved
    -- before the slider was set from the saved value once.
    slider.filling = true
    -- Hooked, not set: the slider's look follows the value through the same script
    slider:HookScript("OnValueChanged", function(self, value)
        value = math.floor(value / step + 0.5) * step
        Show(value)
        if not self.filling then set(value) end
    end)
    AddTip(row, slider, label, tip)

    page.refreshers[#page.refreshers + 1] = function()
        local value = get()
        slider.filling = true
        slider:SetValue(value)
        slider.filling = false
        Show(value)
    end
    return slider
end

-- ---------------------------------------------------------------
-- General: the addon, what counts in a score, spec and gear
-- ---------------------------------------------------------------
local function BuildGeneralPage(page)
    MakeScrollPage(page, "General")

    AddFlagCheck(page, L["Enable GearSetImprover"], L["Scores in tooltips, upgrade toasts and the GSI window."],
        "enabled", true, RefreshTooltips)
    AddFlagCheck(page, L["Show the minimap button"], nil, "showMinimap", true,
        function(v) GSI_MinimapButton:Toggle(v) end)
    -- The Gear tab around the character as in the character window, or a row per slot
    AddSelect(page, L["Gear tab layout"], { { "doll", L["Character window"] }, { "list", L["List"] } },
        function() return GSI_UI:GetGearLayout() end,
        function(v) GSI_UI:SetGearLayout(v) end)
    AddFlagCheck(page, L["Silent mode (no chat output)"], nil, "disableChatOutput", false)
    AddFlagCheck(page, L["Save Equipment Sets when GSI equips gear"],
        L["/gsi equip saves what it put on as the spec's set (\"Cat ST\", \"Resto AoE\", ...)."],
        "autoSaveEquipmentSet", true)
    AddFlagCheck(page, L["Debug: stat weights in tooltips"], nil, "debug", false, RefreshTooltips)

    -- The window's text size, size and place (set by dragging it, UI.lua) are one for all characters
    AddHeader(page, L["WINDOW"])
    -- In percent; the text follows while the slider is dragged (UI_Shared.lua)
    AddSlider(page, L["Text size"],
        L["The size of the text in GSI's window, the Clean-up list, the upgrade toasts and the set chooser, for all your characters. Item tooltips keep the game's size; the ratings on items in bags have their own under Rating display."],
        math.floor(GSI_UI.TEXT_SCALE_MIN * 100 + 0.5), math.floor(GSI_UI.TEXT_SCALE_MAX * 100 + 0.5), 5,
        function() return math.floor(GSI_UI:GetTextScale() * 100 + 0.5) end,
        function(v) GSI_UI:SetTextScale(v / 100) end, "%")
    AddNote(page, L["Drag the window's bottom right corner to make it bigger. Its size and place are the same for all your characters."])
    local reset = AddButtons(page, {
        { L["Reset size and position"], "SECONDARY", function() GSI_UI:ResetWindowGeometry() end },
    }, 2)[1]
    local resetText = reset:GetFontString()
    reset:SetWidth(math.max(BUTTON_W, math.ceil((resetText and resetText:GetStringWidth()) or 0) + 24))

    AddHeader(page, L["SCORING"])
    AddFlagCheck(page, L["Ignore item enchants"],
        L["Scores leave enchants out, so an item is judged by itself: on item tooltips and icons, in GSI's window and in the score of another player's gear alike. Off, they count in all of these."],
        "ignoreEnchants", true,
        function(v)
            GSI_Config.IgnoreEnchants = v
            GSI_InspectScore:ResetScores()
            ResetScores()
        end)
    -- Never set, it follows the content (on in dungeons and raids): the box shows what applies now
    AddCheck(page, L["Include situational effects"],
        L["Effects that help the whole raid, such as lowering the target's armor or making it take more spell damage, count in the score. Bonuses against one kind of foe (Undead, Demons, Dragonkin) never count."],
        function() return GSI_Overrides:IsSituationalActive() end,
        function(v)
            DB().includeSituational = v
            ResetScores()
        end)
    AddCheck(page, L["Ignore item level requirements"],
        L["Items above your level count as usable: Best in Bag and its Equip buttons offer them, and upgrade toasts show them however far above your level they are. The game decides whether one can be put on; an item it refuses goes back to the bag. Tooltips and Clean-up always compare them."],
        function() return Flag("ignoreLevelRequirement", false) end,
        function(v) GSI_OptimizationEngine:SetIgnoreLevelRequirement(v) end)
    AddCheck(page, L["Also suggest lighter armor, such as leather for a warrior"],
        L["Best in Bag, upgrade toasts, tooltip comparisons and Recommendations also offer armor lighter than your class's main type: cloth for druids and rogues; cloth, leather and mail for warriors and paladins. Off, they offer the main type only. Clean-up keeps its own option."],
        function() return Flag("allowLowerArmor", true) end,
        function(v) GSI_OptimizationEngine:SetAllowLowerArmor(v) end)

    -- The spec cards themselves, with each spec's sets and tooltip lines, are on Macros & Sets
    AddHeader(page, L["SPEC AND GEAR"])
    AddCheck(page, L["Detect the spec from your talents"],
        L["Follows respecs and dual spec. Picking a spec in the GSI window's header pins it and turns this off. Feral druids: your last Cat or Bear pick decides."],
        function() return GSI_StatWeights:IsSpecAuto() end,
        function(v) GSI_StatWeights:SetSpecAuto(v) end)
    AddCheck(page, L["Equip the spec's set when your spec changes"],
        L["After a spec change the spec's set goes on (after combat if you are fighting); with several sets you pick one. Its weights go on with it."],
        function() return GSI_UI:IsSpecSetAutoEquip() end,
        function(v) DB().specSetAutoEquip = v end)
    -- Druids only; which set each form puts on is chosen on the Sets page of Macros & Sets
    if GSI_ClassicData:GetPlayerClass() == "DRUID" then
        AddCheck(page, L["Shifting into Cat, Bear or Moonkin Form puts on its set"],
            L["The form's set goes on as you shift, after combat if you are fighting. Choose each form's set at the bottom of the Sets page on Macros & Sets; Auto takes the set of the form's spec (Feral Cat, Feral Bear, Balance). Caster, travel and aquatic form change nothing."],
            function() return GSI_UI:IsFormSetAutoEquip() end,
            function(v)
                DB().formSetAutoEquip = v
                GSI_SpecSets:ApplyFormSets()
                if GSI_UI.RefreshSpecSetRows then pcall(GSI_UI.RefreshSpecSetRows) end
            end)
    end
    AddCheck(page, L["A set you put on turns its spec and weights on"],
        L["Putting on one of the sets on the spec pages (with the Equipment Manager, another addon or GSI) makes its spec the one scored and turns its weights on. The spec your talents play goes back to Auto."],
        function() return GSI_UI:IsSetChangesWeights() end,
        function(v) DB().setChangesWeights = v end)
    AddCheck(page, L["Weights picked in GSI put on their set"],
        L["Picking a mode or a spec in the GSI window's header (or /gsi mode, /gsi spec) puts on that spec's set for those weights, after combat if you are fighting. A spec without a set for them: its only set, or you choose one."],
        function() return GSI_UI:IsWeightsEquipSet() end,
        function(v) DB().weightsEquipSet = v end)
    AddCheck(page, L["Tooltips: a line for every set of every spec"],
        L["Every spec gets a tooltip line per set on its page, scored with the set's weights. Off: only the ticked lines, against the gear you wear."],
        function() return GSI_UI:IsCompareSpecSets() end,
        function(v)
            DB().compareSpecSets = v
            RefreshTooltips()
        end)

    -- The score of another player's gear on their tooltip (Features/InspectScore.lua)
    AddHeader(page, L["OTHER PLAYERS"])
    AddFlagCheck(page, L["Score other players' gear on mouseover"],
        L["Hovering another player adds the score of the gear they wear to their tooltip, for the spec their talents play. GSI asks the game for their gear as the inspect window does, without opening it: not in combat, not while the inspect window is open, only for players close enough to inspect, and at most once every 2 seconds. A score is kept for 5 minutes."],
        "inspectScores", true, function() GSI_InspectScore:Apply() end)

    AddButtons(page, {
        { L["Changelog"], "SECONDARY", function() GSI_UI:OpenChangelog() end },
        { L["Credits"], "SECONDARY", function() GSI_UI:OpenCreditsModal() end },
        { L["Log Export"], "SECONDARY", function() GSI_Logger:ShowExportWindow() end },
    }, 14)
end

-- ---------------------------------------------------------------
-- Window look: UI_Style.lua builds this page and fills it
-- ---------------------------------------------------------------
local function BuildLookPage(page)
    if GSI_UI.BuildStylePage then GSI_UI:BuildStylePage(page) end
    page.refreshers[#page.refreshers + 1] = function()
        if GSI_UI.UpdateStylePage then GSI_UI:UpdateStylePage(page) end
    end
end

-- ---------------------------------------------------------------
-- Rating display: the tooltip lines and the marks on item icons,
-- every option of GSI_ItemOverlay.OPTIONS in its order
-- ---------------------------------------------------------------
local function BuildRatingPage(page)
    local overlay = GSI_ItemOverlay

    -- The sample icons stay in place above the list, so a change of look shows on them at once
    local preview = overlay:CreatePreview(page)
    preview:SetPoint("TOPLEFT", page, "TOPLEFT", 18, -2)
    local about = GSI_UI:CreateText(page, "SMALL", L["How GSI shows whether an item is better than what you wear: numbers in tooltips, and on item icons a glow, chevrons, arrows or a number. The sample icons show the current look."], "LEFT")
    about:SetPoint("LEFT", preview, "RIGHT", 14, 0)
    about:SetPoint("RIGHT", page, "RIGHT", -30, 0)
    about:SetWordWrap(true)

    MakeScrollPage(page, "Rating", 56)
    for _, opt in ipairs(overlay.OPTIONS) do
        local function Get() return overlay:Get(opt.key) end
        local function Set(v) overlay:Set(opt.key, v) end
        if opt.header then
            AddHeader(page, opt.header)
        elseif opt.type == "toggle" then
            AddCheck(page, opt.label, opt.tip, Get, Set)
        elseif opt.type == "select" then
            AddSelect(page, opt.label, overlay.OptionValues(opt), Get, Set)
        elseif opt.type == "slider" then
            AddSlider(page, opt.label, opt.tip, opt.min, opt.max, opt.step,
                function() return tonumber(Get()) or opt.default end, Set)
        end
    end
    AddButtons(page, {
        { L["Reset to defaults"], "SECONDARY", function()
            overlay:Reset()
            RefreshPage(page)
        end },
    }, 14)

    page.refreshers[#page.refreshers + 1] = function() preview:Update() end
end

-- ---------------------------------------------------------------
-- Upgrade Toasts: whether and how they show, and where on the screen
-- ---------------------------------------------------------------
local function BuildToastsPage(page)
    MakeScrollPage(page, "Toasts")

    AddFlagCheck(page, L["Show upgrade toasts"],
        L["A toast when an item you pick up is an upgrade, with a button that puts it on. After a spec change toasts wait until the spec's set is on."],
        "enableUpgradeToast", true)
    AddFlagCheck(page, L["Pulsing glow"], nil, "toastBlink", true)
    AddFlagCheck(page, L["Alert sound"], nil, "toastPlaySound", true)
    AddSlider(page, L["Display duration (seconds)"], nil, 10, 120, 5,
        function() return tonumber(GearSetImproverDB and GearSetImproverDB.toastDuration) or 60 end,
        function(v) DB().toastDuration = v end)
    AddButtons(page, {
        { L["Test toast"], "PRIMARY", function() GSI_UpgradeToast:TestToast() end },
    }, 8)

    -- The toast's place is moved with its anchor: a box on the screen to drag, shown until it is locked
    AddHeader(page, L["POSITION"])
    local buttons = AddButtons(page, {
        { L["Move the toast"], "SECONDARY", function()
            GSI_UpgradeToast:ToggleAnchor(not GSI_UpgradeToast:IsAnchorShown())
        end },
        { L["Reset position"], "SECONDARY", function() GSI_UpgradeToast:ResetAnchor() end },
    }, 4)
    local status = AddNote(page, "")

    -- The anchor is also shown and locked by /gsi anchor and by its own Lock button: the toast
    -- module tells whoever set this hook
    local function ShowAnchorState(isShown)
        buttons[1]:SetText(isShown and L["Lock Anchor"] or L["Move the toast"])
        status:SetText(isShown and L["|cff00ff00Movable Mode Active – Drag box on screen, then click Lock.|r"]
            or L["|cff888888Status: Locked in place|r"])
    end
    GSI_UpgradeToast.OnAnchorToggled = ShowAnchorState
    page.refreshers[#page.refreshers + 1] = function()
        ShowAnchorState(GSI_UpgradeToast:IsAnchorShown())
    end
end

-- ---------------------------------------------------------------
-- Clean-up: the switches that are not about what the list shows
-- (those are the Filters of the Clean-up tab)
-- ---------------------------------------------------------------
local function BuildCleanupPage(page)
    MakeScrollPage(page, "Cleanup")

    AddCheck(page, L["Sell window at the merchant"],
        L["A window docked to the merchant with the Clean-up list and 'Sell All'."],
        function() return Flag("merchantOverlayEnabled", true) end,
        function(v) GSI_UI:SetMerchantOverlayEnabled(v) end)
    AddCheck(page, L["Skip disenchantable items when selling"],
        L["When selling all at a merchant, skip items that should be disenchanted instead. Hold Shift to sell all items anyway."],
        function() return Flag("sellSkipDisenchantable", true) end,
        function(v) GSI_UI:SetSellSkipDisenchantable(v) end)
    AddCheck(page, L["Warn when disenchant value is lower"],
        L["Uses Simple Disenchant Tooltip (plus TSM/Auctionizer) to warn before disenchanting if expected value is below Vendor or AH price."],
        function() return Flag("deValueWarning", true) end,
        function(v) GSI_UI:SetDEValueWarning(v) end)
    AddCheck(page, L["Compare AH price on Soulbound items too"],
        L["Unbound (BoE) items always compare against AH prices. Enable this to also compare AH prices on Soulbound items."],
        function() return Flag("deWarnSoulboundAH", false) end,
        function(v) GSI_UI:SetDEWarnSoulboundAH(v) end)

    AddNote(page, L["What the list shows (how much worse, lighter armor, white gear, gear you cannot use) is set under Filters on the Clean-up tab."])
end

-- ---------------------------------------------------------------
-- The tab: the title, the switch between the pages, and the page
-- ---------------------------------------------------------------
local PAGES = {
    { id = "GENERAL", label = L["General"],        build = BuildGeneralPage },
    { id = "LOOK",    label = L["Window look"],    build = BuildLookPage },
    { id = "RATING",  label = L["Rating display"], build = BuildRatingPage },
    { id = "TOASTS",  label = L["Upgrade Toasts"], build = BuildToastsPage },
    { id = "CLEANUP", label = L["Clean-up"],       build = BuildCleanupPage },
}

-- Opens a page: its segment of the switch looks chosen and its frame shows, built now when this
-- is the first time. The choice stays on the tab for the session.
local function SelectPage(tab, id)
    tab.page = id
    for _, info in ipairs(PAGES) do
        local chosen = (info.id == id)
        local page = tab.pages[info.id]
        if chosen and not page.built then
            page.built = true
            info.build(page)
        end
        page:SetShown(chosen)
        GSI_UI:SkinButton(tab.pageButtons[info.id], nil, chosen and "PRIMARY" or "SECONDARY")
    end
end

function GSI_UI:DrawSettings(parent)
    local title = self:CreateText(parent, "TITLE", L["Settings"], "LEFT")
    title:SetPoint("TOPLEFT", 16, -18)

    -- The switch sits in the top right corner and is laid out from the right edge, so the pages
    -- are made last to first: for each its segment, as wide as its name needs, and its frame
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
        GSI_UI:SkinButton(segment, nil, "SECONDARY")
        local name = segment:GetFontString()
        segment:SetWidth(math.max(84, math.ceil((name and name:GetStringWidth()) or 0) + 26))
        segment:SetScript("OnClick", function()
            SelectPage(parent, info.id)
            GSI_UI:UpdateSettings(parent)
        end)
        parent.pageButtons[info.id] = segment
        toTheRight = segment

        local page = CreateFrame("Frame", nil, parent)
        page:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -46)
        page:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)
        page:Hide()
        page.refreshers = {}
        parent.pages[info.id] = page
    end

    SelectPage(parent, PAGES[1].id)
end

-- Sets the controls of the open page from the saved values; another page is set when it opens
function GSI_UI:UpdateSettings(parent)
    if not parent or not parent.pages then return end
    RefreshPage(parent.pages[parent.page])
end

-- Opens the window on this tab and on one of its pages ("RATING" for /gsi rating)
function GSI_UI:OpenSettingsPage(id)
    self:SelectTab("SETTINGS")
    local tab = self.mainFrame and self.mainFrame.tabFrames and self.mainFrame.tabFrames["SETTINGS"]
    if tab and tab.pages and tab.pages[id] and tab.page ~= id then
        SelectPage(tab, id)
        self:UpdateSettings(tab)
    end
end
