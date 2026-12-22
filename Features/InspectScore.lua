-- ============================================================
-- GearSetImprover - InspectScore.lua (WoW Forever)
-- The gear another player wears, scored for the spec their talents
-- play: a line on the unit tooltip while the mouse is over them.
-- ============================================================
-- The client has another player's gear with its enchantments, and their
-- talents, only after asking the server (NotifyInspect, answered by
-- INSPECT_READY): the request Blizzard's inspect window makes, made here
-- without the window. The server drops requests that come in a burst and
-- then answers none of them, so they are paced the way EllesmereUI's tooltip
-- paces its item level requests on Forever: the cursor rests on the player
-- for a second first, and a request keeps 2 seconds clear of the last one
-- anyone made. None goes out in combat, while the inspect window or the
-- talent window shows someone, or for a player out of inspect range.
-- An answer is read when it is about the player GSI asked for or the one
-- under the cursor, whoever asked; nothing here clears or repeats another
-- addon's request, so its answer still reaches it.
-- The gear is scored as the GSI window scores the player's (its total),
-- with that player's class, race, level and talents in the player's place
-- (GSI_OptimizationEngine:EvaluateFor). Its enchantments count when the
-- player's own do ("Ignore item enchants", GSI_EnchantBonus:Counted).
-- The number is coloured by how high it is for that spec (GSI_ScoreColor).
-- A result is kept per player (GUID) for five minutes. Off:
-- GearSetImproverDB.inspectScores == false.

GSI_InspectScore = {}

local M = GSI_InspectScore
local L = GSI_L

local KEEP = 300          -- seconds a player's result is kept
local DWELL = 1.0         -- the cursor rests on a player this long before GSI asks: a quick hover and a click
                          -- on Inspect never puts GSI's request just before the inspect window's
local MIN_GAP = 2         -- seconds between two inspect requests, GSI's and anyone else's
local ANSWER_WAIT = 5     -- a request without an answer by then is lost
local RETRY_AFTER = 15    -- a player whose request was lost is asked again after this
local RECHECK = 1         -- a hovered player GSI may not ask for now (combat, range) is looked at again this often
local READ_SETTLE = 0.3   -- INSPECT_READY comes in bursts: the gear is read once they stop
local READ_MAX = 20       -- a read or score still running after this has stalled and counts as lost
local LINK_TRIES = 3      -- slots whose link the client has not built yet: read again, half a second apart
local ITEM_TRIES = 8      -- items whose data has not arrived: scored again, a second apart, then as they are

local LABEL = "|cff40ff9eGSI|r"
local WHITE = { 1, 1, 1 }
local GREY = { 0.6, 0.6, 0.6 }

-- guid -> { state, at, ... }. state: "asked" (GSI's request is out), "reading" (the answer came: reading and
-- scoring), "done" (score, class, spec, quality, color), "notalents" (no talent data: no spec to score for), "lost" (no answer,
-- or the answer was gone before it was read; retryAt: when to ask again)
local results = {}
local pruneAt = 0

local want, wantSince, armed = nil, 0, false  -- the player the cursor rests on, since when; a timer is running
local lastAny = -MIN_GAP  -- when anyone last asked for an inspect
local lastTarget          -- whom that request was for, when known
local tipGUID, tipLine    -- the player GameTooltip shows; GSI's line on it ({ guid, left, right, text })
local events

local function IsSecret(v)
    return _G.issecretvalue ~= nil and _G.issecretvalue(v) or false
end

local function IsOn()
    local db = GearSetImproverDB
    return db ~= nil and db.enabled ~= false and db.inspectScores ~= false
end

-- A result still worth showing: kept for KEEP; one in flight until it has stalled
local function Current(guid, now)
    local r = results[guid]
    if not r then return nil end
    if (r.state == "asked" or r.state == "reading") and now - r.at > READ_MAX then
        r.state, r.retryAt = "lost", now
    end
    if now - r.at > KEEP and r.state ~= "lost" then return nil end
    return r
end

local function Store(guid, r)
    local now = GetTime()
    if now >= pruneAt then
        pruneAt = now + KEEP
        for g, old in pairs(results) do
            if now - old.at > KEEP then results[g] = nil end
        end
    end
    results[guid] = r
    return r
end

-- A unit token for a GUID: the client's, or one of the usual ones that holds it
local function UnitFor(guid)
    if UnitTokenFromGUID then
        local ok, unit = pcall(UnitTokenFromGUID, guid)
        if ok and type(unit) == "string" and not IsSecret(unit) then return unit end
    end
    for _, unit in ipairs({ "mouseover", "target", "focus" }) do
        local g = UnitGUID(unit)
        if type(g) == "string" and not IsSecret(g) and g == guid then return unit end
    end
    return nil
end

-- Nothing is asked: in combat, while the inspect window is open or keeps this player (it opens itself on their
-- INSPECT_READY), or while the talent window shows someone's talents
local function Blocked(guid)
    if InCombatLockdown() then return true end
    local f = _G.InspectFrame
    if f then
        if f:IsShown() then return true end
        local u = f.unit
        if type(u) == "string" and not IsSecret(u) then
            local g = UnitGUID(u)
            if type(g) == "string" and not IsSecret(g) and g == guid then return true end
        end
    end
    local talents = _G.PlayerSpellsFrame
    if talents and talents.IsInspecting and talents:IsInspecting() then return true end
    return false
end

-- false when the client says the player is out of inspect range; true when it says otherwise or says nothing
local function InRange(unit)
    if type(CheckInteractDistance) ~= "function" then return true end
    local ok, near = pcall(CheckInteractDistance, unit, 1)
    return not (ok and near == false)
end

local function CanAsk(unit, guid)
    if Blocked(guid) or not unit then return false end
    local ok, can = pcall(CanInspect, unit)
    return ok and can and true or false
end

-- A feral druid plays Bear (2) or Cat (3): the form they are in tells, else nil (scored as Cat)
local BEAR_FORMS = { [5487] = true, [9634] = true } -- Bear Form, Dire Bear Form
local CAT_FORM = 768
local function FeralRole(unit)
    local get = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    if not get then return nil end
    for i = 1, 40 do
        local ok, aura = pcall(get, unit, i, "HELPFUL")
        if not ok or type(aura) ~= "table" then return nil end
        local id = aura.spellId
        if id and not IsSecret(id) then
            if BEAR_FORMS[id] then return 2 end
            if id == CAT_FORM then return 3 end
        end
    end
    return nil
end

-- ---------------------------------------------------------------
-- The tooltip line
-- ---------------------------------------------------------------
local function LineFor(r)
    if r.state == "done" then
        local classData = GSI_ClassicData.Classes and GSI_ClassicData.Classes[r.class]
        local specData = classData and classData.specs and classData.specs[r.spec]
        local color = _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[r.class]
        local hex = color and type(color.colorStr) == "string" and color.colorStr or "ffffffff"
        local spec = specData and specData.name and L[specData.name] or ""
        return LABEL .. " |c" .. hex .. spec .. "|r", string.format("%.1f", r.score), r.color or WHITE
    elseif r.state == "notalents" then
        return LABEL, L["talents unknown"], GREY
    elseif r.state == "lost" then
        return LABEL, L["no answer"], GREY
    end
    return LABEL, L["inspecting..."], GREY
end

-- The line GSI wrote on the tooltip for this player, while it is still there
local function OwnLine(guid)
    local line = tipLine
    if not (line and line.guid == guid and line.left and line.left.GetText) then return nil end
    if line.left:GetText() ~= line.text then return nil end
    return line
end

-- The line of a player whose request waits for its turn
local WAITING = { state = "waiting" }

-- Writes the player's line on GameTooltip from r (default: their result). add: the tooltip is being drawn
-- (its post-call), and a line is added when it has none, unless the request was lost. Else only the line
-- already there changes, and the tooltip is shown again to fit it.
local function Render(guid, add, r)
    local tip = GameTooltip
    if not tip or tipGUID ~= guid then return end
    if not add and not tip:IsShown() then return end
    r = r or results[guid]
    if not r then return end
    local left, right, color = LineFor(r)
    local line = OwnLine(guid)
    if line then
        line.left:SetText(left)
        line.right:SetText(right)
        if line.right.SetTextColor then line.right:SetTextColor(color[1], color[2], color[3]) end
        line.text = left
        if not add then pcall(tip.Show, tip) end
    elseif add and r.state ~= "lost" then
        tip:AddDoubleLine(left, right, 1, 1, 1, color[1], color[2], color[3])
        local name = tip.GetName and tip:GetName()
        local n = tip.NumLines and tip:NumLines()
        local fsLeft = name and n and _G[name .. "TextLeft" .. n]
        local fsRight = name and n and _G[name .. "TextRight" .. n]
        tipLine = (fsLeft and fsRight) and { guid = guid, left = fsLeft, right = fsRight, text = left } or nil
    end
end

local function ForgetTooltip()
    tipGUID, tipLine = nil, nil
end

-- ---------------------------------------------------------------
-- Scoring
-- ---------------------------------------------------------------
local function ItemsReady(setup)
    local ready = true
    for _, item in pairs(setup) do
        if not GSI_ItemData:IsReady(item.link) then ready = false end
    end
    return ready
end

local Score
Score = function(guid)
    local r = results[guid]
    if not (r and r.state == "reading" and r.who) then return end
    -- An item without data would count as nothing: it is asked for and waited for a little
    if not ItemsReady(r.setup) and r.tries < ITEM_TRIES then
        r.tries = r.tries + 1
        C_Timer.After(1, function() Score(guid) end)
        return
    end
    local who = r.who
    -- the player's tank mode for tanks (Survival or damage), single target for the others
    local mode = GSI_StatWeights:ResolveActiveMode(who.class, who.spec, "ST")
    local ok, score = pcall(GSI_OptimizationEngine.EvaluateFor, GSI_OptimizationEngine, who, r.setup, who.spec, mode)
    local now = GetTime()
    if not ok or type(score) ~= "number" then
        -- err: why, for /dump GSI_InspectScore:GetResult(UnitGUID("mouseover"))
        Store(guid, { state = "lost", at = now, retryAt = now + RETRY_AFTER, err = tostring(score) })
    else
        local okColor, quality = pcall(GSI_ScoreColor.OfSetup, GSI_ScoreColor, r.setup, score, who.spec, mode, who)
        quality = okColor and quality or nil
        Store(guid, { state = "done", at = now, score = score, class = who.class, spec = who.spec, quality = quality,
            color = quality and { GSI_ScoreColor:RGB(quality) } })
    end
    Render(guid, false)
end

local function Lost(guid, r)
    local now = GetTime()
    r.state, r.at, r.retryAt = "lost", now, now + RETRY_AFTER
    Render(guid, false)
end

-- Reads the inspected player's gear and talents, then scores them
local Read
Read = function(guid)
    local r = results[guid]
    if not (r and r.state == "reading") then return end
    local unit = UnitFor(guid)
    -- The client holds the answer to the last request only: after one for someone else it is theirs
    if not unit or (lastTarget and lastTarget ~= guid) then return Lost(guid, r) end

    local links, unlinked = {}, false
    for _, slot in ipairs(GSI_ClassicData.EQUIP_SLOTS) do
        local link = GetInventoryItemLink(unit, slot)
        if type(link) == "string" then
            links[slot] = link
        elseif GetInventoryItemID(unit, slot) then
            unlinked = true
        end
    end
    if unlinked and r.tries < LINK_TRIES then
        r.tries = r.tries + 1
        C_Timer.After(0.5, function() Read(guid) end)
        return
    end
    -- An item the client still has no link for counts without its enchantments
    local setup = {}
    for _, slot in ipairs(GSI_ClassicData.EQUIP_SLOTS) do
        local link = links[slot]
        if not link then
            local id = GetInventoryItemID(unit, slot)
            link = id and ("item:" .. id)
        end
        if link then setup[slot] = { link = link, source = "inspect", slot = slot } end
    end

    local _, class = UnitClass(unit)
    if type(class) ~= "string" or not (GSI_ClassicData.Classes and GSI_ClassicData.Classes[class]) then
        return Lost(guid, r)
    end
    local talents = GSI_TalentIntegration:ReadInspectSnapshot(class)
    local tree = talents and GSI_StatWeights:LeadTree(talents.pointsByTree)
    if not tree then
        r.state, r.at = "notalents", GetTime()
        Render(guid, false)
        return
    end
    local level = tonumber(UnitLevel(unit)) or 0
    if level < 1 then
        -- higher than can be shown ("??"): the highest level
        level = (type(GetMaxPlayerLevel) == "function" and GetMaxPlayerLevel()) or 60
    end
    local raceName, race = UnitRace(unit)
    r.who = {
        class = class, level = level, race = race, raceName = raceName, talents = talents,
        spec = GSI_StatWeights:SpecForTree(class, tree, class == "DRUID" and FeralRole(unit) or nil),
    }
    r.setup, r.tries = setup, 0
    Score(guid)
end

-- ---------------------------------------------------------------
-- Requests
-- ---------------------------------------------------------------
local function CheckAnswer(guid, at)
    local r = results[guid]
    if r and r.state == "asked" and r.at == at then Lost(guid, r) end
end

local function Ask(guid, unit, now)
    Store(guid, { state = "asked", at = now })
    lastAny, lastTarget = now, guid
    local ok = pcall(NotifyInspect, unit)
    if not ok then return Lost(guid, results[guid]) end
    C_Timer.After(ANSWER_WAIT, function() CheckAnswer(guid, now) end)
end

local Tick
Tick = function()
    armed = false
    local guid = want
    -- The cursor moved on or the feature went off: forget it; the next tooltip asks again
    if not guid or not IsOn() or tipGUID ~= guid or not (GameTooltip and GameTooltip:IsShown()) then
        want = nil
        return
    end
    local now = GetTime()
    local r = Current(guid, now)
    if r and not (r.state == "lost" and now >= (r.retryAt or 0)) then
        want = nil
        return
    end
    local unit = UnitFor(guid)
    local readyAt = math.max(wantSince + DWELL, lastAny + MIN_GAP)
    -- Combat, the inspect window or the distance can pass while the player is still hovered: look again soon
    if not CanAsk(unit, guid) or not InRange(unit) then readyAt = math.max(readyAt, now + RECHECK) end
    if readyAt > now then
        armed = true
        C_Timer.After(readyAt - now, Tick)
        return
    end
    want = nil
    Ask(guid, unit, now)
end

local function Want(guid, now)
    if want ~= guid then want, wantSince = guid, now end
    if not armed then
        armed = true
        C_Timer.After(DWELL, Tick)
    end
end

-- Every inspect request, whoever makes it, also while the feature is off: the pacing counts them all, and the
-- client then holds that player's answer
local function OnNotifyInspect(unit)
    lastAny = GetTime()
    local g = type(unit) == "string" and not IsSecret(unit) and UnitGUID(unit)
    lastTarget = (type(g) == "string" and not IsSecret(g)) and g or nil
end

-- INSPECT_READY: the client holds the answer for that player
function M:OnInspectReady(guid)
    if not IsOn() or type(guid) ~= "string" or IsSecret(guid) then return end
    local now = GetTime()
    local r = Current(guid, now)
    local asked = r and r.state == "asked"
    -- Someone else's inspect of a player not hovered is theirs alone
    if not asked and guid ~= tipGUID and guid ~= want then return end
    -- A read is on its way (one answer comes as a burst of events), or there is a result already
    if r and (r.state == "reading" or r.state == "done" or r.state == "notalents") then return end
    Store(guid, { state = "reading", at = now, tries = 0 })
    if want == guid then want = nil end
    C_Timer.After(READ_SETTLE, function() Read(guid) end)
end

-- ---------------------------------------------------------------
-- The unit tooltip
-- ---------------------------------------------------------------
-- The player GameTooltip shows now: their GUID and unit token, or nil for anything else (an NPC, oneself)
local function TooltipPlayer(tip)
    local ok, _, unit = pcall(tip.GetUnit, tip)
    if not ok or type(unit) ~= "string" or IsSecret(unit) then return nil end
    if not UnitIsPlayer(unit) or UnitIsUnit(unit, "player") then return nil end
    local guid = UnitGUID(unit)
    if type(guid) ~= "string" or IsSecret(guid) then return nil end
    return guid, unit
end

-- The post-call of every unit tooltip (TooltipDataProcessor)
function M:OnUnitTooltip(tip)
    if tip ~= GameTooltip or not IsOn() then return end
    local guid, unit = TooltipPlayer(tip)
    if tipGUID ~= guid then tipLine = nil end
    tipGUID = guid
    if not guid then return end
    local now = GetTime()
    local r = Current(guid, now)
    if r and not (r.state == "lost" and now >= (r.retryAt or 0)) then
        Render(guid, true)
        return
    end
    -- Not asked yet: the timer decides when
    if CanAsk(unit, guid) and InRange(unit) then
        Render(guid, true, WAITING)
        Want(guid, now)
    end
end

-- A result, for the checks (tools/check/ui.lua)
function M:GetResult(guid)
    return results[guid]
end

-- Forgets the scores kept, after a setting they were made with changed: the next hover asks for the gear again
function M:ResetScores()
    for guid, r in pairs(results) do
        if r.state == "done" then results[guid] = nil end
    end
end

-- Starts or stops listening, after the setting changed (on or off)
function M:Apply()
    if not events then return end
    if IsOn() then
        events:RegisterEvent("INSPECT_READY")
    else
        events:UnregisterEvent("INSPECT_READY")
        want = nil
    end
end

function M:Initialize()
    if self._initialized then return end
    self._initialized = true
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, function(tip)
            pcall(M.OnUnitTooltip, M, tip)
        end)
    elseif GameTooltip and GameTooltip.HasScript and GameTooltip:HasScript("OnTooltipSetUnit") then
        GameTooltip:HookScript("OnTooltipSetUnit", function(tip) pcall(M.OnUnitTooltip, M, tip) end)
    end
    if GameTooltip and GameTooltip.HookScript then
        GameTooltip:HookScript("OnHide", ForgetTooltip)
        if GameTooltip:HasScript("OnTooltipCleared") then GameTooltip:HookScript("OnTooltipCleared", ForgetTooltip) end
    end
    if hooksecurefunc and NotifyInspect then hooksecurefunc("NotifyInspect", OnNotifyInspect) end
    events = CreateFrame("Frame")
    events:SetScript("OnEvent", function(_, _, guid) M:OnInspectReady(guid) end)
    self:Apply()
end
