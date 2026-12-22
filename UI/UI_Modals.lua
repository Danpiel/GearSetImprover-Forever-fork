-- ============================================================
-- GearSetImprover -- UI_Modals.lua (WoW Forever)
-- ============================================================

GSI_UI = GSI_UI or {}

local L = GSI_L

local GetItemInfo = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo or function() return nil end
local GetItemInfoInstant = (C_Item and C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant or function() return nil end
local BackdropTemplateMixin = _G.BackdropTemplateMixin
local BACKDROP_TEMPLATE = BackdropTemplateMixin and 'BackdropTemplate' or nil

local function SkinFrame(f, s, t) if GSI_UI.SkinFrame then return GSI_UI:SkinFrame(f, s, t) end end
local function SkinButton(b, r, p) if GSI_UI.SkinButton then return GSI_UI:SkinButton(b, r, p) end end
local function SkinSlider(s, bg, w, h) if GSI_UI.SkinSlider then return GSI_UI:SkinSlider(s, bg, w, h) end end
local function FormatWeight(v) return GSI_UI.FormatWeight and GSI_UI:FormatWeight(v) or tostring(v) end
local function FormatStatValue(k, v) return GSI_UI.FormatStatValue and GSI_UI:FormatStatValue(k, v) or tostring(v) end
local STAT_DISPLAY_NAMES = GSI_UI.STAT_DISPLAY_NAMES or {}

local function GetAddonVersion()
    local ver = nil
    if C_AddOns and C_AddOns.GetAddOnMetadata then
        ver = C_AddOns.GetAddOnMetadata("GearSetImprover", "Version")
    elseif GetAddOnMetadata then
        ver = GetAddOnMetadata("GearSetImprover", "Version")
    end
    return (ver and ver ~= "") and ver or "1.6.6"
end

-- CREDITS & ACKNOWLEDGMENTS MODAL
-- ---------------------------------------------------------------
function GSI_UI:OpenCreditsModal()
    if not self.creditsFrame then
        local f = CreateFrame("Frame", "GSI_CreditsFrame", UIParent, BACKDROP_TEMPLATE)
        f:SetSize(560, 485)
        f:SetPoint("CENTER")
        f:SetMovable(true)
        f:EnableMouse(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", f.StopMovingOrSizing)
        f:SetFrameStrata("FULLSCREEN_DIALOG")
        f:SetFrameLevel(500)
        SkinFrame(f, "dialog")
        if GSI_UI.AddSoftShadow then GSI_UI:AddSoftShadow(f, 14) end
        f:HookScript("OnShow", function(selfF)
            if GSI_UI.PopIn then GSI_UI:PopIn(selfF, { duration = 0.16, startScale = 0.96 }) end
        end)

        -- EllesmereUI Top Accent
        local topAccent = f:CreateTexture(nil, "OVERLAY")
        topAccent:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
        topAccent:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
        topAccent:SetHeight(2)
        local cr, cg, cb = GSI_UI:GetClassColor()
        if topAccent.SetColorTexture then
            topAccent:SetColorTexture(cr, cg, cb, 1)
        else
            topAccent:SetTexture("Interface\\Buttons\\WHITE8x8")
            topAccent:SetVertexColor(cr, cg, cb, 1)
        end

        local topClose = CreateFrame("Button", nil, f, BACKDROP_TEMPLATE)
        topClose:SetSize(24, 24)
        topClose:SetPoint("TOPRIGHT", -10, -10)
        topClose:SetText("X")
        SkinButton(topClose, "X", "SECONDARY")
        topClose:SetScript("OnClick", function() f:Hide() end)

        f.title = GSI_UI:CreateText(f, "TITLE", L["|cffffcc00GearSetImprover Forever (GSI)|r – Credits & Acknowledgments"])
        f.title:SetPoint("TOPLEFT", 16, -16)
        f.title:SetPoint("RIGHT", topClose, "LEFT", -8, 0)
        if f.title.SetWordWrap then f.title:SetWordWrap(false) end

        local sub = GSI_UI:CreateText(f, "SMALL", L["GearSetImprover Forever for WoW Forever"])
        sub:SetPoint("TOPLEFT", 16, -42)
        sub:SetPoint("RIGHT", f, "RIGHT", -16, 0)
        if sub.SetWordWrap then sub:SetWordWrap(false) end

        -- Section 1: Community Supporters
        local card1 = CreateFrame("Frame", nil, f)
        card1:SetHeight(140)
        card1:SetPoint("TOPLEFT", 16, -65)
        card1:SetPoint("RIGHT", f, "RIGHT", -16, 0)

        local div1 = card1:CreateTexture(nil, "ARTWORK")
        div1:SetPoint("BOTTOMLEFT", card1, "BOTTOMLEFT", 0, 0)
        div1:SetPoint("BOTTOMRIGHT", card1, "BOTTOMRIGHT", 0, 0)
        div1:SetHeight(1)
        div1:SetColorTexture(1, 1, 1, 0.08)

        local t1 = GSI_UI:CreateText(card1, "CARD_TITLE", L["|cffffcc00Community Supporters & Special Thanks|r"])
        t1:SetPoint("TOPLEFT", 4, -6)
        t1:SetPoint("RIGHT", card1, "RIGHT", -4, 0)
        if t1.SetWordWrap then t1:SetWordWrap(false) end

        local d1 = GSI_UI:CreateText(card1, "BODY", "")
        d1:SetPoint("TOPLEFT", 4, -28)
        d1:SetPoint("BOTTOMRIGHT", -4, 8)
        d1:SetJustifyH("LEFT")
        d1:SetJustifyV("TOP")
        if d1.SetWordWrap then d1:SetWordWrap(true) end
        d1:SetText(L["A huge thank you to everyone testing, submitting bug reports, and providing invaluable feedback!\n\nSpecial thanks to:\n• |cff00ff00stroke1611|r (|cff33ccffhttps://www.twitch.tv/stroke1611|r)\n• |cff00ff00followpawl|r (|cff33ccffhttps://www.twitch.tv/followpawl|r)\n• The entire WoW Forever community for your fantastic support!"])

        -- Section 2: Stat Theory
        local card2 = CreateFrame("Frame", nil, f)
        card2:SetHeight(105)
        card2:SetPoint("TOPLEFT", card1, "BOTTOMLEFT", 0, -10)
        card2:SetPoint("RIGHT", f, "RIGHT", -16, 0)

        local div2 = card2:CreateTexture(nil, "ARTWORK")
        div2:SetPoint("BOTTOMLEFT", card2, "BOTTOMLEFT", 0, 0)
        div2:SetPoint("BOTTOMRIGHT", card2, "BOTTOMRIGHT", 0, 0)
        div2:SetHeight(1)
        div2:SetColorTexture(1, 1, 1, 0.08)

        local t2 = GSI_UI:CreateText(card2, "CARD_TITLE", L["|cffffcc00Stat Theory & Calculations|r"])
        t2:SetPoint("TOPLEFT", 4, -6)
        t2:SetPoint("RIGHT", card2, "RIGHT", -4, 0)
        if t2.SetWordWrap then t2:SetWordWrap(false) end

        local d2 = GSI_UI:CreateText(card2, "BODY", "")
        d2:SetPoint("TOPLEFT", 4, -28)
        d2:SetPoint("BOTTOMRIGHT", -4, 8)
        d2:SetJustifyH("LEFT")
        d2:SetJustifyV("TOP")
        if d2.SetWordWrap then d2:SetWordWrap(true) end
        f.d2 = d2

        -- Section 3: Feedback
        local card3 = CreateFrame("Frame", nil, f)
        card3:SetHeight(105)
        card3:SetPoint("TOPLEFT", card2, "BOTTOMLEFT", 0, -10)
        card3:SetPoint("RIGHT", f, "RIGHT", -16, 0)

        local t3 = GSI_UI:CreateText(card3, "CARD_TITLE", L["|cffffcc00Feedback & Bug Reports|r"])
        t3:SetPoint("TOPLEFT", 4, -6)
        t3:SetPoint("RIGHT", card3, "RIGHT", -4, 0)
        if t3.SetWordWrap then t3:SetWordWrap(false) end

        local d3 = GSI_UI:CreateText(card3, "BODY", "")
        d3:SetPoint("TOPLEFT", 4, -28)
        d3:SetPoint("BOTTOMRIGHT", -4, 8)
        d3:SetJustifyH("LEFT")
        d3:SetJustifyV("TOP")
        if d3.SetWordWrap then d3:SetWordWrap(true) end
        f.d3 = d3

        local closeBtn = CreateFrame("Button", nil, f, BACKDROP_TEMPLATE)
        closeBtn:SetSize(100, 24)
        closeBtn:SetPoint("BOTTOMRIGHT", -16, 12)
        closeBtn:SetText(L["Close"])
        SkinButton(closeBtn)
        closeBtn:SetScript("OnClick", function() f:Hide() end)

        if self.RegisterModalForEscape then
            self:RegisterModalForEscape(f)
        end

        self.creditsFrame = f
    end

    local f = self.creditsFrame
    local ruleVer = (GSI_Config and (GSI_Config.Version_v2_2 or GSI_Config.Version)) or "2.2"
    local updatedDate = (GSI_Config and (GSI_Config.Stand_v2_2 or GSI_Config.Stand)) or L["Current Release"]
    local addonVer = GetAddonVersion()
    f.d2:SetText(string.format(
        L["Stat weights and evaluation rules are built for the official WoW Forever v%s patch specifications (Updated: |cffffcc00%s|r) across all 9 classes and 28 talent specializations.\n|cffaaaaaaSupports Single Target, AoE / Trash, Survival, and Threat / DPS optimization modes.|r"],
        tostring(ruleVer), tostring(updatedDate)
    ))
    f.d3:SetText(string.format(
        L["Have suggestions, found a bug, or want to contribute ideas?\nUse the Log Export button in settings or type |cffffcc00/gsi log|r to copy your logs and share your feedback with the development team.\n\nVersion: |cff00ff00%s (Official Release)|r"],
        tostring(addonVer)
    ))
    f:Show()
end

function GSI_UI:DrawCredits(parent)
    self:OpenCreditsModal()
end

-- ---------------------------------------------------------------
-- INTERACTIVE TUTORIAL
-- ---------------------------------------------------------------
function GSI_UI:OpenTutorial()
    if not self.tutorialFrame then
        local f = CreateFrame("Frame", "GSI_TutorialFrame", UIParent, BACKDROP_TEMPLATE)
        f:SetSize(540, 420)
        f:SetPoint("CENTER")
        f:SetMovable(true)
        f:EnableMouse(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", f.StopMovingOrSizing)
        f:SetFrameStrata("FULLSCREEN_DIALOG")
        f:SetFrameLevel(500)
        SkinFrame(f, "dialog")
        if GSI_UI.AddSoftShadow then GSI_UI:AddSoftShadow(f, 14) end
        f:HookScript("OnShow", function(selfF)
            if GSI_UI.PopIn then GSI_UI:PopIn(selfF, { duration = 0.16, startScale = 0.96 }) end
        end)

        -- EllesmereUI Top Accent
        local topAccent = f:CreateTexture(nil, "OVERLAY")
        topAccent:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
        topAccent:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
        topAccent:SetHeight(2)
        local cr, cg, cb = GSI_UI:GetClassColor()
        if topAccent.SetColorTexture then
            topAccent:SetColorTexture(cr, cg, cb, 1)
        else
            topAccent:SetTexture("Interface\\Buttons\\WHITE8x8")
            topAccent:SetVertexColor(cr, cg, cb, 1)
        end

        local closeBtn = CreateFrame("Button", nil, f, BACKDROP_TEMPLATE)
        closeBtn:SetSize(22, 22)
        closeBtn:SetPoint("TOPRIGHT", -8, -8)
        closeBtn:SetText("X")
        SkinButton(closeBtn, true)
        closeBtn:SetScript("OnClick", function()
            if GearSetImproverDB then GearSetImproverDB.tutorialSeen = true end
            f:Hide()
        end)

        f.title = GSI_UI:CreateText(f, "TITLE", L["|cffffcc00GearSetImprover Forever|r – Quick Guide"])
        f.title:SetPoint("TOPLEFT", 16, -16)
        f.title:SetPoint("RIGHT", closeBtn, "LEFT", -8, 0)
        if f.title.SetWordWrap then f.title:SetWordWrap(false) end

        f.stepTitle = GSI_UI:CreateText(f, "CARD_TITLE", "")
        f.stepTitle:SetPoint("TOPLEFT", 16, -46)
        f.stepTitle:SetPoint("RIGHT", f, "RIGHT", -16, 0)
        if f.stepTitle.SetWordWrap then f.stepTitle:SetWordWrap(false) end
        f.stepTitle:SetTextColor(0, 1, 0)

        f.content = GSI_UI:CreateText(f, "BODY", "")
        f.content:SetPoint("TOPLEFT", 16, -75)
        f.content:SetPoint("BOTTOMRIGHT", -16, 55)
        f.content:SetJustifyH("LEFT")
        f.content:SetJustifyV("TOP")
        if f.content.SetWordWrap then f.content:SetWordWrap(true) end

        local prevBtn = CreateFrame("Button", nil, f, BACKDROP_TEMPLATE)
        prevBtn:SetSize(90, 24)
        prevBtn:SetPoint("BOTTOMLEFT", 16, 14)
        prevBtn:SetText(L["< Back"])
        SkinButton(prevBtn)
        f.prevBtn = prevBtn

        local nextBtn = CreateFrame("Button", nil, f, BACKDROP_TEMPLATE)
        nextBtn:SetSize(130, 24)
        nextBtn:SetPoint("BOTTOMRIGHT", -16, 14)
        nextBtn:SetText(L["Next >"])
        SkinButton(nextBtn)
        f.nextBtn = nextBtn

        f.curStep = 1
        if self.RegisterModalForEscape then
            self:RegisterModalForEscape(f)
        end
        self.tutorialFrame = f
    end

    local f = self.tutorialFrame
    local steps = {
        -- One page per question the window answers, in the order of its tabs
        {
            title = L["1. Your spec and what you gear for"],
            text = L["GearSetImprover gives every item a score for your spec, with stat weights made for WoW Forever. A higher score is better.\n\n"] ..
                   L["At the top of the window choose your |cffffcc00spec|r and what you gear for: one target or many, and for a tank survival or threat.\n\n"] ..
                   L["Every number in the window follows that choice."],
        },
        {
            title = L["2. Gear: what you wear and what is better"],
            text = L["The |cffffcc00Gear|r tab shows what you wear the way the character window does. A green arrow marks a slot with something better in your bags or bank; the number under the slot's score is what it adds.\n\n"] ..
                   L["• Click a slot: the panel on the right shows what you wear there and what is better, with |cffffcc00Equip|r. |cffffcc00Equip All|r puts on everything that is better.\n"] ..
                   L["• Tick |cffffcc00Lock|r for a slot to keep what you wear there: the addon will not replace it.\n"] ..
                   L["• |cffffcc00Save as set|r stores what you wear as the equipment set of this spec."],
        },
        {
            title = L["3. Gear to get, and Clean-up"],
            text = L["|cffffcc00Gear to get|r shows, slot by slot, items better than yours and where they come from: drops, quests, vendors, crafting, reputation.\n\n"] ..
                   L["|cffffcc00Clean-up|r lists gear in your bags that is worse than what you wear, to sell or disenchant.\n"] ..
                   L["• Gray junk is not touched, and items of your equipment sets are never listed.\n"] ..
                   L["• Lock an item in that list and it will not be offered again."],
        },
        {
            title = L["4. Stat weights, macros and settings"],
            text = L["• |cffffcc00Stat Weights|r: what each stat is worth for your spec. Change the numbers, or import a Pawn string.\n"] ..
                   L["• |cffffcc00Macros & Sets|r: buttons for your action bars that put a set on, and the sets of each spec.\n"] ..
                   L["• |cffffcc00Settings|r: every switch of the addon, and the look of its windows.\n\n"] ..
                   L["The |cffffcc00Help|r button at the bottom left opens this guide again."],
        },
    }

    local function ShowStep(idx)
        f.curStep = idx
        local data = steps[idx]
        f.stepTitle:SetText(data.title)
        f.content:SetText(data.text)
        if idx == 1 then
            f.prevBtn:Disable()
        else
            f.prevBtn:Enable()
        end
        if idx == #steps then
            f.nextBtn:SetText(L["Finish Tutorial"])
        else
            f.nextBtn:SetText(L["Next >"])
        end
    end

    f.prevBtn:SetScript("OnClick", function()
        if f.curStep > 1 then ShowStep(f.curStep - 1) end
    end)
    f.nextBtn:SetScript("OnClick", function()
        if f.curStep < #steps then
            ShowStep(f.curStep + 1)
        else
            if GearSetImproverDB then GearSetImproverDB.tutorialSeen = true end
            f:Hide()
        end
    end)

    ShowStep(1)
    f:Show()
end

-- ---------------------------------------------------------------
-- WHAT'S NEW
-- ---------------------------------------------------------------
-- The changes of this version in a few words, one line each with an icon.
-- It opens by itself once per account, at the first login with this version
-- (GearSetImproverDB.whatsNewSeen keeps the version it last opened for), and
-- from the What's new button of the sidebar or /gsi whatsnew. The Changelog
-- window has the long version.
local WHATS_NEW_VERSION = "2.7.0"

-- The main changes since the last version that had a What's new of its own (2.0.0)
local function WhatsNewItems()
    return {
        { icon = "Interface\\Icons\\INV_BannerPVP_01",
          title = L["Only what you can get"], text = L["The other side's PvP gear and crafts you cannot use left out"] },
        { icon = "Interface\\Icons\\Ability_Druid_CatForm",
          title = L["Druid forms"], text = L["Cat, Bear and Moonkin Form can put on a set of their own"] },
        { icon = "Interface\\Icons\\INV_Misc_Book_11",
          title = L["Text size"], text = L["From 90 to 140%, in Settings > General > Window"] },
        { icon = "Interface\\Icons\\INV_Misc_Spyglass_02",
          title = L["Resizable window"], text = L["Drag its corner; one size and place for all characters"] },
        { icon = "Interface\\Icons\\Ability_Warrior_DefensiveStance",
          title = L["Levels and goals"], text = L["Gear for levels such as 10-19, or for 440 defense"] },
        { icon = "Interface\\Icons\\INV_Chest_Plate06",
          title = L["Best set and wish list"], text = L["The whole set to get; a star puts an item on the list"] },
        { icon = "Interface\\Icons\\INV_Misc_Head_Dragon_01",
          title = L["Where to get it"], text = L["Each item's source and boss, the new raids included"] },
        { icon = "Interface\\Icons\\Trade_Engraving",
          title = L["Enchants"], text = L["The best for each item; a click lists all, armor kits included"] },
        { icon = "Interface\\Icons\\INV_Misc_Gear_01",
          title = L["Simmed weights"], text = L["Stats, trinkets, sets and enchants from fresh sims"] },
        { icon = "Interface\\Icons\\INV_Misc_Bag_CoreFelclothBag",
          title = L["Ratings on icons"], text = L["A glow in your bags, BetterBags and loot rolls"] },
        { icon = "Interface\\Icons\\INV_Chest_Chain_03",
          title = L["Lighter armor"], text = L["Offered too when its stats are better"] },
        { icon = "Interface\\Icons\\Spell_Holy_MindVision",
          title = L["Other players' gear"], text = L["Hover over a player to score their gear for their spec"] },
    }
end

function GSI_UI:OpenWhatsNew()
    if not self.whatsNewFrame then
        local f = CreateFrame("Frame", "GSI_WhatsNewFrame", UIParent, BACKDROP_TEMPLATE)
        f:SetSize(460, 440)
        f:SetPoint("CENTER")
        f:SetMovable(true)
        f:EnableMouse(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", f.StopMovingOrSizing)
        f:SetFrameStrata("FULLSCREEN_DIALOG")
        f:SetFrameLevel(500)
        SkinFrame(f, "dialog")
        if GSI_UI.AddSoftShadow then GSI_UI:AddSoftShadow(f, 14) end
        f:HookScript("OnShow", function(selfF)
            if GSI_UI.PopIn then GSI_UI:PopIn(selfF, { duration = 0.16, startScale = 0.96 }) end
        end)

        local topAccent = f:CreateTexture(nil, "OVERLAY")
        topAccent:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
        topAccent:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
        topAccent:SetHeight(2)
        local cr, cg, cb = GSI_UI:GetClassColor()
        if topAccent.SetColorTexture then
            topAccent:SetColorTexture(cr, cg, cb, 1)
        else
            topAccent:SetTexture("Interface\\Buttons\\WHITE8x8")
            topAccent:SetVertexColor(cr, cg, cb, 1)
        end

        local closeBtn = CreateFrame("Button", nil, f, BACKDROP_TEMPLATE)
        closeBtn:SetSize(22, 22)
        closeBtn:SetPoint("TOPRIGHT", -8, -8)
        closeBtn:SetText("X")
        SkinButton(closeBtn, true)
        closeBtn:SetScript("OnClick", function() f:Hide() end)

        f.title = GSI_UI:CreateText(f, "TITLE",
            string.format(L["|cffffcc00GearSetImprover Forever|r – What's new in %s"], WHATS_NEW_VERSION))
        f.title:SetPoint("TOPLEFT", 16, -16)
        f.title:SetPoint("RIGHT", closeBtn, "LEFT", -8, 0)
        if f.title.SetWordWrap then f.title:SetWordWrap(false) end

        f.subtitle = GSI_UI:CreateText(f, "BODY", L["The main changes since 2.0."])
        f.subtitle:SetPoint("TOPLEFT", 16, -44)
        f.subtitle:SetPoint("RIGHT", f, "RIGHT", -16, 0)
        f.subtitle:SetJustifyH("LEFT")
        if f.subtitle.SetWordWrap then f.subtitle:SetWordWrap(true) end

        -- One row per change: the icon, a name of a word or two, and a line under it. A row is as
        -- tall as its texts (a larger text size wraps the line), the window as tall as its rows.
        local y = -84
        for _, item in ipairs(WhatsNewItems()) do
            local row = CreateFrame("Frame", nil, f)
            row:SetPoint("TOPLEFT", f, "TOPLEFT", 16, y)
            row:SetPoint("RIGHT", f, "RIGHT", -16, 0)

            local icon = row:CreateTexture(nil, "ARTWORK")
            icon:SetSize(36, 36)
            icon:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -2)
            icon:SetTexture(item.icon)
            if GSI_UI.SkinItemIcon then GSI_UI:SkinItemIcon(icon, row) end

            local title = GSI_UI:CreateText(row, "CARD_TITLE", item.title)
            title:SetPoint("TOPLEFT", icon, "TOPRIGHT", 12, -1)
            title:SetPoint("RIGHT", row, "RIGHT", 0, 0)
            title:SetJustifyH("LEFT")
            if title.SetWordWrap then title:SetWordWrap(false) end

            local text = GSI_UI:CreateText(row, "BODY", item.text)
            text:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
            text:SetPoint("RIGHT", row, "RIGHT", 0, 0)
            text:SetJustifyH("LEFT")
            text:SetJustifyV("TOP")
            if text.SetWordWrap then text:SetWordWrap(true) end

            local tall = 1 + (title:GetStringHeight() or 0) + 3 + (text:GetStringHeight() or 0)
            local height = math.max(44, math.ceil(tall) + 4)
            row:SetHeight(height)
            y = y - height - 6
        end
        f:SetHeight(-y + 50)

        local changelogBtn = CreateFrame("Button", nil, f, BACKDROP_TEMPLATE)
        changelogBtn:SetSize(150, 24)
        changelogBtn:SetPoint("BOTTOMLEFT", 16, 14)
        changelogBtn:SetText(L["Full changelog"])
        SkinButton(changelogBtn, L["Full changelog"], "SECONDARY")
        changelogBtn:SetScript("OnClick", function()
            f:Hide()
            GSI_UI:OpenChangelog()
        end)
        f.changelogBtn = changelogBtn

        local okBtn = CreateFrame("Button", nil, f, BACKDROP_TEMPLATE)
        okBtn:SetSize(110, 24)
        okBtn:SetPoint("BOTTOMRIGHT", -16, 14)
        okBtn:SetText(L["Got it"])
        SkinButton(okBtn, L["Got it"], "PRIMARY")
        okBtn:SetScript("OnClick", function() f:Hide() end)
        f.okBtn = okBtn

        if self.RegisterModalForEscape then
            self:RegisterModalForEscape(f)
        end
        self.whatsNewFrame = f
    end
    self.whatsNewFrame:Show()
end

-- At login: opens What's new the first time this version runs on the account,
-- after delay seconds. A first install gets the quick guide instead, and this
-- version's news count as seen. Returns whether it will open.
function GSI_UI:ShowWhatsNewOnce(delay)
    local db = GearSetImproverDB
    if type(db) ~= "table" or db.whatsNewSeen == WHATS_NEW_VERSION then return false end
    if not db.tutorialSeen then
        db.whatsNewSeen = WHATS_NEW_VERSION
        return false
    end
    local function open()
        if db.whatsNewSeen == WHATS_NEW_VERSION then return end
        db.whatsNewSeen = WHATS_NEW_VERSION
        GSI_UI:OpenWhatsNew()
    end
    if delay and C_Timer and C_Timer.After then
        C_Timer.After(delay, open)
    else
        open()
    end
    return true
end

-- ---------------------------------------------------------------
-- CHANGELOG WINDOW
-- ---------------------------------------------------------------
function GSI_UI:OpenChangelog()
    if not self.changelogFrame then
        local f = CreateFrame("Frame", "GSI_ChangelogFrame", UIParent, BACKDROP_TEMPLATE)
        f:SetSize(580, 520)
        f:SetPoint("CENTER")
        f:SetMovable(true)
        f:EnableMouse(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", f.StopMovingOrSizing)
        f:SetFrameStrata("FULLSCREEN_DIALOG")
        f:SetFrameLevel(500)
        SkinFrame(f, "dialog")
        if GSI_UI.AddSoftShadow then GSI_UI:AddSoftShadow(f, 14) end
        f:HookScript("OnShow", function(selfF)
            if GSI_UI.PopIn then GSI_UI:PopIn(selfF, { duration = 0.16, startScale = 0.96 }) end
        end)

        -- EllesmereUI Top Accent
        local topAccent = f:CreateTexture(nil, "OVERLAY")
        topAccent:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
        topAccent:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
        topAccent:SetHeight(2)
        local cr, cg, cb = GSI_UI:GetClassColor()
        if topAccent.SetColorTexture then
            topAccent:SetColorTexture(cr, cg, cb, 1)
        else
            topAccent:SetTexture("Interface\\Buttons\\WHITE8x8")
            topAccent:SetVertexColor(cr, cg, cb, 1)
        end

        local topClose = CreateFrame("Button", nil, f, BACKDROP_TEMPLATE)
        topClose:SetSize(24, 24)
        topClose:SetPoint("TOPRIGHT", -10, -10)
        topClose:SetText("X")
        SkinButton(topClose, "X", "SECONDARY")
        topClose:SetScript("OnClick", function() f:Hide() end)

        f.title = GSI_UI:CreateText(f, "TITLE", L["|cffffcc00GearSetImprover Forever|r – Release Notes (Changelog)"])
        f.title:SetPoint("TOPLEFT", 16, -16)
        f.title:SetPoint("RIGHT", topClose, "LEFT", -8, 0)
        if f.title.SetWordWrap then f.title:SetWordWrap(false) end

        local sf = CreateFrame("ScrollFrame", "GSI_ChangelogScroll", f, "UIPanelScrollFrameTemplate")
        sf:SetPoint("TOPLEFT", 16, -45)
        sf:SetPoint("BOTTOMRIGHT", -36, 45)
        if GSI_UI and GSI_UI.SkinScrollBar then
            GSI_UI:SkinScrollBar(sf)
        end

        local child = CreateFrame("Frame", nil, sf)
        child:SetSize(520, 430)
        sf:SetScrollChild(child)
        f.scrollFrame = sf
        f.scrollChild = child

        local text = GSI_UI:CreateText(child, "BODY", "")
        text:SetPoint("TOPLEFT", 0, 0)
        text:SetWidth(516)
        text:SetJustifyH("LEFT")
        text:SetJustifyV("TOP")
        if text.SetWordWrap then text:SetWordWrap(true) end
        f.text = text

        local closeBtn = CreateFrame("Button", nil, f, BACKDROP_TEMPLATE)
        closeBtn:SetSize(100, 24)
        closeBtn:SetPoint("BOTTOMRIGHT", -16, 12)
        closeBtn:SetText(L["Close"])
        SkinButton(closeBtn)
        closeBtn:SetScript("OnClick", function() f:Hide() end)

        if self.RegisterModalForEscape then
            self:RegisterModalForEscape(f)
        end

        self.changelogFrame = f
    end

    local logText = table.concat({
        L["|cffffcc00Version 2.2.0 (Wish List, Best Set, Enchant Picks)|r"],
        "--------------------------------------------------",
        L["|cff00ff00New:|r Gear to get has a wish list: click an item's star to add it. The list can stay on screen (/gsi wish); a wished item glows in the loot window when it drops and leaves the list once it is yours. At the auction house one button searches its items in Auctionator."],
        L["|cff00ff00New:|r Best set in Gear to get plans the whole set to get from every slot's candidates, scored as one set with caps and set bonuses. A lock keeps a slot's item; one button puts the set on the wish list."],
        L["|cff00ff00New:|r Enchants in Gear to get lists the best enchantment for each item you wear, what it adds and what its reagents cost. Insight is worth healing power to healers now, most to Holy priests and Restoration druids."],
        L["|cff00ff00New:|r Item icons show a glow by default. The mark (glow, chevrons, arrows) and the number are separate settings on the Rating display page, and upgrades come in three sizes with their own colours; a big one pulses."],
        L["|cff00ff00Changed:|r Set bonuses come from the game's own set data, and bonuses without stats count: simmed in wowsims where it has them, else procs and bonuses to class abilities valued for each spec. GSI no longer limits crafted sets to one piece."],
        L["|cff00ff00Changed:|r The Use and proc effects of epic gear count, not only those of trinkets, and a tooltip line shows what an effect averages to. Taldramir's wisp counts for healers."],
        L["|cff00ff00Fix:|r Sell All confirms in the addon's own dialog, which ends an error with a controller. Items with equal scores keep their order in Gear to get."],
        "",
        L["|cffffcc00Version 2.1.2 (Where Items Drop)|r"],
        "--------------------------------------------------",
        L["|cff00ff00New:|r Gear to get shows where an item drops, from LibForeverLoot: the boss, the dungeon or raid in your client's language, and how often players saw it drop. Items the library does not know keep the source they had."],
        "",
        L["|cffffcc00Version 2.1.1 (The Open Raids' Loot, New Sims, Simmed Healers)|r"],
        "--------------------------------------------------",
        L["|cff00ff00New:|r Gear to get treats Onyxia's Lair, Hyjal Summit and The Barrow Deeps as open: no item waits for an opening date any more. Their loot comes from LibForeverLoot, with 38 more epics under the boss that drops them, the last bosses of Hyjal Summit among them."],
        L["|cff00ff00New:|r Stat weights simmed again with wowsims of 14 December. Warriors, mages and hunters are simmed in the raid sets wowsims gives them, the other specs in their pre-raid sets."],
        L["|cff00ff00New:|r Healers' stat weights are simmed now instead of hand-made: Restoration druid and shaman, Holy paladin, Holy and Discipline priest, healing a raid for 4 minutes on the mana they have. Haste is worth little to a Restoration druid: it does not speed up heals over time."],
        L["|cff00ff00New:|r The values of trinkets and relics simmed again with wowsims of 14 December. Prism of Duality has a value now."],
        L["|cff00ff00Changed:|r Defense is worth to a tank what it avoids: past 440, where raid bosses no longer crit, the miss, dodge, parry and block it adds, at the spec's own weights for them; below 440 twice that. Up to 440 a point of defense now counts about as much as 3.6 stamina for a Protection warrior or paladin and 2.2 for a bear."],
        L["|cff00ff00Changed:|r Druids: no current build takes Natural Instinct, so Restoration's intellect and Feral's crit no longer count it, and the tooltip note about it is gone."],
        "",
        L["|cffffcc00Version 2.0.4 (Tooltip Scores From the Gear You Have Now)|r"],
        "--------------------------------------------------",
        L["|cff00ff00Fix:|r Score lines in tooltips are worked out each time a tooltip opens, from the items you wear and the items of your saved sets as they are then. A line no longer shows a difference against gear you have already changed."],
        "",
        L["|cffffcc00Version 2.0.1 (The New Raids in Gear to Get, Hotfixed Tier Sets, New Sims)|r"],
        "--------------------------------------------------",
        L["|cff00ff00New:|r Gear to get shows the loot of the raids that opened on 9 December with the boss that drops it, and the tier pieces their Helm, Pauldrons, Chestguard and Boots tokens buy."],
        L["|cff00ff00New:|r Tier 1 set bonuses as the 9 December hotfix made them: the second 4-piece bonus of the damage sets counts in scores."],
        L["|cff00ff00New:|r Stat weights and the values of trinkets and relics simmed again with wowsims of 11 December. The new raids' trinkets are known with their effects."],
        "",
        L["|cffffcc00Version 2.0.0 (Window in Six Tabs, Settings in the Window, Less Memory, Tooltip Fixes)|r"],
        "--------------------------------------------------",
        L["|cff00ff00New:|r The window has six tabs, one per question: Gear, Gear to get, Stat Weights, Macros & Sets, Clean-up and Settings. A Help button opens the quick guide."],
        L["|cff00ff00New:|r Gear replaces Overview, Gear Slots and Best Available and is laid out like the character window: a green arrow marks a slot with something better in your bags or the open bank, and a click shows both, with Equip and Lock. The bags are checked when the window opens."],
        L["|cff00ff00New:|r Gear tab layout under Settings > General shows Gear as a list instead: a row per slot, with Equip and Lock in the row."],
        L["|cff00ff00New:|r Settings are a tab of the window (|cffffffff/gsi options|r), no longer in the game's Options or in EllesmereUI. Window look picks Flat or Blizzard; it shows after a |cffffffff/reload|r."],
        L["|cff00ff00New:|r While the bank is open, Gear counts your character bank too, and Equip takes the item straight from its bank slot."],
        L["|cff00ff00New:|r Less memory: 3 to 4 MB at login instead of about 11. Only your client's language loads, and the gear catalog is built when Gear to get first opens."],
        L["|cff00ff00Fix:|r Effects against one kind of foe, such as Undead or Dragonkin (Seal and Rune of the Dawn, Dragon's Blood Necklace), no longer count in scores; Include situational effects now covers only raid effects."],
        L["|cff00ff00Fix:|r On the first hover, a tooltip line compared with gear whose data had not loaded showed a false gain. It shows (...) until the data arrives, then the real difference."],
        "",
        L["|cffffcc00Version 1.6.1 (Disenchant Guard on WoW Forever, Dropdown and Taint Fixes)|r"],
        "--------------------------------------------------",
        L["|cff00ff00Fix:|r The Disenchant Value Warning now catches a Disenchant click on a bag item on WoW Forever."],
        L["|cff00ff00Fix:|r The spec and mode dropdowns close when you click beside them; the disenchant warning window no longer taints Blizzard code."],
        "",
        L["|cffffcc00Version 1.6.0 (Recommendations, Ratings on Item Icons, Every Language, Trinkets Scored)|r"],
        "--------------------------------------------------",
        L["|cff00ff00New:|r Recommendations tab: per slot, the WoW Forever gear that beats yours, with its source (boss, quest, vendor, crafting, reputation, PvP); trinkets ranked by Wowhead's BiS guide of your spec."],
        L["|cff00ff00New:|r Upgrade arrows and numbers on item icons in bags, bank, merchants, loot, quest rewards, EllesmereUI Bags and Baganator; every element set on the new Rating display page (|cffffffff/gsi rating|r)."],
        L["|cff00ff00New:|r Every language of the WoW Forever client; item stats no longer depend on the client language."],
        L["|cff00ff00New:|r Trinkets are scored with their Use and proc effects (wowsims sims where they exist); Feral Combat skill counts for Cat and Bear."],
        L["|cff00ff00Changed:|r The Settings tab is gone: spec cards are on Macros & Sets, switches in the settings (gear in the header)."],
        "",
        L["|cffffcc00Version 1.5.4 (German deDE Language Pack)|r"],
        "--------------------------------------------------",
        L["|cff00ff00New:|r Added full German (|cffffffffdeDE|r) language pack (|cffffffffLocales/deDE/|r) covering all windows, tabs, tooltips, settings, macros, upgrade toasts, and Disenchant Value Warnings."],
        "",
        L["|cffffcc00Version 1.5.3 (Disenchant Value Warning & English Consistency)|r"],
        "--------------------------------------------------",
        L["|cff00ff00New:|r Disenchant Value Warning prevents disenchanting items worth less than their Vendor sell price or Auction House price, with a 1-click confirmation modal (Disenchant Anyway / Skip / Lock)."],
        L["|cff00ff00New:|r Integrates with |cffffffffSimple Disenchant Tooltip|r and automatically queries |cffffffffTSM|r, |cffffffffAuctionizer|r, |cffffffffAuctionator|r, and |cffffffffBlackthornes_TS|r (including suffix links and Forever tooltip sell prices)."],
        L["|cff00ff00New:|r Protects Clean-up buttons, the |cffffffffGSI: DE Clean|r macro, direct Spellbook/Actionbar Disenchant clicks in bags, and adds a |cffff5544! Do not disenchant|r line to item tooltips."],
        "",
        L["|cffffcc00Version 1.5.1 (Russian Translation, Spec Cards, Sets & Weights in Sync, EllesmereUI)|r"],
        "--------------------------------------------------",
        L["|cff00ff00New:|r Russian translation of everything you see; GSI's Equipment Sets get names in your language without the |cffffffffGSI:|r prefix, older ones are renamed by themselves."],
        L["|cff00ff00New:|r One card per spec in Settings: its sets, the weights each set turns on, its tooltip lines and its talent group."],
        L["|cff00ff00New:|r A set you put on turns its spec and weights on, and weights picked in GSI put on their set (both on by default, Settings)."],
        L["|cff00ff00Improved:|r Two-column tooltip lines with the spec you play first, the set prompt in the toast's look, toasts wait 3 s after a spec change, an interrupted dual spec switch can be retried, and a GearSetImprover section in the EllesmereUI panel with its font."],
        "",
        L["|cffffcc00Version 1.5.0 (Build 1.60.1.71091 Stat Audit, C_Traits Fix & Modularization)|r"],
        "--------------------------------------------------",
        L["|cff00ff00Updated:|r Recalibrated Balance Druid (|cffffffffMoonkin Form +10%|r, |cffffffffDreamstate|r, |cffffffffEclipse|r, |cffffffffStarlight Wrath|r, |cffffffffHurricane/Genesis|r), BM Hunter (Pet Crit & Hawks fix), Paladin (|cffffffffExorcism|r crits), Shadow Priest (|cffffffffDark Inspiration|r), Resto Shaman (|cffffffffRiptide|r), and |cffffffffFeralheart|r / |cffffffffStormshroud|r set bonuses."],
        L["|cff00ff00Fix:|r Rewrote |cffffffffTalentIntegration.lua|r for live |cffffffffC_ClassTalents|r / |cffffffffC_Traits|r node & spell IDs with event-cached snapshots, prevented off-spec talent bleed in |cffffffffStatWeights.lua|r, fixed Rogue 1H Axes in Clean-up, and switched Spec Sets to |cffffffffUnitGUID(\"player\")|r."],
        L["|cff00ff00UI Redesign:|r Modern Flat Material UI with frameless Hero header, class-colored liquid-animated stat bars, 2-column Character-Window Gear Slots with empty-slot silhouettes, hairline dividers, vector dropdown chevrons & checkboxes, and async item name/score resolution."],
        L["|cff00ff00Modular:|r Split |cffffffffProfiles_v2_2|r into |cffffffffmodules/profiles/|r and extracted |cffffffffTooltipScanner|r, |cffffffffCapMath|r, |cffffffffEquipManager|r, |cffffffffSpecSets|r, and |cffffffffMacroPresets|r."],
        "",
        L["|cffffcc00Version 1.4.4 (Forever Auto-Spec, Per-Spec Gear Sets, Live Rescoring & ruRU Support)|r"],
        "--------------------------------------------------",
        L["|cff00ff00New:|r Automatic WoW Forever talent-tree spec detection via |cffffffffC_ClassTalents|r / |cffffffffC_Traits|r trait groups, plus |cffffcc00Auto|r mode in the spec dropdown and |cffffffff/gsi spec auto|r (Feral Druid Cat/Bear role keeps Auto enabled; login/talent-reload states guarded). Thanks to |cffffffffDanpiel|r for the community contributions."],
        L["|cff00ff00New:|r Added |cffffcc00Specialization & Equipment Set per Spec|r in Settings to bind and auto-equip an Equipment Manager set on spec change (queued out of combat if needed) or equip manually with |cffffffff/gsi set|r."],
        L["|cff00ff00Fix:|r Open item tooltips (|cffffffffRefreshShownTooltips|r), upgrade toasts (|cffffffffReevaluatePending|r), and Best in Bag results (|cffffffffMarkScanStale|r) now rescore automatically on spec/talent changes; deduplicated |cffffffffUpgrade(s) found|r chat spam."],
        L["|cff00ff00New:|r Weapon DPS now reads from |cffffffffGetItemStats|r with tooltip fallback and weapon speed scans both left and right tooltip columns (|cffffffffTextRight|r). Added |cffffffffRESISTANCE0_NAME|r, |cffffffffRESISTANCE2..6_NAME|r, |cffffffffITEM_MOD_FERAL_ATTACK_POWER|r, and |cffffffffITEM_MOD_EXPERTISE_RATING|r mappings, Cyrillic UTF-8 tooltip parsing (|cffffffffruRU|r), automatic tooltip set-bonus learning, and |cffffffff/gsi dump|r diagnostics."],
        "",
        L["|cffffcc00Version 1.4.3 (Cross-Class Rating Fix, Tank & Caster Audit)|r"],
        "--------------------------------------------------",
        L["|cff00ff00Fix:|r Fixed |cffffffffC_Item.GetItemStats()|r returning internal Level-60 combat ratings (e.g., 14 rating per 1% Crit) instead of flat percentages, which previously inflated Crit/Hit/Haste/Dodge/Parry/Block/Defense scores across all 9 classes. Tooltip flat percentages now take priority with converted API fallbacks, plus |cffffffffITEM_MOD_POWER_REGEN0_SHORT|r MP5 mapping."],
        L["|cff00ff00Fix:|r Fixed +33% / +88% SpellPower + HealingPower double-counting for non-healers, German pure-healing / school-damage tooltip leaks, and Priest healer Holy/Shadow damage weights (now 0.00). Switched set-bonus SP/Heal scoring to per-threshold evaluation and extended healer universal SP routing to ZG/Naxx enchants."],
        L["|cff00ff00Tuned:|r Closed the |cffffffffTertiaryWeights.Spirit = 0.2|r leak across all 56 profiles, calibrated Shield Tank & Feral Bear weapon DPS/stats/caps, added missing |cffffffffARP|r weights and |cffffffffWEAPON_SKILL|r / |cffffffffAVOID_RED|r caps across physical specs, fixed AoE primary-stat inversions, and updated Feral Bear talent rules (|cffffffffThick Hide|r, |cffffffffNatural Reaction|r, |cffffffffBlood Frenzy|r)."],
        L["|cff00ff00Parity:|r Skipped |cffffffffEnchanted:|r / |cffffffffVerzaubert:|r lines in base parsing, normalized German uppercase umlauts, expanded DE/EN Weapon Skill / Defense parsing (incl. |cffffffffWAND|r, |cffffffffCROSSBOW|r, |cffffffffTHROWN|r, self-weapon matching, and profession skill exclusion), and aligned Shaman |cffffffffTidal Focus|r and |cffffffffGetBaselineCapStats|r parity."],
        "",
        L["|cffffcc00Version 1.4.2 (TooltipHook Login Error Hotfix)|r"],
        "--------------------------------------------------",
        L["|cff00ff00Fix:|r Guarded |cffffffffOnTooltipSetItem|r hooking in |cffffffffTooltipHook.lua|r with |cfffffffftip:HasScript(\"OnTooltipSetItem\")|r to prevent a login error on the WoW Forever client where tooltips do not expose that legacy script handler."],
        L["|cff00ff00Fix:|r Ensures |cffffffffSetHyperlink|r hooks, profile/equipment/talent cache invalidation hooks, and the tooltip cache event frame initialize reliably on login."],
        "",
        L["|cffffcc00Version 1.4.1 (Shield-Tank 1H+Shield Hotfix)|r"],
        "--------------------------------------------------",
        L["|cff00ff00Fix:|r Enforced strict |cffffcc001H + Shield|r weapon rules for Protection Warrior (Spec 3) and Protection Paladin (Spec 2) across both Survival and Threat/DMG modes (CurseForge report by Gray989)."],
        L["|cff00ff00Fix:|r Prevented 2H weapons, dual-wield off-hands, caster holdables, and 1H off-hand evaluations from scoring or triggering proc/tooltip upgrade recommendations in Prot specs."],
        L["|cff00ff00Fix:|r Zeroed out lingering |cffffffffWEAPON_DPS_OH|r / |cffffffffWeaponDamageOH|r (2.80 -> 0.00) on Protection Warrior Threat."],
        L["|cff00ff00Safe:|r Protected off-spec 2H/DW/Holdable weapons in Clean-up so they are never flagged as junk while tanking in Prot spec."],
        "",
        L["|cffffcc00Version 1.4.0 (Build 70755 Post-Launch Hotfix Audit & Database Expansion)|r"],
        "--------------------------------------------------",
        L["• |cff00ff00Post-Launch Class & Talent Recalibration (Build 70755):|r"],
        L["  Updated stat weights across Warrior (MH-only Whirlwind, Flurry 3-rank, 15s Slam, 2-charge Shield Block), Druid (Feral Cat 8.30 Weapon DPS sync, Primal Bite / Natural Instinct, 115% Bear Threat), Rogue (Mutilate 90% MH+OH, Death Mark, Boot Knife), Shaman (100% Mental Dexterity INT 0.90 EP, 10 PPM Maelstrom Weapon, 71.4% SP Lightning / 30% Overload), Warlock (Wrack, Soul Siphon 36%, Pandemic), Paladin (Unsealed Wrath, Seal of Fury, Reverence), Hunter (Careful Aim INT, Predator's Edge, Survival AoE), and Mage (Frostfire Bolt, Winter's Chill, Arcane Wrath)."],
        L["• |cff00ff00Talent & Racial Engine Refinements:|r"],
        L["  Fixed Defiance/Thick Hide armor mapping, added 12 new Crit/Primary stat talent multipliers (Pandemic, Impale, Mortal Shots, Ice Shards, Elemental Fury, Vengeance, Heart of the Wild, Demonic Embrace, etc.), and added Ranged AP scaling to Gnome Eureka!."],
        L["• |cff00ff00Weapon/Scope Enchant Fix & Scourge Enchants:|r"],
        L["  Converted flat weapon damage and scope enchants from inflated raw integers to true DPS equivalents (+9 dmg -> 2.6 DPS, +5 dmg -> 2.0 DPS, Sniper Scope -> 2.5 Ranged DPS) and added Naxxramas Shoulder enchants, Shield enchants, and Mithril Spurs."],
        L["• |cff00ff00Tier 0.5 Sets, Scholomance Sets & Proc Overrides:|r"],
        L["  Added all 9 Dungeon Set 2 (T0.5) sets, Vestments of the Devout alias, Dal'Rend's Arms, Black Dragonscale, 4 Scholomance sets, and 13 iconic non-trinket proc/on-use item overrides (Felstriker, Bonereaver's Edge, Annihilator, Nightfall, Manual Crowd Pummeler, Cloudkeeper Legplates, etc.)."],
        L["• |cff00ff00Core Engine, Dual-Wield & Set-Bonus Optimizations:|r"],
        L["  Added automatic set-bonus tracking with canonical alias resolution and double-count-safe threshold scoring, spec/role-aware filtering for proc overrides (no melee procs for casters/healers/ranged hunters), MH/OH/dagger weapon speed & DPS parity across ItemScore & OptimizationEngine, slot-specific Dual-Wield Clean-up comparison (`NUM_BAG_SLOTS`), full 43-stat Overview aggregation, and mode-scoped tooltip/minimap profile caching."],
        "",
        L["|cffffcc00Version 1.3.9 (Dedicated AoE System, Cap Re-Audit & UI Polish)|r"],
        "--------------------------------------------------",
        L["• |cff00ff00Dedicated AoE / Trash Profiles:|r"],
        L["  Added 25 dedicated AoE profiles across all 9 classes with trash hit caps (6% Melee/Ranged, 10% Spell) and cleave stat weights."],
        L["• |cff00ff00Caster Spell-Hit Cap Fix:|r"],
        L["  Fixed spell hit evaluation so `SPELL_HIT` caps properly apply to all caster profiles instead of scaling linearly past cap."],
        L["• |cff00ff00Class, Talent & Weapon Calibration:|r"],
        L["  Added missing Warrior weapon skill (308 soft-cap) and defense (440) caps, updated Paladin/Rogue/Warlock/Druid caps, and refined Shadow Focus / Precision / Mental Dexterity talent weights."],
        L["• |cff00ff00UI & Typography Unification:|r"],
        L["  Full English localization across all UI screens, Overview 2H off-hand fix, Expressway font consistency, and added `Arms AoE`, `Holy AoE`, and `Ret AoE` macro presets."],
        "",
        L["|cffffcc00Version 1.3.6 – 1.3.8 (Hardware-Secure Equip & Toast Overhaul)|r"],
        "--------------------------------------------------",
        L["• |cff00ff00Hardware-Secure Equip Overlay:|r"],
        L["  Replaced blocked container equip calls with `InsecureActionButtonTemplate` overlays and asynchronous verification before dismissing toasts."],
        L["• |cff00ff00ItemGUID Tracking & Auto-Dismiss:|r"],
        L["  Added persistent ItemGUID tracking and automatic dismissal when upgrades are equipped manually or moved out of bags."],
        "",
        L["|cffffcc00Version 1.3.3 – 1.3.5 (WoW Forever Launch Audit & Dual-Ring Engine)|r"],
        "--------------------------------------------------",
        L["• |cff00ff00Full Theorycrafting Audit (Patch 1.60.1):|r"],
        L["  Audited all 31 profiles across 9 classes and 28 specializations (including Survival Melee Hunter, 2H Enhancement Shaman, Pandemic Affliction Warlock, and Shieldsworn Protection Paladin)."],
        L["• |cff00ff00Joint Dual-Ring Optimization:|r"],
        L["  Simultaneously optimizes both ring slots and prioritizes comparing against the weaker equipped ring (`+X vs Finger 1 / Finger 2`)."],
        "",
        L["|cffffcc00Version 1.2.5 (Best Available & Automation)|r"],
        "--------------------------------------------------",
        L["• |cff00ff00Best Available Rebranding:|r"],
        L["  Renamed tabs, headers, macros, and tooltips from 'Best in Bag' to 'Best Available'."],
        L["• |cff00ff00Automated Background Scanning:|r"],
        L["  Automatically executes optimization checks on addon open and on equipment changes with instant UI refresh."],
        "",
        L["|cffffcc00Version 1.2.4 (Theorycrafting Fusion)|r"],
        "--------------------------------------------------",
        L["• |cff00ff00Mathematical Normalization:|r"],
        L["  Normalized rating calculations to canonical WoW Forever item budgets of +1% (~10-15 Score per +1% Hit/Crit)."],
        L["• |cff00ff00Weapon Damage & Skill Scaling:|r"],
        L["  Added spec-tuned MH/OH/Ranged weapon DPS scaling, Weapon Skill 305/308 glancing blow reduction, and multi-tier hit/defense caps."],
        "",
        L["|cffffcc00Version 1.2.2 – 1.2.3 (Obsidian Glass UI & Core Fixes)|r"],
        "--------------------------------------------------",
        L["• Dark Obsidian aesthetics, class-color accents, sleek scrollbars, shield usability fix, and auto re-scan after swaps."],
        "",
        L["|cffffcc00Version 1.0.0 (Official Release)|r"],
        "--------------------------------------------------",
        L["• Official release of GearSetImprover Forever for WoW Forever v2.2 mechanics, proc overrides, and set bonuses."],
    }, "\n") .. "\n"

    local f = self.changelogFrame
    f.text:SetText(logText)
    local function UpdateChangelogScrollHeight()
        if f.text and f.scrollChild then
            local measured = f.text:GetStringHeight() or 0
            f.scrollChild:SetHeight(math.max(430, math.ceil(measured) + 32))
        end
    end
    UpdateChangelogScrollHeight()
    if f.scrollFrame and f.scrollFrame.SetVerticalScroll then
        f.scrollFrame:SetVerticalScroll(0)
    end
    f:Show()
    if C_Timer and C_Timer.After then
        C_Timer.After(0, UpdateChangelogScrollHeight)
    end
end

-- ---------------------------------------------------------------
