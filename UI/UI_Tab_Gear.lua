-- ============================================================================
-- GearSetImprover: the Gear tab
-- What the character wears and which slots have something better in the bags
-- (or the open bank), in one of two layouts picked in Settings: as the game's
-- character window, with a panel of the buttons, the slot picked and the list
-- of better items (the default), or as a list with a row per slot. Also the
-- bag scan the whole window shares: when it runs, when its result is stale,
-- and what it found (GSI_UI.lastUpgrades, lastTotalGain, lastScanStats).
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

local function ShowItemTooltip(owner, preferLeft, populate)
    local showDetails = IsShiftKeyDown and IsShiftKeyDown()
    local previousGearTooltip = GSI_UI._gearHoverTooltip
    GSI_UI._gearHoverTooltip = true
    GameTooltip:SetOwner(owner, "ANCHOR_NONE")
    local ok, err = pcall(populate)
    GSI_UI._gearHoverTooltip = previousGearTooltip
    if not ok then error(err, 0) end
    GameTooltip:Show()

    local ownerLeft, ownerRight = owner:GetLeft(), owner:GetRight()
    local screenWidth = UIParent:GetWidth()
    local tooltipWidth = GameTooltip:GetWidth()
    if not tooltipWidth or tooltipWidth <= 0 then tooltipWidth = 280 end
    local fitsLeft = ownerLeft and ownerLeft >= tooltipWidth + 12
    local fitsRight = ownerRight and ownerRight + tooltipWidth + 12 <= screenWidth
    local openLeft
    if preferLeft then
        openLeft = fitsLeft or not fitsRight
    else
        openLeft = not fitsRight
    end

    GameTooltip:ClearAllPoints()
    if openLeft then
        GameTooltip:SetPoint("TOPRIGHT", owner, "TOPLEFT", -12, 0)
    else
        GameTooltip:SetPoint("TOPLEFT", owner, "TOPRIGHT", 12, 0)
    end
    local tooltipLeft = GameTooltip:GetLeft()
    if openLeft and tooltipLeft and tooltipLeft < 0 and fitsRight then
        GameTooltip:ClearAllPoints()
        GameTooltip:SetPoint("TOPLEFT", owner, "TOPRIGHT", 12, 0)
    end
    if not showDetails then
        if ShoppingTooltip1 then ShoppingTooltip1:Hide() end
        if ShoppingTooltip2 then ShoppingTooltip2:Hide() end
    end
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

-- The tab's layouts built so far (see "The tab" below): each has its own Check again button and
-- status line, and all of them follow a scan
local function EachView(fn)
    local gear = GSI_UI.gearFrame
    for _, view in pairs(gear and gear.views or {}) do fn(view) end
end

-- A scan is over, finished or broken on the way: the tab's button works again
function GSI_UI:ScanEnded()
    EachView(function(view)
        if view.rescanBtn then
            view.rescanBtn:Enable()
            view.rescanBtn:SetText(L["Check again"])
        end
    end)
end

function GSI_UI:RunOptimization(onComplete)
    if GSI_UI.isOptimizing then
        GSI_UI.needsReoptimization = true
        return
    end

    local gear = GSI_UI.gearFrame
    local gearShown = gear and gear:IsShown()
    EachView(function(view)
        if view.rescanBtn then
            view.rescanBtn:Disable()
            view.rescanBtn:SetText(L["Checking..."])
        end
        if gearShown and view.statusText then
            view.statusText:SetText(L["Checking your bags..."])
            view.statusText:SetTextColor(unpack(GSI_UI.THEME.textSecondary))
        end
    end)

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
        EachView(function(view)
            if view.statusText then
                view.statusText:SetText(L["|cffff4444Optimization error:|r "] .. tostring(err))
            end
        end)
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

local function CurrentLockBuild()
    local class = (GSI_ClassicData and GSI_ClassicData.GetPlayerClass and GSI_ClassicData:GetPlayerClass())
        or (UnitClass and select(2, UnitClass("player")))
        or "UNKNOWN"
    local specIndex = GSI_StatWeights and GSI_StatWeights.GetActiveSpecIndex
        and GSI_StatWeights:GetActiveSpecIndex() or 1
    local mode = GSI_StatWeights and GSI_StatWeights.ResolveActiveMode
        and GSI_StatWeights:ResolveActiveMode(class, specIndex) or "ST"
    return specIndex, mode
end

local function IsSlotLocked(slotID, up)
    local specIndex, mode = CurrentLockBuild()
    local itemLink = GetInventoryItemLink and GetInventoryItemLink("player", slotID)
    local lockMode = GSI_Config and GSI_Config.GetGearSlotLockMode
        and GSI_Config:GetGearSlotLockMode(slotID, specIndex, mode, itemLink)
    return ((up and up.isLocked) or lockMode ~= nil) and true or false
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
local function CreateEquipButton(row, iconOnly, owner)
    owner = owner or row
    local template = BACKDROP_TEMPLATE and ("InsecureActionButtonTemplate," .. BACKDROP_TEMPLATE) or "InsecureActionButtonTemplate"
    local ok, btn = pcall(CreateFrame, "Button", nil, owner, template)
    local plain = not ok or not btn
    if plain then
        btn = CreateFrame("Button", nil, owner, BACKDROP_TEMPLATE)
    end
    btn:SetSize(iconOnly and 24 or 64, iconOnly and 24 or 22)
    btn:SetText(iconOnly and "" or L["Equip"])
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
-- Two layouts, picked under Settings > General (GearSetImproverDB.gearLayout):
-- as the game's character window, the default, or as a list with a row per
-- slot. Each is a frame of its own over the whole tab, built when it is first
-- shown; both show the same scan, each with its status line and buttons.
-- ----------------------------------------------------------------------------

local SLOT_TOKENS = {
    [1] = "HeadSlot", [2] = "NeckSlot", [3] = "ShoulderSlot", [4] = "ShirtSlot", [5] = "ChestSlot",
    [6] = "WaistSlot", [7] = "LegsSlot", [8] = "FeetSlot", [9] = "WristSlot", [10] = "HandsSlot",
    [11] = "Finger0Slot", [12] = "Finger1Slot", [13] = "Trinket0Slot", [14] = "Trinket1Slot",
    [15] = "BackSlot", [16] = "MainHandSlot", [17] = "SecondaryHandSlot", [18] = "RangedSlot",
    [19] = "TabardSlot",
}
-- Shirt and tabard stand where the character window has them; they add nothing to a score
local LOOK_ONLY = { [4] = true, [19] = true }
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

local function WornLink(setup, slotID)
    return (setup[slotID] and setup[slotID].link) or (GetInventoryItemLink and GetInventoryItemLink("player", slotID))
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

    if not frame.qualityBorders then
        frame.qualityBorders = {}
        for _, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
            local border = frame:CreateTexture(nil, "OVERLAY", nil, 7)
            border:SetColorTexture(1, 1, 1, 1)
            frame.qualityBorders[side] = border
        end
    end

    local thickness = math.max(1, math.floor(GSI_UI:PP(1) + 0.5))
    local borders = frame.qualityBorders
    borders.TOP:ClearAllPoints()
    borders.TOP:SetPoint("TOPLEFT", frame, "TOPLEFT")
    borders.TOP:SetPoint("TOPRIGHT", frame, "TOPRIGHT")
    borders.TOP:SetHeight(thickness)
    borders.BOTTOM:ClearAllPoints()
    borders.BOTTOM:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT")
    borders.BOTTOM:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT")
    borders.BOTTOM:SetHeight(thickness)
    borders.LEFT:ClearAllPoints()
    borders.LEFT:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -thickness)
    borders.LEFT:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, thickness)
    borders.LEFT:SetWidth(thickness)
    borders.RIGHT:ClearAllPoints()
    borders.RIGHT:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -thickness)
    borders.RIGHT:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, thickness)
    borders.RIGHT:SetWidth(thickness)
    for _, border in pairs(borders) do
        border:SetVertexColor(q[1], q[2], q[3], 1)
        border:Show()
    end
end

local function ClearBorderQuality(frame)
    if frame.qualityBorders then
        for _, border in pairs(frame.qualityBorders) do border:Hide() end
    end
end

local function ScoreText(link, slotID)
    local ok, score = pcall(function() return GSI_ItemScore:Calculate(link, nil, nil, nil, slotID) end)
    return (ok and type(score) == "number") and string.format("%.1f", score) or "..."
end

-- The optional slot detail card uses a two-state checkbox.
local function CreateLockCheck(owner, view, getSlotID)
    local lock = CreateFrame("CheckButton", nil, owner, "UICheckButtonTemplate")
    lock:SetSize(20, 20)
    GSI_UI:SkinCheckbox(lock)
    lock:SetScript("OnClick", function(selfCheck)
        local slotID = getSlotID()
        if not slotID then return end
        local nowLocked = selfCheck:GetChecked() and true or false
        local specIndex, mode = CurrentLockBuild()
        local itemLink = GetInventoryItemLink and GetInventoryItemLink("player", slotID)
        GSI_Config:SetGearSlotLockMode(slotID, nowLocked and "all" or nil, specIndex, mode, itemLink)
        if nowLocked then
            print(string.format(L["|cffffcc00[GearSetImprover]|r Slot |cff00ff00%s|r locked (will not be replaced during optimization)."], SlotName(slotID)))
        else
            print(string.format(L["|cffffcc00[GearSetImprover]|r Slot |cff00ff00%s|r unlocked."], SlotName(slotID)))
        end
        GSI_UI:RunOptimization()
        GSI_UI:UpdateGear(view.tab)
    end)
    lock:SetScript("OnEnter", function(selfCheck)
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
    lock:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return lock
end

local function GetLockMode(slotID)
    if not (GSI_Config and GSI_Config.GetGearSlotLockMode) then return nil end
    local specIndex, mode = CurrentLockBuild()
    local itemLink = GetInventoryItemLink and GetInventoryItemLink("player", slotID)
    local lockMode = GSI_Config:GetGearSlotLockMode(slotID, specIndex, mode, itemLink)
    if lockMode then return lockMode end
    local lockTarget
    lockTarget, lockMode = GSI_Config:GetGearSlotLockTarget(slotID, specIndex, mode)
    if lockTarget ~= nil then return lockMode end
end

local function UpdateLockIcon(button, slotID)
    local lockMode = GetLockMode(slotID)
    button.lockMode = lockMode
    if lockMode == "build" then
        button.icon:SetTexture(GSI_UI.ICONS.LOCK)
        button.icon:SetVertexColor(1, 0.58, 0.12)
        button.icon:SetAlpha(1)
        button.icon:SetSize(19.2, 19.2)
    elseif lockMode == "all" then
        button.icon:SetTexture(GSI_UI.ICONS.LOCK)
        button.icon:SetVertexColor(1, 0.16, 0.16)
        button.icon:SetAlpha(1)
        button.icon:SetSize(19.2, 19.2)
    else
        button.icon:SetTexture(GSI_UI.ICONS.LOCK_OPEN)
        button.icon:SetVertexColor(0.62, 0.66, 0.72)
        button.icon:SetAlpha(0.5)
        button.icon:SetSize(19.2, 19.2)
    end
    button.icon:ClearAllPoints()
    button.icon:SetPoint("CENTER")
end

local function CreateSlotLockButton(owner, view, slotID)
    local button = CreateFrame("Button", nil, owner)
    button:SetSize(24, 24)
    button:SetFrameLevel(owner:GetFrameLevel() + 5)

    button.icon = button:CreateTexture(nil, "ARTWORK")
    UpdateLockIcon(button, slotID)

    button:SetScript("OnClick", function()
        local currentMode = GetLockMode(slotID)
        local specIndex, mode = CurrentLockBuild()
        local itemLink = GetInventoryItemLink and GetInventoryItemLink("player", slotID)
        local lockTarget = GSI_Config:GetGearSlotLockTarget(slotID, specIndex, mode)
        local targetEquipped = lockTarget ~= nil
            and GSI_Config:IsGearSlotLockTarget(slotID, specIndex, mode, itemLink)
        local nextMode
        local nextTarget = itemLink
        if currentMode == "build" then
            nextMode = "all"
            if not targetEquipped then nextTarget = lockTarget end
        elseif currentMode == "all" then
            nextMode = nil
        else
            nextMode = "build"
        end
        GSI_Config:SetGearSlotLockMode(slotID, nextMode, specIndex, mode, nextTarget)
        GSI_UI:RunOptimization()
        GSI_UI:UpdateGear(view.tab)
    end)
    button:SetScript("OnEnter", function(selfButton)
        GameTooltip:SetOwner(selfButton, "ANCHOR_RIGHT")
        local lockMode = GetLockMode(slotID)
        if lockMode == "build" then
            GameTooltip:AddLine(L["Locked for current build"], 1, 0.58, 0.12)
            GameTooltip:AddLine(L["Click to lock this slot for all builds."], 1, 1, 1, true)
        elseif lockMode == "all" then
            GameTooltip:AddLine(L["Locked for all builds"], 1, 0.16, 0.16)
            GameTooltip:AddLine(L["Click to unlock this slot."], 1, 1, 1, true)
        else
            GameTooltip:AddLine(L["Free"], 0.62, 0.66, 0.72)
            GameTooltip:AddLine(L["Click to lock this slot for the current build."], 1, 1, 1, true)
        end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return button
end

local function CreateSaveSetButton(owner)
    local btn = CreateFrame("Button", nil, owner, BACKDROP_TEMPLATE)
    btn:SetText(L["Save as set"])
    GSI_UI:SkinButton(btn, nil, "SECONDARY")
    btn:SetScript("OnClick", function()
        if GSI_UI:SaveEquipmentSetForProfile(GSI_StatWeights:GetActiveSpecIndex()) then
            ClickSound()
        end
    end)
    btn:SetScript("OnEnter", function(selfBtn)
        GameTooltip:SetOwner(selfBtn, "ANCHOR_BOTTOMLEFT")
        GameTooltip:AddLine(L["Save Equipment Set to Character Profile"], 1, 0.82, 0)
        GameTooltip:AddLine(L["Saves current equipped gear as an Equipment Set in Blizzard Equipment Manager."], 1, 1, 1, true)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return btn
end

local function CreateRescanButton(owner)
    local btn = CreateFrame("Button", nil, owner, BACKDROP_TEMPLATE)
    btn:SetText(L["Check again"])
    GSI_UI:SkinButton(btn, nil, "SECONDARY")
    btn:SetScript("OnClick", function()
        ClickSound()
        GSI_UI._scanRequestedByUser = true
        GSI_UI:RunOptimization()
    end)
    return btn
end

local function CreateEquipAllButton(owner, view)
    local btn = CreateFrame("Button", nil, owner, BACKDROP_TEMPLATE)
    btn:SetText(L["Equip All"])
    GSI_UI:SkinButton(btn, nil, "PRIMARY")
    btn:SetScript("OnClick", function() EquipAllUpgrades(view) end)
    btn:Hide()
    return btn
end

-- What the scan found, in the layout's status line, and its Equip All button
local function UpdateStatus(view, count)
    local T = GSI_UI.THEME
    local status = view.statusText

    if not GSI_UI.lastScanned then
        view.equipAllBtn:Hide()
        status:SetText(view.compactStatus and L["Checking..."] or L["Checking your bags..."])
        status:SetTextColor(unpack(T.textSecondary))
        return
    end
    if GSI_UI.scanStale then
        view.equipAllBtn:Hide()
        status:SetText(view.compactStatus and L["Checking..."]
            or L["|cffffff00Spec / talents changed: rescanning bags with the new weights...|r"])
        status:SetTextColor(unpack(T.textSecondary))
        return
    end

    if count > 0 then
        if not GSI_UI.isEquippingAll then view.equipAllBtn:Show() end
        if view.compactStatus then
            status:SetText(string.format(L["%d upgrades | +%.1f"], count, GSI_UI.lastTotalGain or 0))
        else
            status:SetText(string.format(L["Better gear in your bags: %d. Together: +%.1f score."],
                count, GSI_UI.lastTotalGain or 0))
        end
        status:SetTextColor(unpack(T.success))
        return
    end

    if not GSI_UI.isEquippingAll then view.equipAllBtn:Hide() end
    if view.compactStatus then
        status:SetText(L["Optimized"])
    else
        local stats = GSI_UI.lastScanStats
        local detail = ""
        if stats and stats.equippableFound then
            if (stats.bankFound or 0) > 0 then
                detail = string.format(L[" (%d bag items and %d bank items checked)"],
                    stats.equippableFound, stats.bankFound)
            else
                detail = string.format(L[" (%d bag items checked)"], stats.equippableFound)
            end
        end
        status:SetText(L["You wear the best gear you have."] .. "|cff888888" .. detail .. "|r")
    end
    status:SetTextColor(unpack(T.textPrimary))
end

-- ----------------------------------------------------------------------------
-- As the character window
-- Gear stands around a stat radar. Suggested upgrade icons sit beside
-- equipped items; scan status sits beside the tab title.
-- ----------------------------------------------------------------------------

local LEFT_SLOTS   = { 1, 2, 3, 15, 5, 4, 19, 9 }
local RIGHT_SLOTS  = { 10, 6, 7, 8, 11, 12, 13, 14 }
local BOTTOM_SLOTS = { 16, 17, 18 }

-- The tab is 748 x 605 in the smallest window: gear slots flank an expanded center radar. They are
-- placed in view.doll, which is that wide and stays in the middle of a wider window.
local DOLL_AREA_W = 748
local DOLL_X, DOLL_TOP, DOLL_W = 16, -50, 600
local SLOT_SIZE, SLOT_STEP = 40, 60
local PANEL_X, PANEL_W = DOLL_X + DOLL_W + 16, 260
local LIST_ROWS = 9

local function PickSlot(view, slotID)
    if LOOK_ONLY[slotID] then return end
    view.pickedSlot = slotID
    GSI_UI:UpdateGear(view.tab)
end

local ToggleBagDropdown
local CreateBagDropdown
local CreateRadar, UpdateRadar, AnimateRadar

-- A slot of the doll: worn gear, its score, an adjacent clickable upgrade icon, and a lock control.
local function CreateSlotButton(view, slotID, side)
    local T = GSI_UI.THEME
    local btn = CreateFrame("Button", nil, view)
    btn:SetSize(SLOT_SIZE, SLOT_SIZE)
    btn.slotID = slotID
    btn.slotSide = side
    btn.emptyTexture = EmptySlotTexture(SLOT_TOKENS[slotID])

    btn.iconFrame = CreateFrame("Frame", nil, btn)
    btn.iconFrame:SetAllPoints()
    GSI_UI:ApplyMicroBorder(btn.iconFrame, T.borderSpecular)
    btn.icon = btn.iconFrame:CreateTexture(nil, "ARTWORK")
    btn.icon:SetAllPoints()
    btn.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    btn.lockButton = CreateSlotLockButton(btn, view, slotID)

    btn:SetScript("OnClick", function()
        if ToggleBagDropdown then ToggleBagDropdown(view, slotID) end
    end)

    if not LOOK_ONLY[slotID] then
        local upgradeRow = { slotID = slotID }
        btn.upgradeButton = CreateEquipButton(upgradeRow, true, btn)
        btn.upgradeRow = upgradeRow
        btn.upgradeIcon = btn.upgradeButton:CreateTexture(nil, "ARTWORK")
        btn.upgradeIcon:SetPoint("TOPLEFT", 2, -2)
        btn.upgradeIcon:SetPoint("BOTTOMRIGHT", -2, 2)
        btn.upgradeIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        if side == "LEFT" then
            btn.upgradeButton:SetPoint("LEFT", btn, "RIGHT", 3, 0)
        elseif side == "RIGHT" then
            btn.upgradeButton:SetPoint("RIGHT", btn, "LEFT", -3, 0)
        else
            btn.upgradeButton:SetPoint("BOTTOM", btn, "TOP", 0, 3)
        end
        btn.upgradeButton:SetScript("OnEnter", function(upgradeButton)
            upgradeButton.hover:Show()
            local preferLeft = side == "LEFT"
            ShowItemTooltip(upgradeButton, preferLeft, function()
                if upgradeRow.upgrade and upgradeRow.upgrade.itemLink then
                    GameTooltip:SetHyperlink(upgradeRow.upgrade.itemLink)
                end
            end)
        end)
        btn.upgradeButton:SetScript("OnLeave", function(upgradeButton)
            upgradeButton.hover:Hide()
            GameTooltip:Hide()
        end)
        btn.upgradeButton.hover = btn.upgradeButton:CreateTexture(nil, "OVERLAY")
        btn.upgradeButton.hover:SetAllPoints()
        btn.upgradeButton.hover:SetColorTexture(1, 1, 1, 0.12)
        btn.upgradeButton.hover:Hide()
        btn.upgradeButton:Hide()
    end

    btn.hover = btn.iconFrame:CreateTexture(nil, "OVERLAY", nil, 1)
    btn.hover:SetAllPoints()
    btn.hover:SetColorTexture(1, 1, 1, 0.12)
    btn.hover:Hide()

    btn:SetScript("OnEnter", function(selfBtn)
        selfBtn.hover:Show()
        ShowItemTooltip(selfBtn, side == "LEFT", function()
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
                GameTooltip:AddLine(L["Upgrade"], 1, 0.82, 0)
                local mark = IsSlotLocked(slotID, up) and T.warning or T.success
                GameTooltip:AddDoubleLine(UpgradeText(up), string.format("%+.1f", up.delta or 0), 1, 1, 1, mark[1], mark[2], mark[3])
            end
        end)
    end)
    btn:SetScript("OnLeave", function(selfBtn)
        selfBtn.hover:Hide()
        GameTooltip:Hide()
    end)
    return btn
end

local RADAR_AXIS_COUNT = 6
local RADAR_RADIUS = 132
local RADAR_LABEL_RADIUS = 156
local RADAR_TITLE_RADIUS = RADAR_LABEL_RADIUS + 20
local RADAR_DETAIL_RADIUS = RADAR_LABEL_RADIUS - 10
local RADAR_FILL_STEP = 1
local RADAR_PROGRESS_COLORS = {
    { 1.00, 0.20, 0.20 },
    { 1.00, 0.48, 0.12 },
    { 1.00, 0.82, 0.15 },
    { 0.68, 0.90, 0.18 },
    { 0.20, 0.88, 0.35 },
}

local function RadarProgressColor(progress)
    if progress < 0.25 then return RADAR_PROGRESS_COLORS[1] end
    if progress < 0.50 then return RADAR_PROGRESS_COLORS[2] end
    if progress < 0.75 then return RADAR_PROGRESS_COLORS[3] end
    if progress < 0.90 then return RADAR_PROGRESS_COLORS[4] end
    return RADAR_PROGRESS_COLORS[5]
end

local function CreateRadarLine(parent, color, alpha, thickness, layer, subLevel)
    local line = parent:CreateTexture(nil, layer or "ARTWORK", nil, subLevel)
    line:SetColorTexture(color[1], color[2], color[3], alpha)
    line:SetSize(1, thickness)
    return line
end

local function SetRadarSegment(line, parent, x1, y1, x2, y2)
    local dx, dy = x2 - x1, y2 - y1
    local length = math.sqrt(dx * dx + dy * dy)
    line:SetSize(length, line:GetHeight())
    line:ClearAllPoints()
    line:SetPoint("CENTER", parent, "CENTER", (x1 + x2) / 2, (y1 + y2) / 2)
    line:SetRotation(math.atan2(dy, dx))
end

local function RadarPoint(index, radius)
    local angle = math.pi / 2 - ((index - 1) * (2 * math.pi / RADAR_AXIS_COUNT))
    return math.cos(angle) * radius, math.sin(angle) * radius
end

local function RenderRadarFill(radar, points, progress)
    if not radar.fillSlices then return end

    for sliceIndex, slice in ipairs(radar.fillSlices) do
        local x = -RADAR_RADIUS + (sliceIndex - 0.5) * RADAR_FILL_STEP
        local intersections = {}
        for index = 1, #points do
            local nextIndex = index % #points + 1
            local first, second = points[index], points[nextIndex]
            local firstX, firstY = first[1] * progress, first[2] * progress
            local secondX, secondY = second[1] * progress, second[2] * progress
            if (firstX <= x and secondX > x) or (secondX <= x and firstX > x) then
                local ratio = (x - firstX) / (secondX - firstX)
                intersections[#intersections + 1] = firstY + (secondY - firstY) * ratio
            end
        end
        table.sort(intersections)

        for intervalIndex, texture in ipairs(slice) do
            local firstY = intersections[(intervalIndex - 1) * 2 + 1]
            local secondY = intersections[(intervalIndex - 1) * 2 + 2]
            if firstY and secondY and secondY - firstY > 0.5 then
                texture:ClearAllPoints()
                texture:SetPoint("CENTER", radar, "CENTER", x, (firstY + secondY) / 2)
                texture:SetSize(RADAR_FILL_STEP * 2 + 0.02, secondY - firstY)
                texture:Show()
            else
                texture:Hide()
            end
        end
    end
end

local function ShowRadarTooltip(owner, axis)
    if not axis or axis.title == "" then return end
    local centerX = owner:GetCenter()
    local anchor = centerX and UIParent and centerX > UIParent:GetWidth() / 2
        and "ANCHOR_LEFT" or "ANCHOR_RIGHT"
    GameTooltip:SetOwner(owner, anchor)
    GameTooltip:ClearLines()
    GameTooltip:AddLine(axis.title, 1, 0.82, 0)
    if axis.detail and axis.detail ~= "" then
        local color = axis.trafficLight and axis.progress ~= nil
            and RadarProgressColor(axis.progress) or { 1, 1, 1 }
        GameTooltip:AddLine(axis.detail, color[1], color[2], color[3])
    end
    if axis.hitTargets then
        local hit = axis.hitTargets
        if hit.current ~= nil then
            GameTooltip:AddLine(string.format(L["Current hit chance: %.1f%%"], hit.current), 1, 1, 1)
        else
            GameTooltip:AddLine(L["Hit chance is unavailable."], 0.78, 0.82, 0.9)
        end
        GameTooltip:AddLine(string.format(L["Same-level target: %.1f%%"], hit.currentLevelCap), 0.78, 0.82, 0.9)
        GameTooltip:AddLine(string.format(L["Raid boss cap: %.1f%%"], hit.raidBossCap), 0.78, 0.82, 0.9)
        if hit.current ~= nil then
            local T = GSI_UI.THEME
            if hit.current >= hit.currentLevelCap then
                GameTooltip:AddLine(L["Same-level target reached"], T.success[1], T.success[2], T.success[3])
            else
                GameTooltip:AddLine(L["Same-level target not reached"], T.warning[1], T.warning[2], T.warning[3])
            end
        end
    elseif axis.critTargets then
        GameTooltip:AddLine(string.format(L["Required crit immunity: %.1f%%"], axis.critTargets.required), 0.78, 0.82, 0.9)
        if axis.tooltip and axis.tooltip ~= "" then
            GameTooltip:AddLine(axis.tooltip, 0.78, 0.82, 0.9, true)
        end
    elseif axis.tooltip and axis.tooltip ~= "" then
        GameTooltip:AddLine(axis.tooltip, 0.78, 0.82, 0.9, true)
    end
    if axis.capTooltip then
        GameTooltip:AddLine(axis.capTooltip, 0.78, 0.82, 0.9, true)
    end
    GameTooltip:Show()
end

local function CreateRadarHotspot(radar, index, width, height)
    local button = CreateFrame("Button", nil, radar)
    button:SetSize(width, height)
    button:SetFrameLevel(radar:GetFrameLevel() + 6)
    button:EnableMouse(true)
    button:SetScript("OnEnter", function(self)
        ShowRadarTooltip(self, self.axis)
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    button.axisIndex = index
    return button
end

local function RenderRadarValues(radar, axes, fillProgress)
    if not axes then return end

    local points = {}
    for index = 1, RADAR_AXIS_COUNT do
        local axis = axes[index]
        local value = math.max(0, math.min(1, axis.value or 0))
        local x, y = RadarPoint(index, RADAR_RADIUS * value)
        points[index] = { x, y }
        radar.nodeGlows[index]:ClearAllPoints()
        radar.nodeGlows[index]:SetPoint("CENTER", radar, "CENTER", x, y)
        radar.nodes[index]:ClearAllPoints()
        radar.nodes[index]:SetPoint("CENTER", radar, "CENTER", x, y)
        local nodeColor = axis.trafficLight and axis.progress ~= nil
            and RadarProgressColor(axis.progress) or GSI_UI.THEME.accent
        radar.nodeGlows[index]:SetVertexColor(nodeColor[1], nodeColor[2], nodeColor[3], 0.62)
        radar.nodes[index]:SetVertexColor(nodeColor[1], nodeColor[2], nodeColor[3], 1)
        radar.nodes[index]:Show()

        local nodeHotspot = radar.nodeHotspots[index]
        nodeHotspot:ClearAllPoints()
        nodeHotspot:SetPoint("CENTER", radar, "CENTER", x, y)
        nodeHotspot:SetShown(axis.title ~= "")
    end

    radar.dataPoints = points
    RenderRadarFill(radar, points, fillProgress)

    for index = 1, RADAR_AXIS_COUNT do
        local nextIndex = index % RADAR_AXIS_COUNT + 1
        local a, b = points[index], points[nextIndex]
        SetRadarSegment(radar.dataGlowSegments[index], radar, a[1], a[2], b[1], b[2])
        SetRadarSegment(radar.dataSegments[index], radar, a[1], a[2], b[1], b[2])
    end
end

AnimateRadar = function(view)
    local radar = view and view.radar
    if not radar or not radar:IsShown() or not radar.axes then return end
    radar.isAnimating = true
    radar.dataProgress = 0
    RenderRadarValues(radar, radar.axes, 0)
    GSI_UI:Animate(radar.fillSlices, 0.72, function(_, dataProgress)
        radar.dataProgress = dataProgress
        RenderRadarFill(radar, radar.dataPoints, dataProgress)
    end, function()
        radar.dataProgress = 1
        RenderRadarFill(radar, radar.dataPoints, 1)
        radar.isAnimating = false
        radar.hasAnimated = true
    end, "easeOutCubic")
end

function GSI_UI:AnimateGearRadar(view)
    AnimateRadar(view)
end

CreateRadar = function(view)
    local T = GSI_UI.THEME
    local radar = CreateFrame("Frame", nil, view)
    radar:SetSize(440, 440)
    radar:SetPoint("CENTER", view.doll, "TOPLEFT", DOLL_X + DOLL_W / 2, DOLL_TOP - 216)
    radar:SetFrameLevel(view:GetFrameLevel() + 1)
    radar:EnableMouse(false)
    view.radar = radar

    local red, green, blue = GSI_UI:GetClassColor()
    radar.glow = radar:CreateTexture(nil, "BACKGROUND", nil, 2)
    radar.glow:SetSize(310, 310)
    radar.glow:SetPoint("CENTER")
    radar.glow:SetTexture(GSI_UI.TEX.RADIAL_GLOW)
    radar.glow:SetBlendMode("ADD")
    radar.glow:SetVertexColor(red, green, blue, 0.13)

    radar.fillSlices = {}
    local fillColor = T.accent
    local sliceCount = math.ceil((RADAR_RADIUS * 2) / RADAR_FILL_STEP)
    for sliceIndex = 1, sliceCount do
        local slice = {}
        for intervalIndex = 1, math.ceil(RADAR_AXIS_COUNT / 2) do
            local texture = radar:CreateTexture(nil, "ARTWORK", nil, -1)
            texture:SetColorTexture(fillColor[1], fillColor[2], fillColor[3], 0.12)
            texture:Hide()
            slice[intervalIndex] = texture
        end
        radar.fillSlices[sliceIndex] = slice
    end

    radar.gridSegments = {}
    local gridColor = T.borderSubtle
    for ring = 1, 5 do
        local radius = RADAR_RADIUS * ring / 5
        for index = 1, RADAR_AXIS_COUNT do
            local nextIndex = index % RADAR_AXIS_COUNT + 1
            local x1, y1 = RadarPoint(index, radius)
            local x2, y2 = RadarPoint(nextIndex, radius)
            local alpha = ring == 5 and 0.78 or (ring == 3 and 0.48 or 0.28)
            local line = CreateRadarLine(radar, ring == 5 and T.accent or gridColor, alpha, GSI_UI:PP(ring == 5 and 1.5 or 1))
            SetRadarSegment(line, radar, x1, y1, x2, y2)
            radar.gridSegments[#radar.gridSegments + 1] = line
        end
    end

    radar.calibrationTicks = {}
    for index = 1, RADAR_AXIS_COUNT do
        local angle = math.pi / 2 - ((index - 0.5) * (2 * math.pi / RADAR_AXIS_COUNT))
        local innerRadius, outerRadius = RADAR_RADIUS + 5, RADAR_RADIUS + 11
        local x1, y1 = math.cos(angle) * innerRadius, math.sin(angle) * innerRadius
        local x2, y2 = math.cos(angle) * outerRadius, math.sin(angle) * outerRadius
        local tick = CreateRadarLine(radar, T.accent, 0.68, GSI_UI:PP(2), "ARTWORK", 1)
        SetRadarSegment(tick, radar, x1, y1, x2, y2)
        radar.calibrationTicks[index] = tick
    end

    radar.spokes = {}
    for index = 1, RADAR_AXIS_COUNT do
        local x, y = RadarPoint(index, RADAR_RADIUS)
        local line = CreateRadarLine(radar, T.accent, 0.24, GSI_UI:PP(1))
        SetRadarSegment(line, radar, 0, 0, x, y)
        radar.spokes[index] = line
    end

    radar.dataGlowSegments = {}
    radar.dataSegments = {}
    radar.nodeGlows = {}
    radar.nodes = {}
    radar.labels = {}
    radar.details = {}
    radar.nodeHotspots = {}
    radar.labelHotspots = {}
    for index = 1, RADAR_AXIS_COUNT do
        radar.dataGlowSegments[index] = CreateRadarLine(radar, T.accent, 0.24, GSI_UI:PP(8))
        radar.dataSegments[index] = CreateRadarLine(radar, T.accent, 1, GSI_UI:PP(2.5), "OVERLAY", -1)
        local nodeGlow = radar:CreateTexture(nil, "OVERLAY", nil, -2)
        nodeGlow:SetSize(26, 26)
        nodeGlow:SetTexture(GSI_UI.TEX.RADIAL_GLOW)
        nodeGlow:SetBlendMode("ADD")
        nodeGlow:SetVertexColor(T.accent[1], T.accent[2], T.accent[3], 0.55)
        radar.nodeGlows[index] = nodeGlow

        local node = radar:CreateTexture(nil, "OVERLAY", nil, 1)
        node:SetSize(9, 9)
        node:SetTexture(GSI_UI.TEX.CIRCLE)
        node:SetVertexColor(T.accent[1], T.accent[2], T.accent[3], 1)
        radar.nodes[index] = node

        local label = GSI_UI:CreateText(radar, "SMALL", "", "CENTER")
        label:SetWidth(104)
        label:SetHeight(36)
        label:SetWordWrap(true)
        local titleRadius = RADAR_TITLE_RADIUS
        if index == 1 or index == 4 then
            titleRadius = titleRadius - 12
        elseif index == 2 or index == 3 then
            titleRadius = titleRadius + 12
        end
        local titleX, titleY = RadarPoint(index, titleRadius)
        label:SetPoint("CENTER", radar, "CENTER", titleX, titleY)
        label:SetTextColor(unpack(T.textSecondary))
        radar.labels[index] = label

        local detail = GSI_UI:CreateText(radar, "MONO_NUM", "", "CENTER")
        detail:SetWidth(112)
        detail:SetHeight(16)
        detail:SetWordWrap(false)
        local detailRadius = RADAR_DETAIL_RADIUS
        if index == 2 or index == 3 then
            detailRadius = detailRadius + 12
        end
        local detailX, detailY = RadarPoint(index, detailRadius)
        detail:SetPoint("CENTER", radar, "CENTER", detailX, detailY)
        detail:SetTextColor(unpack(T.textSecondary))
        radar.details[index] = detail

        local hotspotX, hotspotY = RadarPoint(index, (titleRadius + detailRadius) / 2)
        local labelHotspot = CreateRadarHotspot(radar, index, 120, 78)
        labelHotspot:SetPoint("CENTER", radar, "CENTER", hotspotX, hotspotY)
        radar.labelHotspots[index] = labelHotspot
        radar.nodeHotspots[index] = CreateRadarHotspot(radar, index, 18, 18)
    end

    radar.heading = GSI_UI:CreateText(view, "CARD_TITLE", "", "CENTER")
    radar.heading:SetPoint("TOP", view.doll, "TOPLEFT", DOLL_X + DOLL_W / 2, DOLL_TOP - 18)
    radar.heading:SetWidth(DOLL_W - 80)
    radar.heading:SetWordWrap(false)

    view:HookScript("OnShow", function()
        radar.isAnimating = false
        AnimateRadar(view)
    end)
    view:HookScript("OnHide", function()
        if radar.isAnimating then radar.isAnimating = false end
    end)
end

local function BuildRadarAxes()
    local axes = {}
    local specIndex = (GSI_StatWeights and GSI_StatWeights.GetActiveSpecIndex
        and GSI_StatWeights:GetActiveSpecIndex()) or 1
    local role = (GSI_StatWeights and GSI_StatWeights.GetRole
        and GSI_StatWeights:GetRole(specIndex)) or "dps"
    local usesSpellHit = GSI_StatWeights and GSI_StatWeights.IsCasterSpec
        and GSI_StatWeights:IsCasterSpec(specIndex) or false
    local hit = nil
    if GSI_ItemScore and GSI_ItemScore.GetCurrentHit then
        local ok, value = pcall(GSI_ItemScore.GetCurrentHit, GSI_ItemScore, usesSpellHit, specIndex, role)
        if ok and type(value) == "number" then hit = value end
    end
    local currentLevelCap = usesSpellHit and 4 or 5
    local caps = GSI_Config and GSI_Config.Caps or {}
    local raidBossCap = usesSpellHit and (caps.SpellHitCap or 16) or (caps.MeleeHitCap or 8)
    local hitTargets = {
        current = hit,
        currentLevelCap = currentLevelCap,
        raidBossCap = raidBossCap,
    }

    if role == "tank" then
        local defense = nil
        if GSI_ItemScore and GSI_ItemScore.GetCurrentDefense then
            local ok, value = pcall(GSI_ItemScore.GetCurrentDefense, GSI_ItemScore)
            if ok and type(value) == "number" then defense = value end
        end
        local playerLevel = (UnitLevel and UnitLevel("player")) or 60
        local baseDefense = playerLevel * 5
        local defenseCap = caps.TankDefenseCap or 440
        local requiredCritReduction = math.max(0.1, (defenseCap - baseDefense) * 0.04)
        local defenseCritReduction = defense and math.max(0, defense - baseDefense) * 0.04 or 0
        local defenseComplete = nil
        if defense then defenseComplete = defenseCritReduction >= requiredCritReduction end
        axes[#axes + 1] = {
            title = L["Crit immunity"],
            detail = defense and string.format("%.1f%%", defenseCritReduction) or "--",
            value = math.min(1, defenseCritReduction / requiredCritReduction),
            progress = defense and math.max(0, math.min(1, defenseCritReduction / requiredCritReduction)) or nil,
            trafficLight = true,
            complete = defenseComplete,
            tooltip = L["Defense-based contribution to critical-hit reduction."],
            critTargets = { required = requiredCritReduction },
            capTooltip = L["The outer edge is the crit immunity threshold."],
        }
    end

    axes[#axes + 1] = {
        title = L["Hit chance"],
        detail = hit and string.format("%.1f%%", hit) or "--",
        value = hit and math.max(0, hit) / raidBossCap or 0,
        progress = hit and math.max(0, math.min(1, hit / raidBossCap)) or nil,
        trafficLight = true,
        complete = hit and hit >= currentLevelCap or nil,
        hitTargets = hitTargets,
        capTooltip = L["The outer edge is the raid boss hit cap."],
    }

    local weights = {}
    if GSI_StatWeights and GSI_StatWeights.GetWeightsReadOnly then
        local ok, result = pcall(GSI_StatWeights.GetWeightsReadOnly, GSI_StatWeights, specIndex)
        if ok and type(result) == "table" then weights = result end
    end

    local statNames = GSI_UI.STAT_DISPLAY_NAMES or {}
    local weightedStats = {}
    for statKey, value in pairs(weights) do
        if statKey ~= "Hit" and statKey ~= "Defense"
            and statNames[statKey] and type(value) == "number"
            and value > 0 and value == value and value < math.huge then
            weightedStats[#weightedStats + 1] = {
                key = statKey,
                name = statNames[statKey],
                weight = value,
            }
        end
    end
    table.sort(weightedStats, function(a, b)
        if a.weight ~= b.weight then return a.weight > b.weight end
        return a.key < b.key
    end)

    local weightCount = RADAR_AXIS_COUNT - #axes
    local topWeight = weightedStats[1] and weightedStats[1].weight or 1
    for index = 1, weightCount do
        local stat = weightedStats[index]
        if stat then
            axes[#axes + 1] = {
                title = stat.name,
                detail = string.format("%.1f", stat.weight),
                value = stat.weight / topWeight,
                tooltip = L["Higher means more value per point; this is not your equipped stat total."],
            }
        end
    end

    while #axes < RADAR_AXIS_COUNT do
        axes[#axes + 1] = { title = "", detail = "", value = 0 }
    end
    return axes, role, hitTargets
end

UpdateRadar = function(view)
    local radar = view and view.radar
    if not radar then return end

    local axes = BuildRadarAxes()
    radar.heading:SetText(GSI_UI:GetActiveModeLabel())
    radar.axes = axes
    local signatureParts = {}
    for index = 1, RADAR_AXIS_COUNT do
        local axis = axes[index]
        signatureParts[#signatureParts + 1] = axis.title or ""
        signatureParts[#signatureParts + 1] = axis.detail or ""
        signatureParts[#signatureParts + 1] = string.format("%.6f", axis.value or 0)
    end
    signatureParts[#signatureParts + 1] = radar.heading:GetText() or ""
    local signature = table.concat(signatureParts, "\031")
    local axesChanged = radar.axesSignature ~= signature
    radar.axesSignature = signature

    for index = 1, RADAR_AXIS_COUNT do
        local axis = axes[index]
        local label = radar.labels[index]
        local detail = radar.details[index]
        local labelHotspot = radar.labelHotspots[index]
        labelHotspot.axis = axis
        radar.nodeHotspots[index].axis = axis
        if axis.title ~= "" then
            label:SetText(axis.title)
            label:Show()
            detail:SetText(type(axis.detail) == "string" and axis.detail ~= "" and axis.detail or "-")
            detail:Show()
            labelHotspot:Show()
            local T = GSI_UI.THEME
            label:SetTextColor(unpack(T.textSecondary))
            if axis.trafficLight and axis.progress ~= nil then
                local color = RadarProgressColor(axis.progress)
                detail:SetTextColor(color[1], color[2], color[3], 1)
            elseif axis.trafficLight then
                detail:SetTextColor(unpack(T.textMuted))
            elseif axis.complete == true then
                detail:SetTextColor(unpack(T.success))
            elseif axis.complete == false then
                detail:SetTextColor(unpack(T.warning))
            else
                detail:SetTextColor(unpack(T.textSecondary))
            end
        else
            label:SetText("")
            label:Hide()
            detail:SetText("")
            detail:Hide()
            labelHotspot:Hide()
        end
    end

    if radar:IsShown() and axesChanged then
        AnimateRadar(view)
    else
        RenderRadarValues(radar, axes, radar.dataProgress or 1)
    end
end

local function CreatePanelCard(view, top, height)
    local card = CreateFrame("Frame", nil, view, BACKDROP_TEMPLATE)
    card:SetPoint("TOPLEFT", view, "TOPLEFT", PANEL_X, top)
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
local function CreateSummaryStatus(view)
    local status = GSI_UI:CreateText(view, "SMALL", L["Checking..."], "LEFT")
    status:SetPoint("LEFT", view.tab.gearTitle, "RIGHT", 10, 0)
    status:SetWidth(170)
    status:SetWordWrap(false)
    view.statusText = status
    view.compactStatus = true
end

local function CreateActionBar(view)
    local bar = CreateFrame("Frame", nil, view)
    bar:SetSize(434, 28)
    bar:SetPoint("TOPRIGHT", view, "TOPRIGHT", -16, -12)

    view.equipAllBtn = CreateEquipAllButton(bar, view)
    view.equipAllBtn:SetSize(136, 24)
    view.equipAllBtn:SetPoint("LEFT", bar, "LEFT", 0, 0)

    view.rescanBtn = CreateRescanButton(bar)
    view.rescanBtn:SetSize(126, 24)
    view.rescanBtn:SetPoint("LEFT", view.equipAllBtn, "RIGHT", 8, 0)

    local saveSetBtn = CreateSaveSetButton(bar)
    saveSetBtn:SetSize(156, 24)
    saveSetBtn:SetPoint("LEFT", view.rescanBtn, "RIGHT", 8, 0)
end

-- The slot picked: what is worn there, what is better, Equip and Lock
local function CreateSlotCard(view)
    local T = GSI_UI.THEME
    local card = CreatePanelCard(view, -132, 178)
    view.slotCard = card

    card.hint = GSI_UI:CreateText(card, "BODY", L["Click a slot to see it here."], "CENTER")
    card.hint:SetPoint("LEFT", 10, 0)
    card.hint:SetPoint("RIGHT", -10, 0)

    card.parts = {}
    local function Part(region) card.parts[#card.parts + 1] = region; return region end

    card.slotName = Part(GSI_UI:CreateText(card, "CARD_TITLE", "", "LEFT"))
    card.slotName:SetPoint("TOPLEFT", 10, -10)
    card.slotName:SetPoint("RIGHT", card, "RIGHT", -80, 0)
    card.slotName:SetWordWrap(false)

    card.lock = Part(CreateLockCheck(card, view, function() return card.slotID end))
    card.lock:SetPoint("TOPRIGHT", -8, -6)

    card.lockLabel = Part(GSI_UI:CreateText(card, "SMALL", L["Lock"], "RIGHT"))
    card.lockLabel:SetPoint("RIGHT", card.lock, "LEFT", -2, 0)

    card.wornHead = Part(GSI_UI:CreateText(card, "SMALL", L["Worn"], "LEFT"))
    card.wornHead:SetPoint("TOPLEFT", 10, -36)
    card.worn = Part(CreateItemLine(card, function(tip)
        local btn = card.slotID and view.slots[card.slotID]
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
local function CreateListCard(view)
    local T = GSI_UI.THEME
    local card = CreatePanelCard(view, -318, 272)
    view.listCard = card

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
            if selfRow.slotID then PickSlot(view, selfRow.slotID) end
        end)
        row:Hide()
        card.rows[i] = row
    end

    card.more = GSI_UI:CreateText(card, "SMALL", "", "LEFT")
    card.more:SetPoint("TOPLEFT", 10, -(32 + LIST_ROWS * 25 + 2))
end

local function DrawDoll(view)
    -- Only an anchor: the slots and the radar are the view's children
    view.doll = CreateFrame("Frame", nil, view)
    view.doll:SetPoint("TOP", view, "TOP", 0, 0)
    view.doll:SetSize(DOLL_AREA_W, 1)
    CreateRadar(view)

    view.slots = {}
    for i, slotID in ipairs(LEFT_SLOTS) do
        local btn = CreateSlotButton(view, slotID, "LEFT")
        btn:SetPoint("TOPLEFT", view.doll, "TOPLEFT", DOLL_X + 12, DOLL_TOP - (i - 1) * SLOT_STEP)
        view.slots[slotID] = btn
    end
    for i, slotID in ipairs(RIGHT_SLOTS) do
        local btn = CreateSlotButton(view, slotID, "RIGHT")
        btn:SetPoint("TOPLEFT", view.doll, "TOPLEFT", DOLL_X + DOLL_W - SLOT_SIZE - 12, DOLL_TOP - (i - 1) * SLOT_STEP)
        view.slots[slotID] = btn
    end
    local weaponsTop = DOLL_TOP - ((#LEFT_SLOTS - 1) * SLOT_STEP + SLOT_SIZE) - 20
    local center = DOLL_X + DOLL_W / 2
    for i, slotID in ipairs(BOTTOM_SLOTS) do
        local btn = CreateSlotButton(view, slotID, "BOTTOM")
        btn:SetPoint("TOPLEFT", view.doll, "TOPLEFT", center - SLOT_SIZE / 2 + (i - 2) * 88, weaponsTop)
        view.slots[slotID] = btn
    end

    local labels = CreateFrame("Frame", nil, view)
    labels:SetAllPoints()
    labels:SetFrameLevel(view:GetFrameLevel() + 5)
    view.slotLabels = labels
    for _, btn in pairs(view.slots) do
        btn.scoreText = GSI_UI:CreateText(labels, "MONO_NUM", "", "CENTER")
        btn.gainText = GSI_UI:CreateText(labels, "MONO_NUM", "", "CENTER")
        for _, fs in ipairs({ btn.scoreText, btn.gainText }) do
            fs:SetWidth(SLOT_SIZE)
            fs:SetWordWrap(false)
        end
        btn.scoreText:SetTextColor(unpack(GSI_UI.THEME.textSecondary))
        btn.scoreText:SetPoint("TOP", btn, "BOTTOM", 0, -2)
        if btn.lockButton then
            if btn.slotSide == "LEFT" then
                btn.lockButton:SetPoint("RIGHT", btn.scoreText, "LEFT", 7, 0)
            else
                btn.lockButton:SetPoint("LEFT", btn.scoreText, "RIGHT", -7, 0)
            end
        end
        if btn.slotSide ~= "BOTTOM" and btn.upgradeButton then
            btn.gainText:SetPoint("TOP", btn.upgradeButton, "BOTTOM", 0, -2)
        else
            btn.gainText:SetPoint("TOP", btn.scoreText, "BOTTOM", 0, -2)
        end
    end

    CreateBagDropdown(view)
    CreateSummaryStatus(view)
    CreateActionBar(view)
end

local function UpdateSlotCard(view)
    local T = GSI_UI.THEME
    local card = view.slotCard
    local slotID = view.pickedSlot
    local btn = slotID and view.slots[slotID]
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
            string.format("%+.1f", up.delta or 0), mark)
        card.up:Show()
        card.none:Hide()
        if isLocked and not up.isPinnedTarget then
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

local function UpdateListCard(view, sorted)
    local T = GSI_UI.THEME
    local card = view.listCard
    card.empty:SetShown(GSI_UI.lastScanned and not GSI_UI.scanStale and #sorted == 0 or false)
    for i, row in ipairs(card.rows) do
        local item = sorted[i]
        if item then
            local up = item.up
            row.slotID, row.upgrade = item.slotID, up
            row.icon:SetTexture(GetItemIcon(up.itemLink))
            row.text:SetText("|cff8c93a8" .. SlotName(item.slotID) .. "|r  " .. UpgradeText(up))
            local mark = IsSlotLocked(item.slotID, up) and T.warning or T.success
            row.gain:SetText(string.format("%+.1f", up.delta or 0))
            row.gain:SetTextColor(mark[1], mark[2], mark[3], 1)
            row.sel:SetShown(item.slotID == view.pickedSlot)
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

CreateBagDropdown = function(view)
    local T = GSI_UI.THEME
    local panel = CreateFrame("Frame", nil, UIParent, BACKDROP_TEMPLATE)
    panel:SetSize(PANEL_W, 360)
    panel:SetFrameStrata("FULLSCREEN_DIALOG")
    panel:SetFrameLevel(500)
    GSI_UI:SkinCard(panel)
    panel:Hide()
    view.bagDropdown = panel
    view:HookScript("OnHide", function() panel:Hide() end)

    panel.title = GSI_UI:CreateText(panel, "CARD_TITLE", "", "LEFT")
    panel.title:SetPoint("TOPLEFT", 10, -10)
    panel.title:SetPoint("RIGHT", panel, "RIGHT", -34, 0)
    panel.title:SetWordWrap(false)

    panel.close = CreateFrame("Button", nil, panel)
    panel.close:SetSize(22, 22)
    panel.close:SetPoint("TOPRIGHT", -4, -4)
    panel.close.icon = panel.close:CreateTexture(nil, "ARTWORK")
    panel.close.icon:SetSize(14, 14)
    panel.close.icon:SetPoint("CENTER")
    panel.close.icon:SetTexture(GSI_UI.ICONS.CLOSE)
    panel.close:SetScript("OnClick", function()
        panel:Hide()
        view.pickedSlot = nil
    end)

    panel.message = GSI_UI:CreateText(panel, "SMALL", "", "LEFT")
    panel.message:SetPoint("TOPLEFT", 10, -34)
    panel.message:SetPoint("RIGHT", panel, "RIGHT", -10, 0)
    panel.message:SetHeight(18)
    panel.message:SetTextColor(unpack(T.textMuted))

    panel.scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
    panel.scroll:SetPoint("TOPLEFT", 6, -52)
    panel.scroll:SetPoint("BOTTOMRIGHT", -26, 10)
    panel.content = CreateFrame("Frame", nil, panel.scroll)
    panel.content:SetSize(PANEL_W - 42, 1)
    panel.scroll:SetScrollChild(panel.content)
    panel.scroll:EnableMouseWheel(true)
    panel.scroll:SetScript("OnMouseWheel", function(scroll, delta)
        local maxScroll = math.max(0, panel.content:GetHeight() - scroll:GetHeight())
        local newScroll = math.max(0, math.min(maxScroll, scroll:GetVerticalScroll() - delta * 84))
        scroll:SetVerticalScroll(newScroll)
    end)
    panel.rows = {}
    panel:SetScript("OnUpdate", function(self)
        local mouseDown = IsMouseButtonDown("LeftButton") or IsMouseButtonDown("RightButton")
        if mouseDown and not self.mouseWasDown then
            if not self.slotClickPending then
                local cursorX, cursorY = GetCursorPosition()
                local scale = UIParent:GetEffectiveScale()
                cursorX, cursorY = cursorX / scale, cursorY / scale
                self.outsideClickPending = cursorX < self:GetLeft() or cursorX > self:GetRight()
                    or cursorY < self:GetBottom() or cursorY > self:GetTop()
            end
        elseif not mouseDown and self.mouseWasDown then
            if self.outsideClickPending then
                self:Hide()
                view.pickedSlot = nil
            end
            self.outsideClickPending = nil
            self.slotClickPending = nil
        end
        self.mouseWasDown = mouseDown
    end)
end

local function CreateBagDropdownRow(view, panel, index)
    local T = GSI_UI.THEME
    local row = CreateFrame("Button", nil, panel.content)
    row:SetSize(PANEL_W - 44, 28)
    row:SetPoint("TOPLEFT", 0, -(index - 1) * 28)

    row.hover = row:CreateTexture(nil, "BACKGROUND", nil, 1)
    row.hover:SetAllPoints()
    row.hover:SetColorTexture(1, 1, 1, 0.06)
    row.hover:Hide()

    row.iconFrame = CreateFrame("Frame", nil, row)
    row.iconFrame:SetSize(22, 22)
    row.iconFrame:SetPoint("LEFT", 2, 0)
    GSI_UI:ApplyMicroBorder(row.iconFrame, T.borderSpecular)
    row.icon = row.iconFrame:CreateTexture(nil, "ARTWORK")
    row.icon:SetAllPoints()
    row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    row.score = GSI_UI:CreateText(row, "MONO_NUM", "", "RIGHT")
    row.score:SetPoint("RIGHT", row, "RIGHT", -4, 0)
    row.score:SetWidth(48)
    row.score:SetWordWrap(false)

    row.name = GSI_UI:CreateText(row, "BODY", "", "LEFT")
    row.name:SetPoint("LEFT", row.iconFrame, "RIGHT", 6, 0)
    row.name:SetPoint("RIGHT", row.score, "LEFT", -4, 0)
    row.name:SetWordWrap(false)

    row:SetScript("OnEnter", function(selfRow)
        selfRow.hover:Show()
        local candidate = selfRow.candidate
        if candidate and candidate.link then
            ShowItemTooltip(selfRow, true, function()
                GameTooltip:SetHyperlink(candidate.link)
            end)
        end
    end)
    row:SetScript("OnLeave", function(selfRow)
        selfRow.hover:Hide()
        GameTooltip:Hide()
    end)
    row:SetScript("OnClick", function(selfRow)
        local candidate = selfRow.candidate
        local slotID = view.pickedSlot
        if not candidate or not slotID then return end
        if IsBindConfirmPopupOpen() then
            WarnBindPopup()
            return
        end
        local upgrade = {
            itemLink = candidate.link,
            slotID = slotID,
            bag = candidate.bag,
            slot = candidate.slot,
        }
        if GSI_UI:EquipUpgradeItem(upgrade, slotID) then
            panel:Hide()
            view.pickedSlot = nil
            AfterSingleEquip()
        end
    end)
    return row
end

local function UpdateBagDropdown(view)
    local panel = view.bagDropdown
    local slotID = view.pickedSlot
    if not panel or not panel:IsShown() or not slotID then return end

    panel.title:SetText(SlotName(slotID) .. " - " .. L["Available bag items"])
    if GSI_UI.isOptimizing or not GSI_UI.lastScanned or GSI_UI.scanStale then
        panel.message:SetText(L["Loading bag items..."])
        panel.message:Show()
        panel.scroll:Hide()
        return
    end

    local candidatesBySlot = GSI_OptimizationEngine and GSI_OptimizationEngine.lastBagCandidatesBySlot
    local candidates = candidatesBySlot and candidatesBySlot[slotID] or {}
    local bagCandidates = {}
    for _, candidate in ipairs(candidates) do
        if candidate.link and candidate.bag ~= nil and not IsBankBag(candidate.bag) then
            bagCandidates[#bagCandidates + 1] = candidate
        end
    end

    if #bagCandidates == 0 then
        panel.message:SetText(L["No items available for this slot in your bags."])
        panel.message:Show()
        panel.scroll:Hide()
        return
    end

    panel.message:Hide()
    panel.scroll:Show()
    panel.content:SetHeight(#bagCandidates * 28)
    panel.scroll:SetVerticalScroll(0)
    for i, candidate in ipairs(bagCandidates) do
        local row = panel.rows[i]
        if not row then
            row = CreateBagDropdownRow(view, panel, i)
            panel.rows[i] = row
        end
        local name, _, quality = GetItemInfo(candidate.link)
        if not name then name = candidate.link:match("%[(.-)%]") or candidate.link end
        row.candidate = candidate
        row.icon:SetTexture(GetItemIcon(candidate.link))
        SetBorderQuality(row.iconFrame, quality)
        row.name:SetText(name)
        local qualityColor = quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
        if qualityColor then
            row.name:SetTextColor(qualityColor.r, qualityColor.g, qualityColor.b)
        else
            local linkColor = candidate.link:match("|c(%x+)")
            if linkColor and #linkColor >= 6 then
                linkColor = linkColor:sub(-6)
                row.name:SetTextColor(
                    tonumber(linkColor:sub(1, 2), 16) / 255,
                    tonumber(linkColor:sub(3, 4), 16) / 255,
                    tonumber(linkColor:sub(5, 6), 16) / 255
                )
            else
                row.name:SetTextColor(1, 1, 1)
            end
        end
        row.score:SetText(string.format("%.1f", candidate.score or 0))
        row:Show()
    end
    for i = #bagCandidates + 1, #panel.rows do
        panel.rows[i].candidate = nil
        panel.rows[i]:Hide()
    end
end

ToggleBagDropdown = function(view, slotID)
    local panel = view.bagDropdown
    if not panel then return end
    if panel:IsShown() and view.pickedSlot == slotID then
        panel:Hide()
        view.pickedSlot = nil
        return
    end

    view.pickedSlot = slotID
    panel.mouseWasDown = IsMouseButtonDown("LeftButton") or IsMouseButtonDown("RightButton")
    local slotButton = view.slots and view.slots[slotID]
    if slotButton then
        panel:ClearAllPoints()
        if slotButton.slotSide == "LEFT" then
            panel:SetPoint("TOPLEFT", slotButton, "TOPRIGHT", 8, 0)
        elseif slotButton.slotSide == "RIGHT" then
            panel:SetPoint("TOPRIGHT", slotButton, "TOPLEFT", -8, 0)
        else
            panel:SetPoint("BOTTOMLEFT", slotButton, "TOPLEFT", 0, 8)
        end
    elseif view.rowsBySlot and view.rowsBySlot[slotID] then
        panel:ClearAllPoints()
        panel:SetPoint("CENTER", view, "CENTER")
    end
    panel:Show()
    UpdateBagDropdown(view)
    if (not GSI_UI.lastScanned or GSI_UI.scanStale) and not GSI_UI.isOptimizing then
        GSI_UI:RunOptimization()
    end
end

local function UpdateDoll(view, state)
    local T = GSI_UI.THEME

    for slotID = 1, 19 do
        local btn = view.slots[slotID]
        if btn then
            local link = WornLink(state.setup, slotID)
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
                    btn.wornScore = ScoreText(link, slotID)
                    btn.scoreText:SetText(btn.wornScore)
                end
            elseif slotID == 17 and state.isTwoHanded then
                -- The two-hander holds both hands: the off hand shows it faded, as the character window does
                btn.emptyNote = L["|cff666e80(2H Equipped)|r"]
                btn.icon:SetTexture(GetItemIcon(state.mainHand) or btn.emptyTexture)
                btn.icon:SetVertexColor(0.45, 0.45, 0.5, 0.6)
                ClearBorderQuality(btn.iconFrame)
                if btn.iconFrame.SetBorderColor then btn.iconFrame:SetBorderColor(0.2, 0.2, 0.2, 0.5) end
            else
                btn.icon:SetTexture(btn.emptyTexture)
                btn.icon:SetVertexColor(0.52, 0.55, 0.62, 0.85)
                ClearBorderQuality(btn.iconFrame)
                if btn.iconFrame.SetBorderColor then btn.iconFrame:SetBorderColor(0.2, 0.2, 0.2, 0.5) end
            end

            local up = (not LOOK_ONLY[slotID]) and state.upgrades[slotID] or nil
            if up and not up.itemLink then up = nil end
            btn.upgrade = up
            local isLocked = IsSlotLocked(slotID, up)
            if btn.lockButton then UpdateLockIcon(btn.lockButton, slotID) end
            if btn.upgradeButton then
                btn.upgradeRow.upgrade = up
                if up then
                    btn.upgradeIcon:SetTexture(GetItemIcon(up.itemLink))
                    SetBorderQuality(btn.upgradeButton, select(3, GetItemInfo(up.itemLink)))
                    if isLocked and not up.isPinnedTarget then btn.upgradeButton:Disable() else btn.upgradeButton:Enable() end
                    btn.upgradeButton:Show()
                else
                    btn.upgradeIcon:SetTexture(nil)
                    btn.upgradeButton:Enable()
                    btn.upgradeButton:Hide()
                end
            end
            if up then
                local mark = isLocked and T.warning or T.success
                btn.gainText:SetText(string.format("%+.1f", up.delta or 0))
                btn.gainText:SetTextColor(mark[1], mark[2], mark[3], 1)
            else
                btn.gainText:SetText("")
            end
        end
    end

    if UpdateRadar then UpdateRadar(view) end
    UpdateBagDropdown(view)
end

-- ----------------------------------------------------------------------------
-- As a list
-- A row per slot, in the character window's order: what is worn and its
-- score, the better item from the bags or the open bank with what it adds, its
-- Equip button and a three-state lock button. Shirt and tabard have no row.
-- ----------------------------------------------------------------------------

local LIST_SLOTS = { 1, 2, 3, 15, 5, 9, 10, 6, 7, 8, 11, 12, 13, 14, 16, 17, 18 }

-- Columns of a row, left to right (the row spans the tab less ROW_X on each side, 716 in the
-- smallest window; the better item takes what a wider window adds):
-- slot name | worn item | its score | better item from the bags | its gain | Equip | lock
local ROW_X, ROW_HEIGHT = 16, 28
local ROWS_TOP = 102
local X_WORN, W_WORN = 84, 220
local W_SCORE = 42
local X_UPGRADE = X_WORN + W_WORN + 4 + W_SCORE + 14

-- An item cell: icon with a quality border and the item's name; shows the item's tooltip
local function CreateItemCell(row, showTooltip, view, slotID)
    local T = GSI_UI.THEME
    local cell = CreateFrame("Button", nil, row)
    cell:SetHeight(ROW_HEIGHT - 2)

    cell.iconFrame = CreateFrame("Frame", nil, cell)
    cell.iconFrame:SetSize(22, 22)
    cell.iconFrame:SetPoint("LEFT", 0, 0)
    GSI_UI:ApplyMicroBorder(cell.iconFrame, T.borderSpecular)

    cell.icon = cell.iconFrame:CreateTexture(nil, "ARTWORK")
    cell.icon:SetAllPoints()
    cell.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    cell.text = GSI_UI:CreateText(cell, "CARD_TITLE", "", "LEFT")
    cell.text:SetPoint("LEFT", cell.iconFrame, "RIGHT", 6, 0)
    cell.text:SetPoint("RIGHT", cell, "RIGHT", 0, 0)
    cell.text:SetWordWrap(false)

    cell:SetScript("OnEnter", function(selfCell)
        row.hoverBg:Show()
        GameTooltip:SetOwner(selfCell, "ANCHOR_RIGHT")
        if showTooltip(GameTooltip) then
            GameTooltip:Show()
        else
            GameTooltip:Hide()
        end
    end)
    cell:SetScript("OnLeave", function()
        row.hoverBg:Hide()
        GameTooltip:Hide()
    end)
    cell:SetScript("OnMouseDown", function()
        local panel = view.bagDropdown
        if panel then
            panel.slotClickPending = true
        end
    end)
    cell:SetScript("OnClick", function()
        local panel = view.bagDropdown
        if panel then
            panel.slotClickPending = nil
            panel.outsideClickPending = nil
        end
        if ToggleBagDropdown then ToggleBagDropdown(view, slotID) end
    end)
    return cell
end

local function SetCellItem(cell, texture, quality, text)
    cell.icon:SetTexture(texture)
    cell.icon:SetVertexColor(1, 1, 1, 1)
    SetBorderQuality(cell.iconFrame, quality)
    cell.text:SetText(text or "")
end

local function CreateRow(view, index, slotID)
    local T = GSI_UI.THEME

    local row = CreateFrame("Frame", nil, view)
    local top = -(ROWS_TOP + (index - 1) * ROW_HEIGHT)
    row:SetPoint("TOPLEFT", view, "TOPLEFT", ROW_X, top)
    row:SetPoint("TOPRIGHT", view, "TOPRIGHT", -ROW_X, top)
    row:SetHeight(ROW_HEIGHT)
    row.slotID = slotID
    row.emptyTexture = EmptySlotTexture(SLOT_TOKENS[slotID])

    -- A row with something better in the bags is tinted and marked on its left edge
    row.tint = row:CreateTexture(nil, "BACKGROUND", nil, 0)
    row.tint:SetAllPoints()
    row.tint:SetColorTexture(T.success[1], T.success[2], T.success[3], 0.07)
    row.tint:Hide()

    row.hoverBg = row:CreateTexture(nil, "BACKGROUND", nil, 1)
    row.hoverBg:SetAllPoints()
    row.hoverBg:SetColorTexture(1, 1, 1, 0.06)
    row.hoverBg:Hide()

    row.bar = row:CreateTexture(nil, "ARTWORK")
    row.bar:SetSize(GSI_UI:PP(3), ROW_HEIGHT - 6)
    row.bar:SetPoint("LEFT", 0, 0)
    row.bar:SetColorTexture(unpack(T.success))
    row.bar:Hide()

    local div = row:CreateTexture(nil, "ARTWORK")
    div:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
    div:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 0)
    div:SetHeight(GSI_UI:PP(1))
    div:SetColorTexture(1, 1, 1, 0.07)

    row.slotText = GSI_UI:CreateText(row, "BODY", SlotName(slotID), "LEFT")
    row.slotText:SetPoint("LEFT", 8, 0)
    row.slotText:SetWidth(X_WORN - 12)
    row.slotText:SetWordWrap(false)
    row.slotText:SetTextColor(unpack(T.textSecondary))

    row.worn = CreateItemCell(row, function(tip)
        if not row.wornLink then return false end
        local ok = pcall(tip.SetInventoryItem, tip, "player", slotID)
        if not ok then tip:SetHyperlink(row.wornLink) end
        return true
    end, view, slotID)
    row.worn:SetPoint("LEFT", row, "LEFT", X_WORN, 0)
    row.worn:SetWidth(W_WORN)

    row.scoreText = GSI_UI:CreateText(row, "MONO_NUM", "", "RIGHT")
    row.scoreText:SetPoint("LEFT", row.worn, "RIGHT", 4, 0)
    row.scoreText:SetWidth(W_SCORE)
    row.scoreText:SetWordWrap(false)
    row.scoreText:SetTextColor(unpack(T.textPrimary))

    row.lock = CreateSlotLockButton(row, view, slotID)
    row.lock:SetPoint("RIGHT", row, "RIGHT", -6, 0)

    row.equipBtn = CreateEquipButton(row)
    row.equipBtn:SetPoint("RIGHT", row.lock, "LEFT", -12, 0)
    row.equipBtn:Hide()

    row.gainText = GSI_UI:CreateText(row, "MONO_NUM", "", "RIGHT")
    row.gainText:SetPoint("RIGHT", row.equipBtn, "LEFT", -8, 0)
    row.gainText:SetWidth(46)
    row.gainText:SetWordWrap(false)

    row.up = CreateItemCell(row, function(tip)
        if not (row.upgrade and row.upgrade.itemLink) then return false end
        tip:SetHyperlink(row.upgrade.itemLink)
        return true
    end, view, slotID)
    row.up:SetPoint("LEFT", row, "LEFT", X_UPGRADE, 0)
    row.up:SetPoint("RIGHT", row.gainText, "LEFT", -6, 0)
    row.up:Hide()

    return row
end

local function DrawRows(view)
    local T = GSI_UI.THEME

    local saveSetBtn = CreateSaveSetButton(view)
    saveSetBtn:SetSize(140, 24)
    saveSetBtn:SetPoint("TOPRIGHT", -16, -12)

    view.rescanBtn = CreateRescanButton(view)
    view.rescanBtn:SetSize(140, 24)
    view.rescanBtn:SetPoint("RIGHT", saveSetBtn, "LEFT", -8, 0)

    -- What the scan found, in one line, and the button that puts all of it on
    local strip = CreateFrame("Frame", nil, view)
    strip:SetPoint("TOPLEFT", 16, -46)
    strip:SetPoint("TOPRIGHT", -16, -46)
    strip:SetHeight(30)

    local stripLine = strip:CreateTexture(nil, "ARTWORK")
    stripLine:SetPoint("BOTTOMLEFT", strip, "BOTTOMLEFT", 0, 0)
    stripLine:SetPoint("BOTTOMRIGHT", strip, "BOTTOMRIGHT", 0, 0)
    stripLine:SetHeight(GSI_UI:PP(1))
    stripLine:SetColorTexture(1, 1, 1, 0.08)

    local stripGlow = strip:CreateTexture(nil, "OVERLAY")
    stripGlow:SetPoint("BOTTOMLEFT", strip, "BOTTOMLEFT", 0, 0)
    stripGlow:SetSize(180, GSI_UI:PP(1))
    stripGlow:SetTexture("Interface\\Buttons\\WHITE8x8")
    local cr, cg, cb = GSI_UI:GetClassColor()
    GSI_UI:SetGradient(stripGlow, "HORIZONTAL", cr, cg, cb, 0.55, cr, cg, cb, 0.0)

    view.equipAllBtn = CreateEquipAllButton(strip, view)
    view.equipAllBtn:SetSize(120, 24)
    view.equipAllBtn:SetPoint("RIGHT", 0, 2)

    local status = GSI_UI:CreateText(strip, "CARD_TITLE", L["Checking your bags..."], "LEFT")
    status:SetPoint("LEFT", 2, 2)
    status:SetPoint("RIGHT", view.equipAllBtn, "LEFT", -10, 0)
    status:SetWordWrap(false)
    view.statusText = status

    -- Column headings
    local function Heading(text, justify)
        local fs = GSI_UI:CreateText(view, "SMALL", text, justify)
        fs:SetTextColor(unpack(T.textMuted))
        fs:SetWordWrap(false)
        return fs
    end
    Heading(L["Slot"], "LEFT"):SetPoint("TOPLEFT", ROW_X + 8, -86)
    Heading(L["Worn"], "LEFT"):SetPoint("TOPLEFT", ROW_X + X_WORN, -86)
    Heading(L["Score"], "RIGHT"):SetPoint("TOPRIGHT", view, "TOPLEFT", ROW_X + X_WORN + W_WORN + 4 + W_SCORE, -86)
    Heading(L["Better in your bags"], "LEFT"):SetPoint("TOPLEFT", ROW_X + X_UPGRADE, -86)
    Heading(L["Lock"], "RIGHT"):SetPoint("TOPRIGHT", view, "TOPRIGHT", -ROW_X - 2, -86)

    view.rows = {}
    view.rowsBySlot = {}
    for i, slotID in ipairs(LIST_SLOTS) do
        view.rows[i] = CreateRow(view, i, slotID)
        view.rowsBySlot[slotID] = view.rows[i]
    end
    CreateBagDropdown(view)
end

local function UpdateRows(view, state)
    local T = GSI_UI.THEME
    for _, row in ipairs(view.rows) do
        local slotID = row.slotID
        local link = WornLink(state.setup, slotID)

        row.wornLink = link
        row:SetAlpha(1.0)
        if link then
            local _, _, quality, _, _, _, _, _, _, texture = GetItemInfo(link)
            SetCellItem(row.worn, texture or GetItemIcon(link) or row.emptyTexture, quality, ItemText(link, slotID))
            row.scoreText:SetText(ScoreText(link, slotID))
        else
            row.worn.icon:SetTexture(row.emptyTexture)
            row.worn.icon:SetVertexColor(0.52, 0.55, 0.62, 0.85)
            ClearBorderQuality(row.worn.iconFrame)
            if row.worn.iconFrame.SetBorderColor then row.worn.iconFrame:SetBorderColor(0.2, 0.2, 0.2, 0.5) end
            row.scoreText:SetText("")
            if slotID == 17 and state.isTwoHanded then
                row.worn.text:SetText(L["|cff666e80(2H Equipped)|r"])
                row:SetAlpha(0.5)
            else
                row.worn.text:SetText(L["|cff555562Empty|r"])
            end
        end

        local up = state.upgrades[slotID]
        if up and not up.itemLink then up = nil end
        local isLocked = IsSlotLocked(slotID, up)
        row.upgrade = up
        UpdateLockIcon(row.lock, slotID)

        if up then
            SetCellItem(row.up, GetItemIcon(up.itemLink), select(3, GetItemInfo(up.itemLink)), UpgradeText(up))
            local mark = isLocked and T.warning or T.success
            row.gainText:SetText(string.format("%+.1f", up.delta or 0))
            row.gainText:SetTextColor(mark[1], mark[2], mark[3], 1)
            row.bar:SetColorTexture(mark[1], mark[2], mark[3], 1)
            row.tint:SetColorTexture(mark[1], mark[2], mark[3], 0.07)
            if isLocked then
                row.equipBtn:Disable()
                row.equipBtn:SetText(L["Locked"])
            else
                row.equipBtn:Enable()
                row.equipBtn:SetText(L["Equip"])
            end
            row.up:Show()
            row.gainText:Show()
            row.equipBtn:Show()
            row.bar:Show()
            row.tint:Show()
        else
            row.up:Hide()
            row.gainText:Hide()
            row.equipBtn:Hide()
            row.bar:Hide()
            row.tint:Hide()
        end
    end
end

-- ----------------------------------------------------------------------------
-- The layout in use
-- ----------------------------------------------------------------------------

-- "doll" (as the character window, the default) or "list"
function GSI_UI:GetGearLayout()
    return (GearSetImproverDB and GearSetImproverDB.gearLayout == "list") and "list" or "doll"
end

-- Saved at once; the tab, on screen, changes at once too, and otherwise when it is next shown
function GSI_UI:SetGearLayout(layout)
    if not GearSetImproverDB then GearSetImproverDB = {} end
    GearSetImproverDB.gearLayout = (layout == "list") and "list" or nil
    local gear = GSI_UI.gearFrame
    if gear and gear:IsShown() then GSI_UI:UpdateGear(gear) end
end

-- The saved layout, built the first time it is needed, is shown and the other hidden
local function ShowLayout(tab)
    local layout = GSI_UI:GetGearLayout()
    local view = tab.views[layout]
    if not view then
        view = CreateFrame("Frame", nil, tab)
        view:SetAllPoints()
        view.tab = tab
        tab.views[layout] = view
        if layout == "list" then DrawRows(view) else DrawDoll(view) end
        -- Built while a scan runs: its button says so, as the other layout's does
        if GSI_UI.isOptimizing and view.rescanBtn then
            view.rescanBtn:Disable()
            view.rescanBtn:SetText(L["Checking..."])
        end
    end
    for id, other in pairs(tab.views) do
        if id ~= layout then other:Hide() end
    end
    view:Show()
    return view, layout
end

function GSI_UI:DrawGear(parent)
    GSI_UI.gearFrame = parent
    parent.views = {}

    local title = self:CreateText(parent, "TITLE", L["Gear"], "LEFT")
    title:SetPoint("TOPLEFT", 16, -18)
    parent.gearTitle = title
end

function GSI_UI:UpdateGear(parent)
    if not parent or not parent.views then return end
    local view, layout = ShowLayout(parent)

    pcall(function() GSI_UI:UpdateTitleScore() end)

    local setup = {}
    pcall(function() setup = GSI_OptimizationEngine:GetCurrentSetup() or {} end)

    -- A stale result was scored with other weights: no upgrades show until the rescan
    local upgrades = (GSI_UI.lastScanned and not GSI_UI.scanStale and GSI_UI.lastUpgrades) or {}
    local sorted = {}
    for sID, up in pairs(upgrades) do
        local slotID = tonumber(sID)
        if slotID and up and up.itemLink and SLOT_TOKENS[slotID] and not LOOK_ONLY[slotID] then
            sorted[#sorted + 1] = { slotID = slotID, up = up }
        end
    end
    table.sort(sorted, function(a, b)
        if (a.up.delta or 0) ~= (b.up.delta or 0) then return (a.up.delta or 0) > (b.up.delta or 0) end
        return a.slotID < b.slotID
    end)
    UpdateStatus(view, #sorted)

    local mainHand = WornLink(setup, 16)
    local isTwoHanded = false
    if mainHand then
        local equipLoc = select(9, GetItemInfo(mainHand))
        if not equipLoc or equipLoc == "" then
            equipLoc = select(4, GetItemInfoInstant(mainHand))
        end
        isTwoHanded = (equipLoc == "INVTYPE_2HWEAPON")
    end

    local state = { setup = setup, upgrades = upgrades, sorted = sorted, mainHand = mainHand, isTwoHanded = isTwoHanded }
    if layout == "list" then
        UpdateRows(view, state)
    else
        UpdateDoll(view, state)
    end
end
