-- ============================================================================
-- GearSetImprover: the Gear tab
-- What the character wears, laid out as in the game's character window, which
-- slots have something better in the bags (or the open bank), and a panel with
-- the buttons, the slot picked and the list of better items. Also the bag scan
-- the whole window shares: when it runs, when its result is stale, and what it
-- found (GSI_UI.lastUpgrades, lastTotalGain, lastScanStats).
-- Equipping and the bind-popup guards are GSI_EquipManager's.
-- ============================================================================

GSI_UI = GSI_UI or {}

local L = GSI_L

local GetItemInfo = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo or function() return nil end
local GetItemInfoInstant = (C_Item and C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant or function() return nil end
local GetItemIcon = _G.GSI_GetItemIcon or _G.GetItemIcon or function() return "Interface\\Icons\\INV_Misc_QuestionMark" end
local BACKDROP_TEMPLATE = _G.BackdropTemplateMixin and "BackdropTemplate" or nil

local print = function(...)
    if GSI_Print then
        GSI_Print(...)
    elseif not (GearSetImproverDB and (GearSetImproverDB.disableChatOutput or GearSetImproverDB.disableChat)) then
        _G.print(...)
    end
end

local function IsTradeableBindPopupOpen() return GSI_EquipManager and GSI_EquipManager.IsTradeableBindPopupOpen and GSI_EquipManager.IsTradeableBindPopupOpen() end
local function IsBindConfirmPopupOpen() return GSI_EquipManager and GSI_EquipManager.IsBindConfirmPopupOpen and GSI_EquipManager.IsBindConfirmPopupOpen() end
local function ConfirmPendingBind(slotID) if GSI_EquipManager and GSI_EquipManager.ConfirmPendingBind then return GSI_EquipManager.ConfirmPendingBind(slotID) end end
local function CountBagCopiesByID(idNum) return (GSI_EquipManager and GSI_EquipManager.CountBagCopiesByID and GSI_EquipManager.CountBagCopiesByID(idNum)) or 0 end
local function ResolveUpgradeBagSlot(up) if GSI_EquipManager and GSI_EquipManager.ResolveUpgradeBagSlot then return GSI_EquipManager.ResolveUpgradeBagSlot(up) end end
local function IsBagSlotLocked(bag, slot) return GSI_EquipManager and GSI_EquipManager.IsBagSlotLocked and GSI_EquipManager.IsBagSlotLocked(bag, slot) or false end
local function IsBankBag(bag) return GSI_EquipManager and GSI_EquipManager.IsBankBag and GSI_EquipManager.IsBankBag(bag) or false end

local function After(delay, fn)
    if C_Timer and C_Timer.After then
        C_Timer.After(delay, fn)
    else
        fn()
    end
end

local function ClickSound()
    pcall(function()
        if PlaySound then PlaySound(SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856) end
    end)
end

-- ----------------------------------------------------------------------------
-- The bag scan
-- ----------------------------------------------------------------------------
GSI_UI.isEquippingAll = false
GSI_UI.isOptimizing = false
GSI_UI.needsReoptimization = false
GSI_UI.optTimer = nil

function GSI_UI:ScheduleOptimization(delay, force)
    delay = delay or 0.35

    -- Skip intermediate scans while "Equip All" is active unless forced
    if GSI_UI.isEquippingAll and not force then
        return
    end

    -- Only the window shows the result, and opening it scans anyway: with it closed (gear swaps, talents) the
    -- last result is just marked stale instead of scanning the bags in the background
    local mf = GSI_UI.mainFrame
    if not force and not (mf and mf:IsShown()) then
        GSI_UI.scanStale = true
        return
    end

    if GSI_UI.optTimer then
        if type(GSI_UI.optTimer) == "table" and GSI_UI.optTimer.Cancel then
            pcall(function() GSI_UI.optTimer:Cancel() end)
        end
        GSI_UI.optTimer = nil
    end

    local function DoOptimize()
        GSI_UI.optTimer = nil
        if GSI_UI.isEquippingAll and not force then
            return
        end
        if GSI_UI.RunOptimization then
            GSI_UI:RunOptimization()
        end
    end

    if C_Timer and C_Timer.NewTimer then
        local ok, timerObj = pcall(C_Timer.NewTimer, delay, DoOptimize)
        if ok and timerObj then
            GSI_UI.optTimer = timerObj
            return
        end
    end

    if C_Timer and C_Timer.After then
        local myToken = {}
        GSI_UI._optToken = myToken
        C_Timer.After(delay, function()
            if GSI_UI._optToken == myToken then
                GSI_UI._optToken = nil
                DoOptimize()
            end
        end)
    else
        DoOptimize()
    end
end

-- Scan results were scored with the weights of that moment. After a spec or
-- talent change they are stale: the tab hides them and the bags are scanned
-- again while the window is open (a burst of talent events gives one scan, the
-- timer restarts on each); a closed window scans anyway when it opens.
function GSI_UI:MarkScanStale()
    GSI_UI._staleGen = (GSI_UI._staleGen or 0) + 1
    GSI_UI.scanStale = true
    local mf = GSI_UI.mainFrame
    if mf and mf:IsShown() then
        GSI_UI:ScheduleOptimization(0.5, false)
    end
end

-- The open bank's gear counts as available (OptimizationEngine:ScanBags): with
-- the window open the tab follows the bank opening and closing (the bank's
-- contents can come a moment after its frame). A closed window scans when it
-- opens anyway.
if CreateFrame then
    local bankWatcher = CreateFrame("Frame")
    pcall(bankWatcher.RegisterEvent, bankWatcher, "BANKFRAME_OPENED")
    pcall(bankWatcher.RegisterEvent, bankWatcher, "BANKFRAME_CLOSED")
    bankWatcher:SetScript("OnEvent", function(_, event)
        local mf = GSI_UI.mainFrame
        if mf and mf:IsShown() then
            GSI_UI:ScheduleOptimization(event == "BANKFRAME_OPENED" and 0.6 or 0.1, false)
        end
    end)
end

-- A scan is over, finished or broken on the way: the tab's button works again
function GSI_UI:ScanEnded()
    local gear = GSI_UI.gearFrame
    if gear and gear.rescanBtn then
        gear.rescanBtn:Enable()
        gear.rescanBtn:SetText(L["Check again"])
    end
end

function GSI_UI:RunOptimization(onComplete)
    if GSI_UI.isOptimizing then
        GSI_UI.needsReoptimization = true
        return
    end

    local gear = GSI_UI.gearFrame
    if gear and gear.rescanBtn then
        gear.rescanBtn:Disable()
        gear.rescanBtn:SetText(L["Checking..."])
    end
    if gear and gear.statusText and gear:IsShown() then
        gear.statusText:SetText(L["Checking your bags..."])
        gear.statusText:SetTextColor(unpack(GSI_UI.THEME.textSecondary))
    end

    GSI_UI.isOptimizing = true
    GSI_UI.needsReoptimization = false

    -- Gear, talent, weight and item-data changes reset the caches themselves; only a scan the player asks for
    -- starts from nothing (so a click always re-reads everything)
    if GSI_UI._scanRequestedByUser then
        GSI_UI._scanRequestedByUser = nil
        if GSI_ItemScore and GSI_ItemScore.ResetCache then
            GSI_ItemScore:ResetCache()
        end
        if GSI_OptimizationEngine and GSI_OptimizationEngine.ResetCache then
            GSI_OptimizationEngine:ResetCache()
        end
    end

    local staleGen = GSI_UI._staleGen or 0
    local ok, err = pcall(function()
        GSI_OptimizationEngine:OptimizeBagGearAsync(nil, function(bestSetup, bestScore, upgrades, totalGain, scanStats)
            GSI_UI.isOptimizing = false
            GSI_UI.lastScanned = true
            GSI_UI.lastUpgrades = upgrades
            GSI_UI.lastTotalGain = totalGain
            GSI_UI.lastScanStats = scanStats
            -- A scan that started before the last spec / talent change used the
            -- old weights: it stays stale until the rescan MarkScanStale scheduled.
            if (GSI_UI._staleGen or 0) == staleGen then
                GSI_UI.scanStale = false
            end

            GSI_UI:ScanEnded()
            pcall(function() GSI_UI:UpdateTitleScore() end)

            -- The open tab shows the new result (the Gear tab its rows, the others their scores)
            if GSI_UI.mainFrame and GSI_UI.mainFrame:IsShown() then
                pcall(function() GSI_UI:RefreshPanel() end)
            end

            if onComplete then
                onComplete(bestSetup, bestScore, upgrades, totalGain, scanStats)
            end

            if GSI_UI.needsReoptimization then
                GSI_UI.needsReoptimization = false
                GSI_UI:ScheduleOptimization(0.1, true)
            end
        end)
    end)

    if not ok then
        GSI_UI.isOptimizing = false
        GSI_UI:ScanEnded()
        if gear and gear.statusText then
            gear.statusText:SetText(L["|cffff4444Optimization error:|r "] .. tostring(err))
        end
        print(L["|cffff4444[GearSetImprover] Optimization error:|r "] .. tostring(err))
    end
end

-- ----------------------------------------------------------------------------
-- Equipping from the tab
-- ----------------------------------------------------------------------------

-- After a single item went on: the spec's Equipment Set follows, then the bags are checked again
local function AfterSingleEquip()
    local specIndex = GSI_StatWeights:GetActiveSpecIndex()
    After(0.35, function()
        GSI_UI:SaveEquipmentSetForProfile(specIndex)
        GSI_UI:ScheduleOptimization(0.2, true)
    end)
end

local function IsSlotLocked(slotID, up)
    local locked = GearSetImproverDB and GearSetImproverDB.lockedGearSlots
    return ((up and up.isLocked) or (locked and locked[slotID])) and true or false
end

-- Puts on every upgrade the scan found, one after another, leaving locked slots alone
local function EquipAllUpgrades(parent)
    local list = {}
    local lockedCount = 0
    for sID, up in pairs(GSI_UI.lastUpgrades or {}) do
        local slotID = tonumber(sID)
        up.slotID = up.slotID or slotID
        if IsSlotLocked(slotID, up) then
            lockedCount = lockedCount + 1
        else
            table.insert(list, { slotID = slotID, up = up })
        end
    end

    if #list == 0 then
        if lockedCount > 0 then
            print(L["|cffffcc00[GearSetImprover]|r All available upgrades are on locked slots. Unlock them first to equip."])
        end
        return
    end

    local btn = parent.equipAllBtn
    btn:Disable()
    btn:SetText(L["Equipping..."])
    GSI_UI.isEquippingAll = true

    local idx = 1
    local waitTicks = 0
    local function StepEquip()
        -- A bind or trade confirmation is the player's to answer: wait for it, up to a minute
        if IsBindConfirmPopupOpen() then
            waitTicks = waitTicks + 1
            if waitTicks < 240 and C_Timer and C_Timer.After then
                C_Timer.After(0.25, StepEquip)
                return
            end
        end
        waitTicks = 0

        if idx > #list then
            GSI_UI.isEquippingAll = false
            btn:Enable()
            btn:SetText(L["Equip All"])
            local specIndex = GSI_StatWeights:GetActiveSpecIndex()
            After(0.25, function()
                GSI_UI:SaveEquipmentSetForProfile(specIndex)
                GSI_UI:ScheduleOptimization(0.15, true)
            end)
            return
        end

        -- The item or the slot is still moving from the step before
        local item = list[idx]
        local bag, slot = ResolveUpgradeBagSlot(item.up)
        local bagBusy = (bag ~= nil and slot ~= nil and IsBagSlotLocked(bag, slot))
        local slotBusy = IsInventoryItemLocked and IsInventoryItemLocked(item.slotID)
        if (bagBusy or slotBusy) and waitTicks < 20 and C_Timer and C_Timer.After then
            waitTicks = waitTicks + 1
            C_Timer.After(0.15, StepEquip)
            return
        end

        idx = idx + 1
        GSI_UI:EquipUpgradeItem(item.up, item.slotID)
        After(0.30, StepEquip)
    end

    StepEquip()
end

local function WarnBindPopup()
    if UIErrorsFrame and UIErrorsFrame.AddMessage then
        UIErrorsFrame:AddMessage(L["GSI: Confirm or cancel the open bind/trade dialog first"], 1.0, 0.82, 0.0, 1.0)
    end
end

-- A row's Equip button. Where the client has it, the button is an InsecureActionButton: a hardware click
-- runs "/equipslot" for an item that is once in the bags and goes to one slot; everything else (rings,
-- trinkets, weapons, several copies, the bank) is equipped by GSI_UI:EquipUpgradeItem after the click.
local function CreateEquipButton(row)
    local template = BACKDROP_TEMPLATE and ("InsecureActionButtonTemplate," .. BACKDROP_TEMPLATE) or "InsecureActionButtonTemplate"
    local ok, btn = pcall(CreateFrame, "Button", nil, row, template)
    local plain = not ok or not btn
    if plain then
        btn = CreateFrame("Button", nil, row, BACKDROP_TEMPLATE)
    end
    btn:SetSize(64, 22)
    btn:SetText(L["Equip"])
    GSI_UI:SkinButton(btn, nil, "PRIMARY")
    if btn.SetAttribute then btn:SetAttribute("useOnKeyDown", false) end
    if btn.RegisterForClicks then btn:RegisterForClicks("LeftButtonUp", "RightButtonUp") end

    if plain then
        btn:SetScript("OnClick", function()
            if IsBindConfirmPopupOpen() then
                WarnBindPopup()
                return
            end
            if row.upgrade and GSI_UI:EquipUpgradeItem(row.upgrade, row.slotID) then
                AfterSingleEquip()
            end
        end)
        return btn
    end

    btn:SetScript("PreClick", function(selfBtn, _, down)
        if down then return end
        selfBtn._blockedByBindPopup = nil
        if InCombatLockdown and InCombatLockdown() then return end
        if IsBindConfirmPopupOpen() then
            selfBtn._blockedByBindPopup = true
            selfBtn:SetAttribute("type", nil)
            selfBtn:SetAttribute("macrotext", nil)
            return
        end
        local up, slotID = row.upgrade, row.slotID
        local idNum = up and up.itemLink and tonumber(up.itemLink:match("item:(%d+)"))
        local isMultiSlot = (slotID == 11 or slotID == 12 or slotID == 13 or slotID == 14 or slotID == 16 or slotID == 17)
        local bagCopies = idNum and CountBagCopiesByID(idNum) or 1
        -- /equipslot takes the item from the bags: a bank item is equipped by PostClick instead
        local fromBank = up and IsBankBag(up.bag)
        GSI_UI.activeEquipTargetSlot = slotID
        GSI_UI._userInitiatedEquipUntil = ((GetTime and GetTime()) or 0) + 0.6
        if not fromBank and not isMultiSlot and bagCopies <= 1 and slotID and idNum then
            selfBtn:SetAttribute("type", "macro")
            selfBtn:SetAttribute("macrotext", string.format("/equipslot %d item:%d", slotID, idNum))
        else
            selfBtn:SetAttribute("type", nil)
            selfBtn:SetAttribute("macrotext", nil)
        end
    end)
    btn:SetScript("PostClick", function(selfBtn, _, down)
        if down then return end
        local wasBlocked = selfBtn._blockedByBindPopup
        selfBtn._blockedByBindPopup = nil
        if not (InCombatLockdown and InCombatLockdown()) then
            selfBtn:SetAttribute("type", nil)
            selfBtn:SetAttribute("macrotext", nil)
        end
        if wasBlocked then
            WarnBindPopup()
            return
        end
        if not row.upgrade then return end
        if IsBindConfirmPopupOpen() then
            if not IsTradeableBindPopupOpen() then
                ConfirmPendingBind(row.slotID)
            end
            AfterSingleEquip()
            return
        end
        if GSI_UI:EquipUpgradeItem(row.upgrade, row.slotID) then
            AfterSingleEquip()
        end
    end)
    return btn
end

-- ----------------------------------------------------------------------------
-- The tab
-- The gear stands where the game's character window has it: a column of slots
-- on each side of the character's model and the weapons under it. A green arrow
-- marks a slot with something better in the bags or the open bank, the number
-- under a slot's score is what that item adds. On the right, a panel: what the
-- scan found with its buttons, the slot picked (what is worn, what is better,
-- Equip and Lock), and the list of the better items.
-- ----------------------------------------------------------------------------

local LEFT_SLOTS   = { 1, 2, 3, 15, 5, 4, 19, 9 }
local RIGHT_SLOTS  = { 10, 6, 7, 8, 11, 12, 13, 14 }
local BOTTOM_SLOTS = { 16, 17, 18 }
local SLOT_TOKENS = {
    [1] = "HeadSlot", [2] = "NeckSlot", [3] = "ShoulderSlot", [4] = "ShirtSlot", [5] = "ChestSlot",
    [6] = "WaistSlot", [7] = "LegsSlot", [8] = "FeetSlot", [9] = "WristSlot", [10] = "HandsSlot",
    [11] = "Finger0Slot", [12] = "Finger1Slot", [13] = "Trinket0Slot", [14] = "Trinket1Slot",
    [15] = "BackSlot", [16] = "MainHandSlot", [17] = "SecondaryHandSlot", [18] = "RangedSlot",
    [19] = "TabardSlot",
}
-- Shirt and tabard stand where the character window has them; they add nothing to a score
local LOOK_ONLY = { [4] = true, [19] = true }

-- The tab is 748 x 605: the doll on the left, the panel on the right
local DOLL_X, DOLL_TOP, DOLL_W = 16, -50, 440
local SLOT_SIZE, SLOT_STEP = 40, 46
local LABEL_W = 56
local PANEL_X, PANEL_W = DOLL_X + DOLL_W + 16, 260
local LIST_ROWS = 9
local ARROW_UP = "Interface\\AddOns\\GearSetImprover\\Textures\\UpgradeArrow.tga"

local function EmptySlotTexture(token)
    if type(GetInventorySlotInfo) == "function" then
        local ok, _, tex = pcall(GetInventorySlotInfo, token)
        if ok and tex and tex ~= "" then return tex end
    end
    return "Interface\\PaperDoll\\UI-Backpack-EmptySlot"
end

local function SlotName(slotID)
    if slotID == 4 then return L["Shirt"] end
    if slotID == 19 then return L["Tabard"] end
    local name = GSI_ClassicData and GSI_ClassicData.SlotNames and GSI_ClassicData.SlotNames[slotID]
    return name and L[name] or ("Slot " .. slotID)
end

local function ItemText(link, slotID, bag, slot)
    return (GSI_UI.ResolveItemDisplayText and GSI_UI:ResolveItemDisplayText(link, slotID, bag, slot)) or link
end

local function UpgradeText(up)
    local text = ItemText(up.itemLink, nil, up.bag, up.slot)
    if IsBankBag(up.bag) then
        text = text .. " |cff888888(" .. L["Bank"] .. ")|r"
    end
    return text
end

local function SetBorderQuality(frame, quality)
    local T = GSI_UI.THEME
    local q = T.quality[quality or 1] or T.borderSpecular
    if frame.SetBorderColor then frame:SetBorderColor(q[1], q[2], q[3], 1.0) end
end

local function PickSlot(parent, slotID)
    if LOOK_ONLY[slotID] then return end
    parent.pickedSlot = slotID
    GSI_UI:UpdateGear(parent)
end

-- A slot of the doll: the worn item's icon, its score beside it (under it for a weapon) and what the
-- better item adds under the score. A click shows the slot in the panel.
local function CreateSlotButton(parent, slotID, side)
    local T = GSI_UI.THEME
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(SLOT_SIZE, SLOT_SIZE)
    btn.slotID = slotID
    btn.emptyTexture = EmptySlotTexture(SLOT_TOKENS[slotID])

    btn.iconFrame = CreateFrame("Frame", nil, btn)
    btn.iconFrame:SetAllPoints()
    GSI_UI:ApplyMicroBorder(btn.iconFrame, T.borderSpecular)
    btn.icon = btn.iconFrame:CreateTexture(nil, "ARTWORK")
    btn.icon:SetAllPoints()
    btn.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    btn.hover = btn.iconFrame:CreateTexture(nil, "OVERLAY", nil, 1)
    btn.hover:SetAllPoints()
    btn.hover:SetColorTexture(1, 1, 1, 0.12)
    btn.hover:Hide()

    -- The slot picked: a ring in the class colour
    btn.ring = CreateFrame("Frame", nil, btn)
    btn.ring:SetPoint("TOPLEFT", -3, 3)
    btn.ring:SetPoint("BOTTOMRIGHT", 3, -3)
    GSI_UI:ApplyMicroBorder(btn.ring, T.accentBright)
    if btn.ring.SetBorderColor then btn.ring:SetBorderColor(T.accentBright[1], T.accentBright[2], T.accentBright[3], 1) end
    btn.ring:Hide()

    -- Something better in the bags or the bank; orange while the slot is locked
    btn.arrow = btn.iconFrame:CreateTexture(nil, "OVERLAY", nil, 7)
    btn.arrow:SetSize(16, 16)
    btn.arrow:SetPoint("TOPRIGHT", btn.iconFrame, "TOPRIGHT", 3, 3)
    btn.arrow:SetTexture(ARROW_UP)
    btn.arrow:Hide()

    local justify = (side == "LEFT" and "LEFT") or (side == "RIGHT" and "RIGHT") or "CENTER"
    btn.scoreText = GSI_UI:CreateText(parent, "MONO_NUM", "", justify)
    btn.gainText = GSI_UI:CreateText(parent, "MONO_NUM", "", justify)
    for _, fs in ipairs({ btn.scoreText, btn.gainText }) do
        fs:SetWidth(LABEL_W)
        fs:SetWordWrap(false)
    end
    btn.scoreText:SetTextColor(unpack(T.textSecondary))
    if side == "LEFT" then
        btn.scoreText:SetPoint("TOPLEFT", btn, "TOPRIGHT", 6, -4)
        btn.gainText:SetPoint("TOPLEFT", btn.scoreText, "BOTTOMLEFT", 0, -3)
    elseif side == "RIGHT" then
        btn.scoreText:SetPoint("TOPRIGHT", btn, "TOPLEFT", -6, -4)
        btn.gainText:SetPoint("TOPRIGHT", btn.scoreText, "BOTTOMRIGHT", 0, -3)
    else
        btn.scoreText:SetPoint("TOP", btn, "BOTTOM", 0, -3)
        btn.gainText:SetPoint("TOP", btn.scoreText, "BOTTOM", 0, -2)
    end

    btn:SetScript("OnEnter", function(selfBtn)
        selfBtn.hover:Show()
        GameTooltip:SetOwner(selfBtn, "ANCHOR_RIGHT")
        if selfBtn.wornLink then
            local ok = pcall(GameTooltip.SetInventoryItem, GameTooltip, "player", slotID)
            if not ok then GameTooltip:SetHyperlink(selfBtn.wornLink) end
        else
            GameTooltip:AddLine(SlotName(slotID), 1, 1, 1)
            GameTooltip:AddLine(selfBtn.emptyNote or L["|cff555562Empty|r"])
        end
        local up = selfBtn.upgrade
        if up then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(L["Better in your bags"], 1, 0.82, 0)
            local mark = IsSlotLocked(slotID, up) and T.warning or T.success
            GameTooltip:AddDoubleLine(UpgradeText(up), string.format("+%.1f", up.delta or 0), 1, 1, 1, mark[1], mark[2], mark[3])
        end
        if not LOOK_ONLY[slotID] then
            GameTooltip:AddLine(L["Click to see this slot on the right."], 0.55, 0.58, 0.65)
        end
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function(selfBtn)
        selfBtn.hover:Hide()
        GameTooltip:Hide()
    end)
    btn:SetScript("OnClick", function() PickSlot(parent, slotID) end)
    return btn
end

-- The character between the two columns; dragged with the mouse it turns, as in the character window
local function CreateModel(parent)
    local left = DOLL_X + SLOT_SIZE + LABEL_W + 10
    local width = DOLL_W - 2 * (SLOT_SIZE + LABEL_W + 10)
    local height = #LEFT_SLOTS * SLOT_STEP - (SLOT_STEP - SLOT_SIZE)

    local cr, cg, cb = GSI_UI:GetClassColor()
    local glow = parent:CreateTexture(nil, "BACKGROUND", nil, 2)
    glow:SetSize(width, width)
    glow:SetPoint("CENTER", parent, "TOPLEFT", left + width / 2, DOLL_TOP - height / 2)
    glow:SetTexture(GSI_UI.TEX.RADIAL_GLOW)
    glow:SetBlendMode("ADD")
    glow:SetVertexColor(cr, cg, cb, 0.18)

    local ok, model = pcall(CreateFrame, "PlayerModel", nil, parent)
    if not ok or not model then return nil end
    model:SetPoint("TOPLEFT", parent, "TOPLEFT", left, DOLL_TOP)
    model:SetSize(width, height)
    model.rotation = 0
    model:EnableMouse(true)

    local function Turn(selfM)
        if not GetCursorPosition then return end
        local x = GetCursorPosition()
        selfM.rotation = (selfM.rotation or 0) + (x - (selfM.lastX or x)) * 0.015
        selfM.lastX = x
        pcall(selfM.SetRotation, selfM, selfM.rotation)
    end
    model:SetScript("OnMouseDown", function(selfM, button)
        if button ~= "LeftButton" then return end
        selfM.lastX = GetCursorPosition and GetCursorPosition() or 0
        selfM:SetScript("OnUpdate", Turn)
    end)
    model:SetScript("OnMouseUp", function(selfM) selfM:SetScript("OnUpdate", nil) end)
    model:SetScript("OnHide", function(selfM) selfM:SetScript("OnUpdate", nil) end)
    return model
end

-- The model is dressed anew when what is worn changes, and each time the tab is shown
local function RefreshModel(parent, wornSignature)
    local model = parent.model
    if not model or parent.modelSignature == wornSignature then return end
    parent.modelSignature = wornSignature
    pcall(model.SetUnit, model, "player")
    pcall(model.SetRotation, model, model.rotation or 0)
end

local function CreatePanelCard(parent, top, height)
    local card = CreateFrame("Frame", nil, parent, BACKDROP_TEMPLATE)
    card:SetPoint("TOPLEFT", parent, "TOPLEFT", PANEL_X, top)
    card:SetSize(PANEL_W, height)
    GSI_UI:SkinCard(card)
    return card
end

-- An item in the slot card: icon with a quality border, name, and a number on the right
local function CreateItemLine(card, showTooltip)
    local T = GSI_UI.THEME
    local line = CreateFrame("Frame", nil, card)
    line:SetSize(PANEL_W - 20, 28)
    line:EnableMouse(true)

    line.iconFrame = CreateFrame("Frame", nil, line)
    line.iconFrame:SetSize(26, 26)
    line.iconFrame:SetPoint("LEFT", 0, 0)
    GSI_UI:ApplyMicroBorder(line.iconFrame, T.borderSpecular)
    line.icon = line.iconFrame:CreateTexture(nil, "ARTWORK")
    line.icon:SetAllPoints()
    line.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    line.value = GSI_UI:CreateText(line, "MONO_NUM", "", "RIGHT")
    line.value:SetPoint("RIGHT", line, "RIGHT", 0, 0)
    line.value:SetWidth(48)
    line.value:SetWordWrap(false)

    line.text = GSI_UI:CreateText(line, "BODY", "", "LEFT")
    line.text:SetPoint("LEFT", line.iconFrame, "RIGHT", 6, 0)
    line.text:SetPoint("RIGHT", line.value, "LEFT", -4, 0)
    line.text:SetWordWrap(false)

    line:SetScript("OnEnter", function(selfLine)
        GameTooltip:SetOwner(selfLine, "ANCHOR_LEFT")
        if showTooltip(GameTooltip) then GameTooltip:Show() else GameTooltip:Hide() end
    end)
    line:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return line
end

local function SetItemLine(line, texture, quality, text, value, color)
    line.icon:SetTexture(texture)
    line.icon:SetVertexColor(1, 1, 1, 1)
    SetBorderQuality(line.iconFrame, quality)
    line.text:SetText(text or "")
    line.value:SetText(value or "")
    if color then line.value:SetTextColor(color[1], color[2], color[3], 1) end
end

-- What the scan found, and its buttons
local function CreateSummaryCard(parent)
    local card = CreatePanelCard(parent, -14, 108)

    local status = GSI_UI:CreateText(card, "CARD_TITLE", L["Checking your bags..."], "LEFT")
    status:SetPoint("TOPLEFT", 10, -9)
    status:SetPoint("RIGHT", card, "RIGHT", -10, 0)
    status:SetHeight(30)
    status:SetJustifyV("TOP")
    status:SetWordWrap(true)
    parent.statusText = status

    local equipAllBtn = CreateFrame("Button", nil, card, BACKDROP_TEMPLATE)
    equipAllBtn:SetHeight(24)
    equipAllBtn:SetPoint("TOPLEFT", 10, -44)
    equipAllBtn:SetPoint("RIGHT", card, "RIGHT", -10, 0)
    equipAllBtn:SetText(L["Equip All"])
    GSI_UI:SkinButton(equipAllBtn, nil, "PRIMARY")
    equipAllBtn:SetScript("OnClick", function() EquipAllUpgrades(parent) end)
    equipAllBtn:Hide()
    parent.equipAllBtn = equipAllBtn

    local half = (PANEL_W - 20 - 8) / 2
    local rescanBtn = CreateFrame("Button", nil, card, BACKDROP_TEMPLATE)
    rescanBtn:SetSize(half, 24)
    rescanBtn:SetPoint("TOPLEFT", 10, -74)
    rescanBtn:SetText(L["Check again"])
    GSI_UI:SkinButton(rescanBtn, nil, "SECONDARY")
    rescanBtn:SetScript("OnClick", function()
        ClickSound()
        GSI_UI._scanRequestedByUser = true
        GSI_UI:RunOptimization()
    end)
    parent.rescanBtn = rescanBtn

    local saveSetBtn = CreateFrame("Button", nil, card, BACKDROP_TEMPLATE)
    saveSetBtn:SetSize(half, 24)
    saveSetBtn:SetPoint("TOPRIGHT", -10, -74)
    saveSetBtn:SetText(L["Save as set"])
    GSI_UI:SkinButton(saveSetBtn, nil, "SECONDARY")
    saveSetBtn:SetScript("OnClick", function()
        if GSI_UI:SaveEquipmentSetForProfile(GSI_StatWeights:GetActiveSpecIndex()) then
            ClickSound()
        end
    end)
    saveSetBtn:SetScript("OnEnter", function(selfBtn)
        GameTooltip:SetOwner(selfBtn, "ANCHOR_BOTTOMLEFT")
        GameTooltip:AddLine(L["Save Equipment Set to Character Profile"], 1, 0.82, 0)
        GameTooltip:AddLine(L["Saves current equipped gear as an Equipment Set in Blizzard Equipment Manager."], 1, 1, 1, true)
        GameTooltip:Show()
    end)
    saveSetBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- The slot picked: what is worn there, what is better, Equip and Lock
local function CreateSlotCard(parent)
    local T = GSI_UI.THEME
    local card = CreatePanelCard(parent, -132, 178)
    parent.slotCard = card

    card.hint = GSI_UI:CreateText(card, "BODY", L["Click a slot to see it here."], "CENTER")
    card.hint:SetPoint("LEFT", 10, 0)
    card.hint:SetPoint("RIGHT", -10, 0)

    card.parts = {}
    local function Part(region) card.parts[#card.parts + 1] = region; return region end

    card.slotName = Part(GSI_UI:CreateText(card, "CARD_TITLE", "", "LEFT"))
    card.slotName:SetPoint("TOPLEFT", 10, -10)
    card.slotName:SetPoint("RIGHT", card, "RIGHT", -80, 0)
    card.slotName:SetWordWrap(false)

    -- Lock: "Equip All" and the macros leave a locked slot alone
    card.lock = Part(CreateFrame("CheckButton", nil, card, "UICheckButtonTemplate"))
    card.lock:SetSize(20, 20)
    card.lock:SetPoint("TOPRIGHT", -8, -6)
    GSI_UI:SkinCheckbox(card.lock)
    card.lock:SetScript("OnClick", function(selfCheck)
        local slotID = card.slotID
        if not slotID then return end
        GearSetImproverDB.lockedGearSlots = GearSetImproverDB.lockedGearSlots or {}
        local nowLocked = selfCheck:GetChecked() and true or false
        GearSetImproverDB.lockedGearSlots[slotID] = nowLocked or nil
        if nowLocked then
            print(string.format(L["|cffffcc00[GearSetImprover]|r Slot |cff00ff00%s|r locked (will not be replaced during optimization)."], SlotName(slotID)))
        else
            print(string.format(L["|cffffcc00[GearSetImprover]|r Slot |cff00ff00%s|r unlocked."], SlotName(slotID)))
        end
        GSI_UI:RunOptimization()
        GSI_UI:UpdateGear(parent)
    end)
    card.lock:SetScript("OnEnter", function(selfCheck)
        GameTooltip:SetOwner(selfCheck, "ANCHOR_RIGHT")
        if selfCheck:GetChecked() then
            GameTooltip:AddLine(L["Slot is Locked"], 1, 0.3, 0.3)
            GameTooltip:AddLine(L["This slot is skipped during 'Equip All'.\nClick to UNLOCK this slot."], 1, 1, 1, true)
        else
            GameTooltip:AddLine(L["Lock Slot"], 1, 0.82, 0)
            GameTooltip:AddLine(L["Click to LOCK this slot.\nLocked slots will not be automatically replaced, but upgrades will still be shown."], 1, 1, 1, true)
        end
        GameTooltip:Show()
    end)
    card.lock:SetScript("OnLeave", function() GameTooltip:Hide() end)

    card.lockLabel = Part(GSI_UI:CreateText(card, "SMALL", L["Lock"], "RIGHT"))
    card.lockLabel:SetPoint("RIGHT", card.lock, "LEFT", -2, 0)

    card.wornHead = Part(GSI_UI:CreateText(card, "SMALL", L["Worn"], "LEFT"))
    card.wornHead:SetPoint("TOPLEFT", 10, -36)
    card.worn = Part(CreateItemLine(card, function(tip)
        local btn = card.slotID and parent.slots[card.slotID]
        if not (btn and btn.wornLink) then return false end
        local ok = pcall(tip.SetInventoryItem, tip, "player", card.slotID)
        if not ok then tip:SetHyperlink(btn.wornLink) end
        return true
    end))
    card.worn:SetPoint("TOPLEFT", 10, -50)

    card.upHead = Part(GSI_UI:CreateText(card, "SMALL", L["Better"], "LEFT"))
    card.upHead:SetPoint("TOPLEFT", 10, -86)
    card.up = CreateItemLine(card, function(tip)
        if not (card.upgrade and card.upgrade.itemLink) then return false end
        tip:SetHyperlink(card.upgrade.itemLink)
        return true
    end)
    card.up:SetPoint("TOPLEFT", 10, -100)

    card.none = GSI_UI:CreateText(card, "BODY", L["Nothing better in your bags or bank."], "LEFT")
    card.none:SetPoint("TOPLEFT", 10, -106)
    card.none:SetPoint("RIGHT", card, "RIGHT", -10, 0)
    card.none:SetTextColor(unpack(T.textMuted))

    card.equipBtn = CreateEquipButton(card)
    card.equipBtn:SetPoint("BOTTOMRIGHT", -10, 10)
    card.equipBtn:Hide()
end

-- Every better item found, the biggest gain first; a click picks its slot
local function CreateListCard(parent)
    local T = GSI_UI.THEME
    local card = CreatePanelCard(parent, -318, 272)
    parent.listCard = card

    local title = GSI_UI:CreateText(card, "CARD_TITLE", L["Better in your bags"], "LEFT")
    title:SetPoint("TOPLEFT", 10, -10)

    card.empty = GSI_UI:CreateText(card, "BODY", L["Nothing better in your bags or bank."], "LEFT")
    card.empty:SetPoint("TOPLEFT", 10, -36)
    card.empty:SetPoint("RIGHT", card, "RIGHT", -10, 0)
    card.empty:SetTextColor(unpack(T.textMuted))

    card.rows = {}
    for i = 1, LIST_ROWS do
        local row = CreateFrame("Button", nil, card)
        row:SetSize(PANEL_W - 16, 24)
        row:SetPoint("TOPLEFT", 8, -(32 + (i - 1) * 25))

        row.sel = row:CreateTexture(nil, "BACKGROUND", nil, 0)
        row.sel:SetAllPoints()
        row.sel:SetColorTexture(unpack(T.accentSurface))
        row.sel:Hide()
        row.hover = row:CreateTexture(nil, "BACKGROUND", nil, 1)
        row.hover:SetAllPoints()
        row.hover:SetColorTexture(1, 1, 1, 0.06)
        row.hover:Hide()

        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(20, 20)
        row.icon:SetPoint("LEFT", 2, 0)
        row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

        row.gain = GSI_UI:CreateText(row, "MONO_NUM", "", "RIGHT")
        row.gain:SetPoint("RIGHT", row, "RIGHT", -4, 0)
        row.gain:SetWidth(44)
        row.gain:SetWordWrap(false)

        row.text = GSI_UI:CreateText(row, "BODY", "", "LEFT")
        row.text:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
        row.text:SetPoint("RIGHT", row.gain, "LEFT", -4, 0)
        row.text:SetWordWrap(false)

        row:SetScript("OnEnter", function(selfRow)
            selfRow.hover:Show()
            if selfRow.upgrade and selfRow.upgrade.itemLink then
                GameTooltip:SetOwner(selfRow, "ANCHOR_LEFT")
                GameTooltip:SetHyperlink(selfRow.upgrade.itemLink)
                GameTooltip:Show()
            end
        end)
        row:SetScript("OnLeave", function(selfRow)
            selfRow.hover:Hide()
            GameTooltip:Hide()
        end)
        row:SetScript("OnClick", function(selfRow)
            if selfRow.slotID then PickSlot(parent, selfRow.slotID) end
        end)
        row:Hide()
        card.rows[i] = row
    end

    card.more = GSI_UI:CreateText(card, "SMALL", "", "LEFT")
    card.more:SetPoint("TOPLEFT", 10, -(32 + LIST_ROWS * 25 + 2))
end

function GSI_UI:DrawGear(parent)
    GSI_UI.gearFrame = parent

    local title = self:CreateText(parent, "TITLE", L["Gear"], "LEFT")
    title:SetPoint("TOPLEFT", 16, -18)

    parent.model = CreateModel(parent)
    -- Shown again, the model is dressed again: the client can drop it while the tab is hidden
    parent:HookScript("OnShow", function()
        parent.modelSignature = nil
        if parent.wornSignature then RefreshModel(parent, parent.wornSignature) end
    end)

    parent.slots = {}
    for i, slotID in ipairs(LEFT_SLOTS) do
        local btn = CreateSlotButton(parent, slotID, "LEFT")
        btn:SetPoint("TOPLEFT", parent, "TOPLEFT", DOLL_X, DOLL_TOP - (i - 1) * SLOT_STEP)
        parent.slots[slotID] = btn
    end
    for i, slotID in ipairs(RIGHT_SLOTS) do
        local btn = CreateSlotButton(parent, slotID, "RIGHT")
        btn:SetPoint("TOPLEFT", parent, "TOPLEFT", DOLL_X + DOLL_W - SLOT_SIZE, DOLL_TOP - (i - 1) * SLOT_STEP)
        parent.slots[slotID] = btn
    end
    local weaponsTop = DOLL_TOP - #LEFT_SLOTS * SLOT_STEP - 8
    local center = DOLL_X + DOLL_W / 2
    for i, slotID in ipairs(BOTTOM_SLOTS) do
        local btn = CreateSlotButton(parent, slotID, "BOTTOM")
        btn:SetPoint("TOPLEFT", parent, "TOPLEFT", center - SLOT_SIZE / 2 + (i - 2) * 72, weaponsTop)
        parent.slots[slotID] = btn
    end

    CreateSummaryCard(parent)
    CreateSlotCard(parent)
    CreateListCard(parent)
end

-- The line at the top of the panel
local function UpdateStatus(parent, count)
    local T = GSI_UI.THEME
    local status = parent.statusText

    if not GSI_UI.lastScanned then
        parent.equipAllBtn:Hide()
        status:SetText(L["Checking your bags..."])
        status:SetTextColor(unpack(T.textSecondary))
        return
    end
    if GSI_UI.scanStale then
        parent.equipAllBtn:Hide()
        status:SetText(L["|cffffff00Spec / talents changed: rescanning bags with the new weights...|r"])
        status:SetTextColor(unpack(T.textSecondary))
        return
    end

    if count > 0 then
        if not GSI_UI.isEquippingAll then parent.equipAllBtn:Show() end
        status:SetText(string.format(L["Better gear in your bags: %d. Together: +%.1f score."], count, GSI_UI.lastTotalGain or 0))
        status:SetTextColor(unpack(T.success))
        return
    end

    if not GSI_UI.isEquippingAll then parent.equipAllBtn:Hide() end
    local stats = GSI_UI.lastScanStats
    local detail = ""
    if stats and stats.equippableFound then
        if (stats.bankFound or 0) > 0 then
            detail = string.format(L[" (%d bag items and %d bank items checked)"], stats.equippableFound, stats.bankFound)
        else
            detail = string.format(L[" (%d bag items checked)"], stats.equippableFound)
        end
    end
    status:SetText(L["You wear the best gear you have."] .. "|cff888888" .. detail .. "|r")
    status:SetTextColor(unpack(T.textPrimary))
end

local function UpdateSlotCard(parent)
    local T = GSI_UI.THEME
    local card = parent.slotCard
    local slotID = parent.pickedSlot
    local btn = slotID and parent.slots[slotID]
    card.slotID = slotID

    if not btn then
        card.hint:Show()
        for _, region in ipairs(card.parts) do region:Hide() end
        card.up:Hide()
        card.none:Hide()
        card.equipBtn:Hide()
        card.upgrade = nil
        return
    end
    card.hint:Hide()
    for _, region in ipairs(card.parts) do region:Show() end

    card.slotName:SetText(SlotName(slotID))
    if btn.wornLink then
        SetItemLine(card.worn, btn.wornTexture, btn.wornQuality, ItemText(btn.wornLink, slotID), btn.wornScore, T.textPrimary)
    else
        SetItemLine(card.worn, btn.emptyTexture, nil, btn.emptyNote or L["|cff555562Empty|r"], "", T.textPrimary)
        card.worn.icon:SetVertexColor(0.52, 0.55, 0.62, 0.85)
    end

    local up = btn.upgrade
    local isLocked = IsSlotLocked(slotID, up)
    card.upgrade = up
    card.lock:SetChecked(isLocked)
    if up then
        local mark = isLocked and T.warning or T.success
        SetItemLine(card.up, GetItemIcon(up.itemLink), select(3, GetItemInfo(up.itemLink)), UpgradeText(up),
            string.format("+%.1f", up.delta or 0), mark)
        card.up:Show()
        card.none:Hide()
        if isLocked then
            card.equipBtn:Disable()
            card.equipBtn:SetText(L["Locked"])
        else
            card.equipBtn:Enable()
            card.equipBtn:SetText(L["Equip"])
        end
        card.equipBtn:Show()
    else
        card.up:Hide()
        card.none:Show()
        card.equipBtn:Hide()
    end
end

local function UpdateList(parent, sorted)
    local T = GSI_UI.THEME
    local card = parent.listCard
    card.empty:SetShown(GSI_UI.lastScanned and not GSI_UI.scanStale and #sorted == 0 or false)
    for i, row in ipairs(card.rows) do
        local item = sorted[i]
        if item then
            local up = item.up
            row.slotID, row.upgrade = item.slotID, up
            row.icon:SetTexture(GetItemIcon(up.itemLink))
            row.text:SetText("|cff8c93a8" .. SlotName(item.slotID) .. "|r  " .. UpgradeText(up))
            local mark = IsSlotLocked(item.slotID, up) and T.warning or T.success
            row.gain:SetText(string.format("+%.1f", up.delta or 0))
            row.gain:SetTextColor(mark[1], mark[2], mark[3], 1)
            row.sel:SetShown(item.slotID == parent.pickedSlot)
            row:Show()
        else
            row.slotID, row.upgrade = nil, nil
            row:Hide()
        end
    end
    if #sorted > LIST_ROWS then
        card.more:SetText(string.format(L["and %d more"], #sorted - LIST_ROWS))
        card.more:Show()
    else
        card.more:Hide()
    end
end

function GSI_UI:UpdateGear(parent)
    if not parent or not parent.slots then return end
    local T = self.THEME

    pcall(function() GSI_UI:UpdateTitleScore() end)

    local setup = {}
    pcall(function() setup = GSI_OptimizationEngine:GetCurrentSetup() or {} end)

    -- A stale result was scored with other weights: the doll shows no upgrades until the rescan
    local upgrades = (GSI_UI.lastScanned and not GSI_UI.scanStale and GSI_UI.lastUpgrades) or {}
    local sorted = {}
    for sID, up in pairs(upgrades) do
        local slotID = tonumber(sID)
        if slotID and up and up.itemLink and parent.slots[slotID] and not LOOK_ONLY[slotID] then
            sorted[#sorted + 1] = { slotID = slotID, up = up }
        end
    end
    table.sort(sorted, function(a, b)
        if (a.up.delta or 0) ~= (b.up.delta or 0) then return (a.up.delta or 0) > (b.up.delta or 0) end
        return a.slotID < b.slotID
    end)
    UpdateStatus(parent, #sorted)
    -- Nothing picked yet: the slot with the biggest gain
    if not parent.pickedSlot and sorted[1] then parent.pickedSlot = sorted[1].slotID end

    local mainHand = (setup[16] and setup[16].link) or (GetInventoryItemLink and GetInventoryItemLink("player", 16))
    local isTwoHanded = false
    if mainHand then
        local equipLoc = select(9, GetItemInfo(mainHand))
        if not equipLoc or equipLoc == "" then
            equipLoc = select(4, GetItemInfoInstant(mainHand))
        end
        isTwoHanded = (equipLoc == "INVTYPE_2HWEAPON")
    end

    local worn = {}
    for slotID = 1, 19 do
        local btn = parent.slots[slotID]
        if btn then
            local link = (setup[slotID] and setup[slotID].link) or (GetInventoryItemLink and GetInventoryItemLink("player", slotID))
            worn[#worn + 1] = link or "-"
            btn.wornLink, btn.emptyNote = link, nil
            btn.wornTexture, btn.wornQuality, btn.wornScore = nil, nil, nil
            btn.scoreText:SetText("")
            if link then
                local _, _, quality, _, _, _, _, _, _, texture = GetItemInfo(link)
                btn.wornTexture = texture or GetItemIcon(link) or btn.emptyTexture
                btn.wornQuality = quality
                btn.icon:SetTexture(btn.wornTexture)
                btn.icon:SetVertexColor(1, 1, 1, 1)
                SetBorderQuality(btn.iconFrame, quality)
                if not LOOK_ONLY[slotID] then
                    local ok, score = pcall(function() return GSI_ItemScore:Calculate(link, nil, nil, nil, slotID) end)
                    btn.wornScore = (ok and type(score) == "number") and string.format("%.1f", score) or "..."
                    btn.scoreText:SetText(btn.wornScore)
                end
            elseif slotID == 17 and isTwoHanded then
                -- The two-hander holds both hands: the off hand shows it faded, as the character window does
                btn.emptyNote = L["|cff666e80(2H Equipped)|r"]
                btn.icon:SetTexture(GetItemIcon(mainHand) or btn.emptyTexture)
                btn.icon:SetVertexColor(0.45, 0.45, 0.5, 0.6)
                if btn.iconFrame.SetBorderColor then btn.iconFrame:SetBorderColor(0.2, 0.2, 0.2, 0.5) end
            else
                btn.icon:SetTexture(btn.emptyTexture)
                btn.icon:SetVertexColor(0.52, 0.55, 0.62, 0.85)
                if btn.iconFrame.SetBorderColor then btn.iconFrame:SetBorderColor(0.2, 0.2, 0.2, 0.5) end
            end

            local up = (not LOOK_ONLY[slotID]) and upgrades[slotID] or nil
            if up and not up.itemLink then up = nil end
            btn.upgrade = up
            if up then
                local mark = IsSlotLocked(slotID, up) and T.warning or T.success
                btn.arrow:SetVertexColor(mark[1], mark[2], mark[3], 1)
                btn.arrow:Show()
                btn.gainText:SetText(string.format("+%.1f", up.delta or 0))
                btn.gainText:SetTextColor(mark[1], mark[2], mark[3], 1)
            else
                btn.arrow:Hide()
                btn.gainText:SetText("")
            end
            btn.ring:SetShown(parent.pickedSlot == slotID)
        end
    end

    parent.wornSignature = table.concat(worn, ",")
    RefreshModel(parent, parent.wornSignature)
    UpdateSlotCard(parent)
    UpdateList(parent, sorted)
end
