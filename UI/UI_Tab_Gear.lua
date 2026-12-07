-- ============================================================================
-- GearSetImprover: the Gear tab
-- What the character wears, slot by slot, and next to each worn item the better
-- one from the bags (or the open bank) with the button that puts it on. Also
-- the bag scan the whole window shares: when it runs, when its result is stale,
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
-- ----------------------------------------------------------------------------

-- The rows, in the order of the character window
local SLOTS = {
    { id = 1,  token = "HeadSlot" },
    { id = 2,  token = "NeckSlot" },
    { id = 3,  token = "ShoulderSlot" },
    { id = 15, token = "BackSlot" },
    { id = 5,  token = "ChestSlot" },
    { id = 9,  token = "WristSlot" },
    { id = 10, token = "HandsSlot" },
    { id = 6,  token = "WaistSlot" },
    { id = 7,  token = "LegsSlot" },
    { id = 8,  token = "FeetSlot" },
    { id = 11, token = "Finger0Slot" },
    { id = 12, token = "Finger1Slot" },
    { id = 13, token = "Trinket0Slot" },
    { id = 14, token = "Trinket1Slot" },
    { id = 16, token = "MainHandSlot" },
    { id = 17, token = "SecondaryHandSlot" },
    { id = 18, token = "RangedSlot" },
}

-- Columns of a row, left to right (the row is ROW_WIDTH wide):
-- slot name | worn item | its score | better item from the bags | its gain | Equip | lock
local ROW_WIDTH, ROW_HEIGHT = 716, 28
local ROWS_TOP = 102
local X_WORN, W_WORN = 84, 220
local W_SCORE = 42
local X_UPGRADE = X_WORN + W_WORN + 4 + W_SCORE + 14

local function EmptySlotTexture(token)
    if type(GetInventorySlotInfo) == "function" then
        local ok, _, tex = pcall(GetInventorySlotInfo, token)
        if ok and tex and tex ~= "" then return tex end
    end
    return "Interface\\PaperDoll\\UI-Backpack-EmptySlot"
end

-- An item cell: icon with a quality border and the item's name; shows the item's tooltip
local function CreateItemCell(row, showTooltip)
    local T = GSI_UI.THEME
    local cell = CreateFrame("Frame", nil, row)
    cell:SetHeight(ROW_HEIGHT - 2)
    cell:EnableMouse(true)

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
    return cell
end

local function SetCellItem(cell, link, texture, quality, text)
    local T = GSI_UI.THEME
    cell.icon:SetTexture(texture)
    cell.icon:SetVertexColor(1, 1, 1, 1)
    local q = T.quality[quality or 1] or T.borderSpecular
    if cell.iconFrame.SetBorderColor then cell.iconFrame:SetBorderColor(q[1], q[2], q[3], 1.0) end
    cell.text:SetText(text or link or "")
end

local function CreateRow(parent, index, def)
    local T = GSI_UI.THEME
    local slotID = def.id

    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(ROW_WIDTH, ROW_HEIGHT)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", 16, -(ROWS_TOP + (index - 1) * ROW_HEIGHT))
    row.slotID = slotID
    row.emptyTexture = EmptySlotTexture(def.token)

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

    local slotName = (GSI_ClassicData and GSI_ClassicData.SlotNames and GSI_ClassicData.SlotNames[slotID]) or ("Slot " .. slotID)
    row.slotText = GSI_UI:CreateText(row, "BODY", L[slotName], "LEFT")
    row.slotText:SetPoint("LEFT", 8, 0)
    row.slotText:SetWidth(X_WORN - 12)
    row.slotText:SetWordWrap(false)
    row.slotText:SetTextColor(unpack(T.textSecondary))

    row.worn = CreateItemCell(row, function(tip)
        if not row.wornLink then return false end
        local ok = pcall(tip.SetInventoryItem, tip, "player", slotID)
        if not ok then tip:SetHyperlink(row.wornLink) end
        return true
    end)
    row.worn:SetPoint("LEFT", row, "LEFT", X_WORN, 0)
    row.worn:SetWidth(W_WORN)

    row.scoreText = GSI_UI:CreateText(row, "MONO_NUM", "", "RIGHT")
    row.scoreText:SetPoint("LEFT", row.worn, "RIGHT", 4, 0)
    row.scoreText:SetWidth(W_SCORE)
    row.scoreText:SetWordWrap(false)
    row.scoreText:SetTextColor(unpack(T.textPrimary))

    -- Lock: "Equip All" and the macros leave a locked slot alone
    row.lock = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
    row.lock:SetSize(20, 20)
    row.lock:SetPoint("RIGHT", row, "RIGHT", -6, 0)
    GSI_UI:SkinCheckbox(row.lock)
    row.lock:SetScript("OnClick", function(selfCheck)
        GearSetImproverDB.lockedGearSlots = GearSetImproverDB.lockedGearSlots or {}
        local nowLocked = selfCheck:GetChecked() and true or false
        GearSetImproverDB.lockedGearSlots[slotID] = nowLocked or nil
        if nowLocked then
            print(string.format(L["|cffffcc00[GearSetImprover]|r Slot |cff00ff00%s|r locked (will not be replaced during optimization)."], L[slotName]))
        else
            print(string.format(L["|cffffcc00[GearSetImprover]|r Slot |cff00ff00%s|r unlocked."], L[slotName]))
        end
        GSI_UI:RunOptimization()
        GSI_UI:UpdateGear(parent)
    end)
    row.lock:SetScript("OnEnter", function(selfCheck)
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
    row.lock:SetScript("OnLeave", function() GameTooltip:Hide() end)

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
    end)
    row.up:SetPoint("LEFT", row, "LEFT", X_UPGRADE, 0)
    row.up:SetPoint("RIGHT", row.gainText, "LEFT", -6, 0)
    row.up:Hide()

    return row
end

function GSI_UI:DrawGear(parent)
    local T = self.THEME
    GSI_UI.gearFrame = parent

    local title = self:CreateText(parent, "TITLE", L["Gear"], "LEFT")
    title:SetPoint("TOPLEFT", 16, -18)

    local saveSetBtn = CreateFrame("Button", nil, parent, BACKDROP_TEMPLATE)
    saveSetBtn:SetSize(140, 24)
    saveSetBtn:SetPoint("TOPRIGHT", -16, -12)
    saveSetBtn:SetText(L["Save as set"])
    self:SkinButton(saveSetBtn, nil, "SECONDARY")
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

    local rescanBtn = CreateFrame("Button", nil, parent, BACKDROP_TEMPLATE)
    rescanBtn:SetSize(140, 24)
    rescanBtn:SetPoint("RIGHT", saveSetBtn, "LEFT", -8, 0)
    rescanBtn:SetText(L["Check again"])
    self:SkinButton(rescanBtn, nil, "SECONDARY")
    rescanBtn:SetScript("OnClick", function()
        ClickSound()
        GSI_UI._scanRequestedByUser = true
        GSI_UI:RunOptimization()
    end)
    parent.rescanBtn = rescanBtn

    -- What the scan found, in one line, and the button that puts all of it on
    local strip = CreateFrame("Frame", nil, parent)
    strip:SetPoint("TOPLEFT", 16, -46)
    strip:SetPoint("TOPRIGHT", -16, -46)
    strip:SetHeight(30)

    local stripLine = strip:CreateTexture(nil, "ARTWORK")
    stripLine:SetPoint("BOTTOMLEFT", strip, "BOTTOMLEFT", 0, 0)
    stripLine:SetPoint("BOTTOMRIGHT", strip, "BOTTOMRIGHT", 0, 0)
    stripLine:SetHeight(self:PP(1))
    stripLine:SetColorTexture(1, 1, 1, 0.08)

    local stripGlow = strip:CreateTexture(nil, "OVERLAY")
    stripGlow:SetPoint("BOTTOMLEFT", strip, "BOTTOMLEFT", 0, 0)
    stripGlow:SetSize(180, self:PP(1))
    stripGlow:SetTexture("Interface\\Buttons\\WHITE8x8")
    local cr, cg, cb = self:GetClassColor()
    self:SetGradient(stripGlow, "HORIZONTAL", cr, cg, cb, 0.55, cr, cg, cb, 0.0)

    local equipAllBtn = CreateFrame("Button", nil, strip, BACKDROP_TEMPLATE)
    equipAllBtn:SetSize(120, 24)
    equipAllBtn:SetPoint("RIGHT", 0, 2)
    equipAllBtn:SetText(L["Equip All"])
    self:SkinButton(equipAllBtn, nil, "PRIMARY")
    equipAllBtn:SetScript("OnClick", function() EquipAllUpgrades(parent) end)
    equipAllBtn:Hide()
    parent.equipAllBtn = equipAllBtn

    local status = self:CreateText(strip, "CARD_TITLE", L["Checking your bags..."], "LEFT")
    status:SetPoint("LEFT", 2, 2)
    status:SetPoint("RIGHT", equipAllBtn, "LEFT", -10, 0)
    status:SetWordWrap(false)
    parent.statusText = status

    -- Column headings
    local function Heading(text, justify)
        local fs = self:CreateText(parent, "SMALL", text, justify)
        fs:SetTextColor(unpack(T.textMuted))
        fs:SetWordWrap(false)
        return fs
    end
    Heading(L["Slot"], "LEFT"):SetPoint("TOPLEFT", 16 + 8, -86)
    Heading(L["Worn"], "LEFT"):SetPoint("TOPLEFT", 16 + X_WORN, -86)
    local scoreHead = Heading(L["Score"], "RIGHT")
    scoreHead:SetPoint("TOPRIGHT", parent, "TOPLEFT", 16 + X_WORN + W_WORN + 4 + W_SCORE, -86)
    Heading(L["Better in your bags"], "LEFT"):SetPoint("TOPLEFT", 16 + X_UPGRADE, -86)
    Heading(L["Lock"], "RIGHT"):SetPoint("TOPRIGHT", parent, "TOPLEFT", 16 + ROW_WIDTH - 2, -86)

    parent.rows = {}
    for i, def in ipairs(SLOTS) do
        parent.rows[i] = CreateRow(parent, i, def)
    end
end

-- The line above the rows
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

function GSI_UI:UpdateGear(parent)
    if not parent or not parent.rows then return end
    local T = self.THEME

    pcall(function() GSI_UI:UpdateTitleScore() end)

    local setup = {}
    pcall(function() setup = GSI_OptimizationEngine:GetCurrentSetup() or {} end)

    -- A stale result was scored with other weights: the rows show no upgrades until the rescan
    local upgrades = (GSI_UI.lastScanned and not GSI_UI.scanStale and GSI_UI.lastUpgrades) or {}
    local count = 0
    for _ in pairs(upgrades) do count = count + 1 end
    UpdateStatus(parent, count)

    local mainHand = (setup[16] and setup[16].link) or (GetInventoryItemLink and GetInventoryItemLink("player", 16))
    local isTwoHanded = false
    if mainHand then
        local equipLoc = select(9, GetItemInfo(mainHand))
        if not equipLoc or equipLoc == "" then
            equipLoc = select(4, GetItemInfoInstant(mainHand))
        end
        isTwoHanded = (equipLoc == "INVTYPE_2HWEAPON")
    end

    for _, row in ipairs(parent.rows) do
        local slotID = row.slotID
        local link = (setup[slotID] and setup[slotID].link) or (GetInventoryItemLink and GetInventoryItemLink("player", slotID))

        row.wornLink = link
        row:SetAlpha(1.0)
        if link then
            local _, _, quality, _, _, _, _, _, _, texture = GetItemInfo(link)
            SetCellItem(row.worn, link, texture or GetItemIcon(link) or row.emptyTexture, quality,
                (GSI_UI.ResolveItemDisplayText and GSI_UI:ResolveItemDisplayText(link, slotID)) or link)
            local ok, score = pcall(function() return GSI_ItemScore:Calculate(link, nil, nil, nil, slotID) end)
            row.scoreText:SetText((ok and type(score) == "number") and string.format("%.1f", score) or "...")
        else
            row.worn.icon:SetTexture(row.emptyTexture)
            row.worn.icon:SetVertexColor(0.52, 0.55, 0.62, 0.85)
            if row.worn.iconFrame.SetBorderColor then row.worn.iconFrame:SetBorderColor(0.2, 0.2, 0.2, 0.5) end
            row.scoreText:SetText("")
            if slotID == 17 and isTwoHanded then
                row.worn.text:SetText(L["|cff666e80(2H Equipped)|r"])
                row:SetAlpha(0.5)
            else
                row.worn.text:SetText(L["|cff555562Empty|r"])
            end
        end

        local up = upgrades[slotID]
        if up and not up.itemLink then up = nil end
        local isLocked = IsSlotLocked(slotID, up)
        row.upgrade = up
        row.lock:SetChecked(isLocked)

        if up then
            local quality = select(3, GetItemInfo(up.itemLink))
            local text = (GSI_UI.ResolveItemDisplayText and GSI_UI:ResolveItemDisplayText(up.itemLink, nil, up.bag, up.slot)) or up.itemLink
            if IsBankBag(up.bag) then
                text = text .. " |cff888888(" .. L["Bank"] .. ")|r"
            end
            SetCellItem(row.up, up.itemLink, GetItemIcon(up.itemLink), quality, text)

            local mark = isLocked and T.warning or T.success
            row.gainText:SetText(string.format("+%.1f", up.delta or 0))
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
