-- ============================================================
-- GearSetImprover -- UI_SharedSettings.lua (WoW Forever)
-- GSI's page in the settings window several addons share (/daddons,
-- Libs/LibDanpielUI): the switches players change most, and a button to
-- the Settings tab, which has every setting. Both save the same values.
-- ============================================================

GSI_UI = GSI_UI or {}

local _, ns = ...
local L = GSI_L

local function Flag(key, default)
    return function()
        local v = GearSetImproverDB and GearSetImproverDB[key]
        if v == nil then return default end
        return v == true
    end
end

-- Saves a switch under GearSetImproverDB[key]; `after` runs once the new value is saved
local function Save(key, after)
    return function(v)
        GearSetImproverDB = GearSetImproverDB or {}
        GearSetImproverDB[key] = v
        if after then after(v) end
    end
end

-- Each section: its name, then its switches as { label, get, set }
local function Sections()
    return {
        { L["General"],
            { L["Enable GearSetImprover"], Flag("enabled", true), Save("enabled", function()
                pcall(GSI_TooltipHook.RefreshShownTooltips, GSI_TooltipHook)
            end) },
            { L["Show the minimap button"], Flag("showMinimap", true), Save("showMinimap", function(v)
                GSI_MinimapButton:Toggle(v)
            end) },
            { L["Silent mode (no chat output)"], Flag("disableChatOutput", false), Save("disableChatOutput") },
            { L["Save Equipment Sets when GSI equips gear"], Flag("autoSaveEquipmentSet", true), Save("autoSaveEquipmentSet") },
            { L["Detect the spec from your talents"],
                function() return GSI_StatWeights:IsSpecAuto() end,
                function(v) GSI_StatWeights:SetSpecAuto(v) end },
        },
        { L["SCORING"],
            { L["Ignore item level requirements"], Flag("ignoreLevelRequirement", false),
                function(v) GSI_OptimizationEngine:SetIgnoreLevelRequirement(v) end },
            { L["Also suggest lighter armor, such as leather for a warrior"], Flag("allowLowerArmor", true),
                function(v) GSI_OptimizationEngine:SetAllowLowerArmor(v) end },
        },
        { L["Upgrade Toasts"],
            { L["Show upgrade toasts"], Flag("enableUpgradeToast", true), Save("enableUpgradeToast") },
        },
        { L["Clean-up"],
            { L["Sell window at the merchant"], Flag("merchantOverlayEnabled", true),
                function(v) GSI_UI:SetMerchantOverlayEnabled(v) end },
            { L["Warn when disenchant value is lower"], Flag("deValueWarning", true),
                function(v) GSI_UI:SetDEValueWarning(v) end },
        },
    }
end

-- The window shows the page: built at the first visit; a switch reads its value whenever it is shown
local function ShowPage(host)
    if host.built then return end
    host.built = true
    local window = ns.DanpielUI
    local y = 0
    for _, section in ipairs(Sections()) do
        local title = window:Section(host, section[1])
        title:SetPoint("TOPLEFT", 0, -y)
        title:SetPoint("TOPRIGHT", 0, -y)
        y = y + 36
        for i = 2, #section do
            local def = section[i]
            local switch = window:Switch(host, def[1], def[2], def[3])
            switch:SetPoint("TOPLEFT", 0, -y)
            switch:SetPoint("TOPRIGHT", 0, -y)
            switch:SetStripe(i)
            y = y + 34
        end
        y = y + 8
    end
    local all = window:Button(host, L["Open Settings"], 220, function()
        window.frame:Hide()
        GSI_UI:OpenSettings()
    end)
    all:SetPoint("TOPLEFT", 0, -y - 6)
end

-- Called at login (GearSetImprover.lua)
function GSI_UI:RegisterSharedSettings()
    if ns.DanpielUI then
        ns.DanpielUI:Register("GearSetImprover", "GearSetImprover", ShowPage)
    end
end
