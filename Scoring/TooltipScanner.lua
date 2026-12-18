-- ============================================================
-- GearSetImprover - TooltipScanner.lua (WoW Forever 1.60.1)
-- Tooltip stat & weapon DPS/speed parser: client GlobalStrings patterns
-- (any language: WoW Forever's own TOOLTIP_ITEM_STAT_* Equip lines, then the
-- ITEM_MOD_* formats) first, EN/DE and RU text patterns as the fallback.
-- ============================================================

GSI_TooltipScanner = GSI_TooltipScanner or {}
-- ============================================================
-- GearSetImprover - ItemScore.lua (WoW Forever)
-- Core equipment scoring engine for WoW Forever.
-- Implements equivalency-point formulas and tiered caps (v2.2).
-- ============================================================

GSI_ItemScore = GSI_ItemScore or {}

local INVSLOT_MAINHAND = _G.INVSLOT_MAINHAND or 16
local INVSLOT_OFFHAND  = _G.INVSLOT_OFFHAND or 17
local INVSLOT_RANGED   = _G.INVSLOT_RANGED or 18

local function IsShieldTankSpec(class, specIndex)
    return (class == "WARRIOR" and specIndex == 3) or (class == "PALADIN" and specIndex == 2)
end

local GetItemInfo = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo or function() return nil end
local GetItemInfoInstant = (C_Item and C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant or function() return nil end
local GetItemStatsFn = (C_Item and C_Item.GetItemStats) or _G.GetItemStats

-- Item stats by ID for clients in a language the text parsers do not read
local LFID = LibStub and LibStub("LibForeverItemData-1.0", true)
local TEXT_PARSED_LOCALES = { enUS = true, enGB = true, deDE = true, ruRU = true }

local EQUIP_SLOTS_ALL = { 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18 }
local RESIST_MAP = {
    Fire = "FireResist",
    Nature = "NatureResist",
    Frost = "FrostResist",
    Shadow = "ShadowResist",
    Arcane = "ArcaneResist",
}
local SPELL_SCHOOL_STATS = {
    SpellPower = true,
    ArcaneSpellPower = true,
    FireSpellPower = true,
    FrostSpellPower = true,
    ShadowSpellPower = true,
    NatureSpellPower = true,
    HolySpellPower = true,
}
local WEAPON_SKILL_SUBCLASS = {
    AXE      = { [0] = true, [1] = true },
    BOW      = { [2] = true },
    GUN      = { [3] = true },
    MACE     = { [4] = true, [5] = true },
    POLEARM  = { [6] = true },
    SWORD    = { [7] = true, [8] = true },
    STAFF    = { [10] = true },
    FIST     = { [13] = true },
    DAGGER   = { [15] = true },
    THROWN   = { [16] = true },
    CROSSBOW = { [18] = true },
    WAND     = { [19] = true },
}
local RANGED_WEAPON_SKILL_TYPES = {
    BOW = true,
    GUN = true,
    CROSSBOW = true,
    THROWN = true,
    WAND = true,
}

-- WoW Forever returns internal Level-60 rating values from GetItemStats() while tooltips
-- display flat percentages/skills; prefer tooltip parsing and use these divisors as fallback.
local RATING_API_KEYS = {
    ITEM_MOD_CRIT_RATING_SHORT          = { stat = "Crit",               divisor = 14.0 },
    ITEM_MOD_CRIT_RATING                = { stat = "Crit",               divisor = 14.0 },
    ITEM_MOD_CRIT_MELEE_RATING_SHORT    = { stat = "Crit",               divisor = 14.0 },
    ITEM_MOD_CRIT_MELEE_RATING          = { stat = "Crit",               divisor = 14.0 },
    ITEM_MOD_CRIT_RANGED_RATING_SHORT   = { stat = "Crit",               divisor = 14.0 },
    ITEM_MOD_CRIT_RANGED_RATING         = { stat = "Crit",               divisor = 14.0 },
    ITEM_MOD_CRIT_SPELL_RATING_SHORT    = { stat = "Crit",               divisor = 14.0 },
    ITEM_MOD_CRIT_SPELL_RATING          = { stat = "Crit",               divisor = 14.0 },
    ITEM_MOD_HIT_RATING_SHORT           = { stat = "Hit",                divisor = 10.0 },
    ITEM_MOD_HIT_RATING                 = { stat = "Hit",                divisor = 10.0 },
    ITEM_MOD_HIT_MELEE_RATING_SHORT     = { stat = "Hit",                divisor = 10.0 },
    ITEM_MOD_HIT_MELEE_RATING           = { stat = "Hit",                divisor = 10.0 },
    ITEM_MOD_HIT_RANGED_RATING_SHORT    = { stat = "Hit",                divisor = 10.0 },
    ITEM_MOD_HIT_RANGED_RATING          = { stat = "Hit",                divisor = 10.0 },
    ITEM_MOD_HIT_SPELL_RATING_SHORT     = { stat = "Hit",                divisor = 10.0 },
    ITEM_MOD_HIT_SPELL_RATING           = { stat = "Hit",                divisor = 10.0 },
    ITEM_MOD_HASTE_RATING_SHORT         = { stat = "Haste",              divisor = 10.0 },
    ITEM_MOD_HASTE_RATING               = { stat = "Haste",              divisor = 10.0 },
    ITEM_MOD_HASTE_MELEE_RATING_SHORT   = { stat = "Haste",              divisor = 10.0 },
    ITEM_MOD_HASTE_MELEE_RATING         = { stat = "Haste",              divisor = 10.0 },
    ITEM_MOD_HASTE_RANGED_RATING_SHORT  = { stat = "Haste",              divisor = 10.0 },
    ITEM_MOD_HASTE_RANGED_RATING        = { stat = "Haste",              divisor = 10.0 },
    ITEM_MOD_HASTE_SPELL_RATING_SHORT   = { stat = "Haste",              divisor = 10.0 },
    ITEM_MOD_HASTE_SPELL_RATING         = { stat = "Haste",              divisor = 10.0 },
    ITEM_MOD_DODGE_RATING_SHORT         = { stat = "Dodge",              divisor = 12.0 },
    ITEM_MOD_DODGE_RATING               = { stat = "Dodge",              divisor = 12.0 },
    ITEM_MOD_PARRY_RATING_SHORT         = { stat = "Parry",              divisor = 15.0 },
    ITEM_MOD_PARRY_RATING               = { stat = "Parry",              divisor = 15.0 },
    ITEM_MOD_BLOCK_RATING_SHORT         = { stat = "Block",              divisor = 5.0 },
    ITEM_MOD_BLOCK_RATING               = { stat = "Block",              divisor = 5.0 },
    ITEM_MOD_DEFENSE_SKILL_RATING_SHORT = { stat = "Defense",            divisor = 1.0 },
    ITEM_MOD_DEFENSE_SKILL_RATING       = { stat = "Defense",            divisor = 1.0 },
    ITEM_MOD_EXPERTISE_RATING_SHORT     = { stat = "AvoidanceReduction", divisor = 10.0 },
    ITEM_MOD_EXPERTISE_RATING           = { stat = "AvoidanceReduction", divisor = 10.0 },
}

local ParsedStatsCache = {}
local ParsedStatsMetaCache = {}
local ScoreCache = {}
local WeaponInfoCache = {}
local ItemIDCache = {}
local PlayerTotalsCache = {}
local _scanTooltip = nil
local _scanTooltipLeft = {}

local function EnsureScanTooltip()
    if not _scanTooltip then
        _scanTooltip = CreateFrame("GameTooltip", "GSI_ScanTooltip", nil, "GameTooltipTemplate")
        _scanTooltip:SetOwner(WorldFrame or UIParent, "ANCHOR_NONE")
    end
end

local function SetScanTooltipHyperlink(itemLink)
    _scanTooltip:SetHyperlink(itemLink)
end

local function GetTooltipLine(tip, idx)
    local left = _scanTooltipLeft[idx]
    if left == nil then
        left = _G[tip:GetName() .. "TextLeft" .. idx] or false
        _scanTooltipLeft[idx] = left
    end
    return left and left:GetText() or nil
end

local function ExtractItemID(itemLink)
    if type(itemLink) ~= "string" then return nil end
    local cached = ItemIDCache[itemLink]
    if cached ~= nil then
        return cached ~= false and cached or nil
    end
    local id = itemLink:match("item:(%d+)")
    ItemIDCache[itemLink] = id or false
    return id
end

local function CleanNumber(str)
    if not str then return 0 end
    str = str:gsub("%%", ""):gsub("%s+", "")
    str = str:gsub("%.$", "") -- Strip trailing sentence period (e.g. "by 5.")
    if str:find(",") and not str:find("%.") then
        str = str:gsub(",", "%.")
    else
        str = str:gsub(",", "")
    end
    return tonumber(str) or 0
end

-- string.lower only folds ASCII. Fold Cyrillic (UTF-8 D0 90..D0 AF, Ё) and the
-- German capital umlauts too, so localized tooltip lines can be matched in lower case.
local UTF8_LOWER = {}
do
    local char = string.char
    for i = 0, 31 do
        local upper = char(0xD0, 0x90 + i)
        UTF8_LOWER[upper] = (i < 16) and char(0xD0, 0xB0 + i) or char(0xD1, 0x80 + i - 16)
    end
    UTF8_LOWER[char(0xD0, 0x81)] = char(0xD1, 0x91) -- Ё
    UTF8_LOWER[char(0xC3, 0x84)] = char(0xC3, 0xA4) -- Ä
    UTF8_LOWER[char(0xC3, 0x96)] = char(0xC3, 0xB6) -- Ö
    UTF8_LOWER[char(0xC3, 0x9C)] = char(0xC3, 0xBC) -- Ü
end

local function LowerUTF8(s)
    s = s:lower()
    s = s:gsub("\208[\129\144-\175]", UTF8_LOWER)
    s = s:gsub("\195[\132\150\156]", UTF8_LOWER)
    return s
end
GSI_ItemScore.LowerUTF8 = LowerUTF8

-- ------------------------------------------------------------
-- Russian tooltip lines (ruRU). The EN/DE scraper below never matches them,
-- so on a Russian client everything GetItemStats leaves out was lost.
-- Wording as on the Forever ruRU client, e.g.
--   "Броня: 85", "+10 к ловкости", "Если на персонаже: +16 к силе атаки.",
--   "Если на персонаже: повышает вероятность критического удара на 0.5%.",
--   "Если на персонаже: усиливает творимое исцеление максимум на 11 ед., а урон
--    от магических эффектов и заклинаний – максимум на 4 ед.",
--   "Если на персонаже: восстанавливает 4 ед. маны раз в 5 сек."
-- l is the line folded with LowerUTF8. As in the EN/DE scraper, a stat the
-- API already reported is not added again. Returns found, universalSpellPower.
-- ------------------------------------------------------------
local RU_NUM = "([%d%.,]+)"
local RU_RESIST = {
    { "огню", "FireResist" },
    { "силам природы", "NatureResist" }, { "природ", "NatureResist" },
    { "магии льда", "FrostResist" }, { "льду", "FrostResist" }, { "холод", "FrostResist" },
    { "темной магии", "ShadowResist" }, { "тёмной магии", "ShadowResist" }, { "тьме", "ShadowResist" },
    { "тайной магии", "ArcaneResist" }, { "тайн", "ArcaneResist" },
}
local RU_SCHOOL = {
    { "огн", "FireSpellPower" }, { "льд", "FrostSpellPower" }, { "холод", "FrostSpellPower" },
    { "темн", "ShadowSpellPower" }, { "тёмн", "ShadowSpellPower" }, { "тьм", "ShadowSpellPower" },
    { "природ", "NatureSpellPower" }, { "тайн", "ArcaneSpellPower" }, { "свет", "HolySpellPower" },
}

local function ParseRussianLine(l, stats, apiFound)
    -- Requirements, durability, set bonuses, on-use effects and procs are not item stats
    if l:find("требуется") or l:find("прочность") or l:find("классы:") or l:find("^%(%d+%)")
       or l:find("^комплект") or l:find("использование:") or l:find("при попадании")
       or l:find("цена продажи") then
        return false, false
    end

    local found, universal = false, false
    local function Add(stat, str)
        if not str then return end
        if not apiFound[stat] then
            stats[stat] = (stats[stat] or 0) + CleanNumber(str)
        end
        found = true
    end

    -- Armor (base armor line or bonus armor; largest value wins as in EN/DE)
    local arm = l:match("^броня:?%s*" .. RU_NUM) or l:match("%+" .. RU_NUM .. " к броне")
    if arm then
        local v = CleanNumber(arm)
        if v > (stats.Armor or 0) then stats.Armor = v end
        found = true
    end

    -- Primary stats ("к силе атаки" is attack power, not strength)
    Add("Stamina", l:match("%+" .. RU_NUM .. " к выносливости"))
    Add("Agility", l:match("%+" .. RU_NUM .. " к ловкости"))
    Add("Intellect", l:match("%+" .. RU_NUM .. " к интеллекту"))
    Add("Spirit", l:match("%+" .. RU_NUM .. " к духу"))
    for num, rest in l:gmatch("%+" .. RU_NUM .. " к силе(%S*%s*%S*)") do
        if not rest:find("^%s*атаки") then Add("Strength", num) end
    end
    local all = l:match("%+" .. RU_NUM .. " ко всем характеристикам")
    if all then
        for _, k in ipairs({ "Stamina", "Agility", "Strength", "Intellect", "Spirit" }) do Add(k, all) end
    end

    -- Attack power: ranged, feral forms, plain (versus creature types are situational)
    if l:find("силе атаки") or l:find("силу атаки") or l:find("сила атаки") then
        local num = l:match("%+" .. RU_NUM .. " к силе атаки") or l:match("сил%S* атаки.-на " .. RU_NUM)
        if l:find("дальнего боя") then
            Add("RangedAttackPower", num)
        elseif l:find("в облике") then
            Add("FeralAttackPower", num)
        elseif not l:find("против") then
            Add("AttackPower", num)
        end
    end

    -- Percent combat stats
    if l:find("%%") then
        if l:find("снижает") and (l:find("уклон") or l:find("парир")) then
            -- Expertise: "снижает вероятность того, что ваши атаки будут парированы / от них уклонятся"
            Add("AvoidanceReduction", l:match("на " .. RU_NUM .. "%%"))
        elseif l:find("критическ") then
            Add("Crit", l:match("критическ.-на " .. RU_NUM .. "%%") or l:match("%+" .. RU_NUM .. "%% к критическ"))
        elseif l:find("попадани") or l:find("меткост") then
            Add("Hit", l:match("на " .. RU_NUM .. "%%") or l:match("%+" .. RU_NUM .. "%% к меткости"))
        elseif l:find("уклон") then
            Add("Dodge", l:match("на " .. RU_NUM .. "%%"))
        elseif l:find("парир") then
            Add("Parry", l:match("на " .. RU_NUM .. "%%"))
        elseif l:find("блок") and not l:find("показател") then
            Add("Block", l:match("на " .. RU_NUM .. "%%"))
        elseif l:find("скорость") and not l:find("передвиж") and not l:find("бега") and not l:find("сек")
               and not l:find("верхов") then
            Add("Haste", l:match("скорость.-на " .. RU_NUM .. "%%"))
        end
    end

    -- Defense skill, block value, weapon skill
    Add("Defense", l:match("навык%S* защиты.-на " .. RU_NUM) or l:match("%+" .. RU_NUM .. " к защите")
        or l:match("повышает защиту на " .. RU_NUM))
    Add("FlatWeaponDamage", l:match("%+" .. RU_NUM .. " к урону оружием"))
    Add("BlockValue", l:match("показател%S* блокировани.-на " .. RU_NUM)
        or l:match("%+" .. RU_NUM .. " к показателю блокирования") or l:match("^блок:?%s*" .. RU_NUM))
    local ws = l:match("навык%S* владения.-на " .. RU_NUM)
    if ws then
        Add("WeaponSkill", ws)
        if l:find("топор") then stats.WeaponSkillType = "AXE"
        elseif l:find("меч") then stats.WeaponSkillType = "SWORD"
        elseif l:find("кинжал") then stats.WeaponSkillType = "DAGGER"
        elseif l:find("дробящ") or l:find("булав") then stats.WeaponSkillType = "MACE"
        else stats.WeaponSkillType = "ALL" end
    end
    -- Forever's Feral Combat skill, the weapon skill of Cat and Bear Form: "Повышает силу зверя на 1."
    -- (not "силу атаки ... в облике зверя", Feral Attack Power)
    local fws = not l:find("атак") and (l:match("силу зверя.-на " .. RU_NUM) or l:match("сила зверя.-на " .. RU_NUM)
        or l:match("силы зверя.-на " .. RU_NUM) or l:match("%+" .. RU_NUM .. " к силе зверя"))
    if fws then
        Add("WeaponSkill", fws)
        stats.WeaponSkillType = "FERAL"
    end

    -- Spell power family
    local sp = l:match("урон и силу исцеления.-максимум на " .. RU_NUM)
        or l:match("урон и усиливает исцеление.-максимум на " .. RU_NUM)
        or l:match("урон от заклинаний и силу исцеления.-максимум на " .. RU_NUM)
    if sp then
        Add("SpellPower", sp)
        universal = true
    else
        Add("HealingPower", l:match("исцелени%S* максимум на " .. RU_NUM) or l:match("%+" .. RU_NUM .. " к силе исцеления")
            or l:match("силу исцеления.-максимум на " .. RU_NUM))
        local dmg = l:match("урон от магических эффектов и заклинаний.-максимум на " .. RU_NUM)
            or l:match("%+" .. RU_NUM .. " к силе заклинаний")
        if dmg then
            Add("SpellPower", dmg)
        elseif l:find("урон") and l:find("максимум на") and not l:find("исцелен") then
            local v = l:match("максимум на " .. RU_NUM)
            for _, s in ipairs(RU_SCHOOL) do
                if l:find(s[1]) then
                    stats[s[2]] = (stats[s[2]] or 0) + CleanNumber(v)
                    found = true
                    break
                end
            end
        end
    end
    Add("SpellPenetration", l:match("сопротивлени.-целей.-на " .. RU_NUM)
        or l:match("игнорируют " .. RU_NUM .. " ед%. сопротивлени"))

    -- Regeneration
    Add("MP5", l:match(RU_NUM .. " ед%. маны раз в 5 сек") or l:match(RU_NUM .. " маны в 5 сек"))
    Add("HP5", l:match(RU_NUM .. " ед%. здоровья раз в 5 сек") or l:match(RU_NUM .. " здоровья в 5 сек"))

    -- Resistances
    local rv, rest = l:match("%+" .. RU_NUM .. " к сопротивлению (.*)")
    if not rv then rest, rv = l:match("сопротивлени%S* (.-) на " .. RU_NUM) end
    if rv and rest then
        if rest:find("всем") then
            for _, k in ipairs({ "FireResist", "NatureResist", "FrostResist", "ShadowResist", "ArcaneResist" }) do Add(k, rv) end
        else
            for _, r in ipairs(RU_RESIST) do
                if rest:find(r[1]) then Add(r[2], rv) break end
            end
        end
    end

    return found, universal
end
GSI_ItemScore.ParseRussianLine = ParseRussianLine

-- ------------------------------------------------------------
-- Locale-independent matching from the client's own GlobalStrings
-- (ITEM_MOD_STAMINA = "%c%s Stamina", DURABILITY_TEMPLATE = "Durability %d / %d", ...).
-- The tooltip is built from these same format strings, so turning them into Lua
-- patterns matches the lines on any client language. Each global is looked up
-- with _G at runtime and may be missing; every pattern is built once (lazily),
-- lower-cased with LowerUTF8 like the tooltip text, and validated with pcall.
-- The EN/DE scraper and ParseRussianLine stay as the fallback for lines that
-- none of these patterns handles (equip-effect free text has no global string).
-- ------------------------------------------------------------
local FMT_NUM = "\1NUM" -- argument marker: capture as a number
local FMT_STR = "\1STR" -- argument marker: capture as text
local NUM_CAPTURE = "([%d][%d%.,]*)"
-- A number argument as the tooltip shows it: Forever's green regeneration
-- stats carry a sign the format does not ("Restores +8 mana per 5 sec.",
-- deDE "Stellt alle 5 Sek. +8 Mana wieder her.")
local NUM_ARG = "%+?" .. NUM_CAPTURE

local function EscapePattern(s)
    return (s:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"))
end

local function NormalizeTooltipText(s)
    s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    s = LowerUTF8(s)
    return s:match("^%s*(.-)%s*$") or s
end

local function CommonPrefix(list)
    local p = list[1] or ""
    for k = 2, #list do
        local s = list[k]
        local n = 0
        while n < #p and n < #s and p:byte(n + 1) == s:byte(n + 1) do n = n + 1 end
        p = p:sub(1, n)
    end
    return p
end

-- Counts the format specifiers inside a grammar code such as "|3-6(%s)".
local function CountFormatArgs(s)
    local n = 0
    for conv in s:gmatch("%%[%d%$]*[%-%+ #0]*%d*%.?%d*([%a%%])") do
        if conv ~= "%" then n = n + 1 end
    end
    return n
end

-- Turns a printf-style format string into a Lua pattern.
-- opts.subs[argIndex] = FMT_NUM | FMT_STR | literal text (argument index as in
-- printf, positional "%2$d" respected); %d/%i/%u/%f/%g/%e capture numbers,
-- %c captures the sign, %s is skipped (".-") unless opts.numericS or a sub says otherwise.
-- opts.anchor: "start" (always "^") or "value" ("^" when the format begins with a value).
-- opts.anchorEnd, opts.keepStop (the closing "." is required, else optional),
-- opts.needPercent (format must contain a literal "%%"),
-- opts.numCount (exact number of number captures).
-- Returns { pat, caps = { {kind, arg}, ... }, sorted = capture indices by argument } or nil.
local function FormatToPattern(fmt, opts)
    if type(fmt) ~= "string" or fmt == "" then return nil end
    opts = opts or {}
    local subs = opts.subs or {}
    local s = NormalizeTooltipText(fmt)
    if s == "" then return nil end
    if opts.needPercent and not s:find("%%%%") then return nil end

    local out, caps = {}, {}
    local literalLen, numCount, seq = 0, 0, 0
    local i, len = 1, #s

    local function Literal(text)
        if text ~= "" then
            -- a space may be missing or doubled ("+8 精神" / "+8精神")
            out[#out + 1] = (EscapePattern(text):gsub("%s+", "%%s*"))
            literalLen = literalLen + #(text:gsub("%s", ""))
        end
    end
    local function Capture(kind, argIdx, pat)
        caps[#caps + 1] = { kind = kind, arg = argIdx }
        out[#out + 1] = pat
        if kind == "num" then numCount = numCount + 1 end
    end
    local function Argument(argIdx, conv)
        local sub = subs[argIdx]
        if type(sub) == "string" and sub ~= FMT_NUM and sub ~= FMT_STR then
            out[#out + 1] = EscapePattern(NormalizeTooltipText(sub))
        elseif conv == "c" then
            Capture("sign", argIdx, "([%+%-]?)")
        elseif sub == FMT_NUM or conv == "d" or conv == "i" or conv == "u" or conv == "f"
            or conv == "g" or conv == "e" or (conv == "s" and opts.numericS and sub ~= FMT_STR) then
            Capture("num", argIdx, NUM_ARG)
        elseif sub == FMT_STR then
            Capture("str", argIdx, FMT_STR) -- resolved after the loop
        else
            out[#out + 1] = ".-"
        end
    end

    while i <= len do
        local c = s:sub(i, i)
        if c == "%" then
            local posStr, conv, nextI = s:match("^%%(%d*%$?)[%-%+ #0]*%d*%.?%d*([%a%%])()", i)
            if not conv then
                Literal("%")
                i = i + 1
            elseif conv == "%" then
                Literal("%")
                i = nextI
            else
                local argIdx
                if posStr:sub(-1) == "$" then
                    argIdx = tonumber(posStr:sub(1, -2)) or (seq + 1)
                else
                    seq = seq + 1
                    argIdx = seq
                end
                Argument(argIdx, conv)
                i = nextI
            end
        elseif c == "$" and s:sub(i + 1, i + 1) == "l" and s:find(";", i + 2, true) then
            -- spell-text plural "$lpoint:points;" (frFR) -> shared stem plus any word characters
            local semi = s:find(";", i + 2, true)
            local alts = {}
            for a in s:sub(i + 2, semi - 1):gmatch("[^:]+") do alts[#alts + 1] = a end
            Literal(CommonPrefix(alts))
            out[#out + 1] = "[^%s%d]*"
            i = semi + 1
        elseif c == "|" then
            local code = s:sub(i + 1, i + 1)
            local consumed = false
            if code == "4" then
                -- plural "|4singular:plural;" -> shared stem plus any word characters
                local semi = s:find(";", i + 2, true)
                if semi then
                    local alts = {}
                    for a in s:sub(i + 2, semi - 1):gmatch("[^:]+") do alts[#alts + 1] = a end
                    Literal(CommonPrefix(alts))
                    out[#out + 1] = "[^%s%d]*"
                    i = semi + 1
                    consumed = true
                end
            elseif code == "3" then
                -- declension "|3-6(%s)": the inflected word differs from the argument
                local _, e = s:find("^|3%-%d+%b()", i)
                if e then
                    local inner = s:sub(i, e)
                    local n = CountFormatArgs(inner)
                    if n == 1 then
                        local innerPos = inner:match("%%(%d+)%$")
                        local argIdx = innerPos and tonumber(innerPos) or (seq + 1)
                        if not innerPos then seq = seq + 1 end
                        local sub = subs[argIdx]
                        if sub == FMT_STR then
                            Capture("str", argIdx, FMT_STR)
                        elseif sub == FMT_NUM then
                            Capture("num", argIdx, NUM_ARG)
                        else
                            out[#out + 1] = ".-"
                        end
                    else
                        seq = seq + n
                        out[#out + 1] = ".-"
                    end
                    i = e + 1
                    consumed = true
                end
            elseif code == "2" then
                -- French elision "|2 %s" ("de X" / "d'X")
                out[#out + 1] = ".-"
                i = i + 2
                if s:sub(i, i) == " " then i = i + 1 end
                consumed = true
            elseif code:find("%d") then
                -- other grammar codes ("|1a;b;", Korean particles ...)
                local _, e = s:find("^|%d[^;]*;[^;]*;", i)
                if e then
                    out[#out + 1] = ".-"
                    i = e + 1
                    consumed = true
                end
            elseif code == "n" then
                out[#out + 1] = "%s*"
                i = i + 2
                consumed = true
            end
            if not consumed then
                Literal("|")
                i = i + 1
            end
        else
            Literal(c)
            i = i + 1
        end
    end

    -- A format that is nothing but placeholders would match any line
    if literalLen < 2 then return nil end
    if opts.numCount and numCount ~= opts.numCount then return nil end
    -- Text capture: lazy in the middle, greedy when nothing follows it
    for k = 1, #out do
        if out[k] == FMT_STR then
            out[k] = (k == #out) and "(.+)" or "(.-)"
        end
    end

    local pat = table.concat(out)
    -- the closing full stop may be left out ("... cada 5 s"), unless the caller needs it
    if pat:sub(-2) == "%." and not opts.keepStop then pat = pat .. "?" end
    local anchor = opts.anchor
    if anchor == "start" or (anchor == "value" and (s:find("^%%") or s:find("^[%+%-]%%"))) then
        pat = "^" .. pat
    end
    if opts.anchorEnd then pat = pat .. "$" end
    if not pcall(string.find, "", pat) then return nil end

    local sorted = {}
    for k = 1, #caps do sorted[k] = k end
    table.sort(sorted, function(a, b)
        if caps[a].arg ~= caps[b].arg then return caps[a].arg < caps[b].arg end
        return a < b
    end)
    return { pat = pat, caps = caps, sorted = sorted }
end
GSI_ItemScore.FormatToPattern = FormatToPattern

-- Matches a normalized line; returns nil or { nums = {...}, strs = {...}, sign = 1|-1 }
-- with numbers and text in argument order.
local function MatchTemplate(t, l)
    if not t then return nil end
    local ok, c1, c2, c3, c4, c5 = pcall(string.match, l, t.pat)
    if not ok or c1 == nil then return nil end
    local raw = { c1, c2, c3, c4, c5 }
    local res = { nums = {}, strs = {}, sign = 1 }
    for _, k in ipairs(t.sorted) do
        local v = raw[k]
        local kind = t.caps[k].kind
        if kind == "num" then
            res.nums[#res.nums + 1] = v
        elseif kind == "str" then
            res.strs[#res.strs + 1] = v
        elseif kind == "sign" and v == "-" then
            res.sign = -1
        end
    end
    return res
end
GSI_ItemScore.MatchTemplate = MatchTemplate

local GLOBAL_SKIP_DEFS = {
    -- Lines that carry numbers but are never item stats
    { "DURABILITY_TEMPLATE" }, { "ITEM_MIN_LEVEL" }, { "ITEM_LEVEL" }, { "ITEM_REQ_SKILL" },
    { "ITEM_REQ_REPUTATION" }, { "ITEM_CLASSES_ALLOWED" }, { "ITEM_RACES_ALLOWED" },
    { "ITEM_SET_BONUS" }, { "ITEM_SET_BONUS_GRAY" }, { "ITEM_SET_NAME", anchorEnd = true },
    { "ENCHANTED_TOOLTIP_LINE" }, { "ITEM_SOCKET_BONUS" }, { "ITEM_UNIQUE_MULTIPLE" },
    { "ITEM_SPELL_CHARGES" }, { "ITEM_SPELL_TRIGGER_ONUSE" }, { "ITEM_SPELL_TRIGGER_ONPROC" },
}

-- First match wins per line, so specific wordings come before general ones.
-- Each is matched from the start of the line's text (after "Equip:");
-- percent = only when the client's text is a flat percentage (never a raw rating).
local GLOBAL_STAT_DEFS = {
    { "ITEM_MOD_FERAL_ATTACK_POWER", "FeralAttackPower" },
    { "ITEM_MOD_RANGED_ATTACK_POWER", "RangedAttackPower" },
    { "ITEM_MOD_ATTACK_POWER", "AttackPower" },
    { "ITEM_MOD_SPELL_HEALING_DONE", "HealingPower" },
    { "ITEM_MOD_SPELL_DAMAGE_DONE", "SpellPower" },
    { "ITEM_MOD_SPELL_POWER", "SpellPower", universal = true },
    { "ITEM_MOD_SPELL_PENETRATION", "SpellPenetration" },
    { "ITEM_MOD_MANA_REGENERATION", "MP5" },
    { "ITEM_MOD_HEALTH_REGENERATION", "HP5" },
    { "ITEM_MOD_HEALTH_REGEN", "HP5" },
    { "ITEM_MOD_BLOCK_VALUE", "BlockValue" },
    { "ITEM_MOD_CRIT_MELEE_RATING", "Crit", percent = true },
    { "ITEM_MOD_CRIT_RANGED_RATING", "Crit", percent = true },
    { "ITEM_MOD_CRIT_SPELL_RATING", "Crit", percent = true },
    { "ITEM_MOD_CRIT_RATING", "Crit", percent = true },
    { "ITEM_MOD_HIT_MELEE_RATING", "Hit", percent = true },
    { "ITEM_MOD_HIT_RANGED_RATING", "Hit", percent = true },
    { "ITEM_MOD_HIT_SPELL_RATING", "Hit", percent = true },
    { "ITEM_MOD_HIT_RATING", "Hit", percent = true },
    { "ITEM_MOD_HASTE_RATING", "Haste", percent = true },
    { "ITEM_MOD_DODGE_RATING", "Dodge", percent = true },
    { "ITEM_MOD_PARRY_RATING", "Parry", percent = true },
    { "ITEM_MOD_BLOCK_RATING", "Block", percent = true },
    { "ITEM_MOD_EXPERTISE_RATING", "AvoidanceReduction", percent = true },
    { "ITEM_MOD_STAMINA", "Stamina" },
    { "ITEM_MOD_AGILITY", "Agility" },
    { "ITEM_MOD_STRENGTH", "Strength" },
    { "ITEM_MOD_INTELLECT", "Intellect" },
    { "ITEM_MOD_SPIRIT", "Spirit" },
    { "ITEM_MOD_MANA", "Mana" },
    { "ARMOR_TEMPLATE", "Armor", max = true },
    { "ITEM_MOD_EXTRA_ARMOR", "Armor", max = true },
    { "SHIELD_BLOCK_TEMPLATE", "BlockValue" },
}

local RESIST_SCHOOL_STATS = {
    [2] = "FireResist", [3] = "NatureResist", [4] = "FrostResist", [5] = "ShadowResist", [6] = "ArcaneResist",
}
local RESIST_ALL_STATS = { "FireResist", "NatureResist", "FrostResist", "ShadowResist", "ArcaneResist" }

-- WoW Forever writes an item's stats as Equip lines from formats of its own,
-- TOOLTIP_ITEM_STAT_<NAME>_INCREASE / _DECREASE, in every language of its
-- client: "Equip: +%1$d Attack Power.", deDE "Anlegen: Verbessert Eure
-- Trefferchance um %1$.1f%%.", koKR "착용 효과: 전투력이 %1$d만큼 증가합니다.".
-- They are matched whole (from "Equip:" to the closing full stop) before the
-- ITEM_MOD formats, so these lines read the same in any language. Lines that
-- carry no stat GSI scores are recognised and left out: effects against one
-- kind of foe (Overrides score the known ones by item ID), spell penetration
-- of a single school, profession skills.
local FOREVER_STAT_DEFS = {
    { "ATTACK_POWER", "AttackPower" }, { "RANGED_ATTACK_POWER", "RangedAttackPower" },
    { "ARMOR_PENETRATION", "ArmorPenetration" }, { "ARMOR", "Armor", max = true },
    { "BLOCK_CHANCE", "Block" }, { "BLOCK_VALUE", "BlockValue" },
    { "CRIT_PERCENT", "Crit" }, { "HIT_PERCENT", "Hit" }, { "HASTE_PCT", "Haste" },
    { "DODGE_PCT", "Dodge" }, { "PARRY_PCT", "Parry" }, { "EXPERTISE_PCT", "AvoidanceReduction" },
    { "DEFENSE", "Defense" }, { "HEALTH_REGEN", "HP5" }, { "MANA_REGEN", "MP5" },
    { "SPELL_POWER", "SpellPower", universal = true },
    { "SPELL_DAMAGE", "SpellPower" }, { "SPELL_HEALING", "HealingPower" },
    { "ARCANE_DAMAGE", "ArcaneSpellPower" }, { "FIRE_DAMAGE", "FireSpellPower" },
    { "FROST_DAMAGE", "FrostSpellPower" }, { "HOLY_DAMAGE", "HolySpellPower" },
    { "NATURE_DAMAGE", "NatureSpellPower" }, { "SHADOW_DAMAGE", "ShadowSpellPower" },
    { "SPELL_PENETRATION", "SpellPenetration" }, { "WEAPON_DAMAGE", "FlatWeaponDamage" },
    { "SPELL_RESISTANCE_ALL_SCHOOLS", all = RESIST_ALL_STATS },
    { "SKILL_AXES", "WeaponSkill", skill = "AXE" }, { "SKILL_BOWS", "WeaponSkill", skill = "BOW" },
    { "SKILL_CROSSBOWS", "WeaponSkill", skill = "CROSSBOW" }, { "SKILL_DAGGERS", "WeaponSkill", skill = "DAGGER" },
    { "SKILL_FIST_WEAPONS", "WeaponSkill", skill = "FIST" }, { "SKILL_GUNS", "WeaponSkill", skill = "GUN" },
    { "SKILL_MACES", "WeaponSkill", skill = "MACE" }, { "SKILL_POLEARMS", "WeaponSkill", skill = "POLEARM" },
    { "SKILL_STAVES", "WeaponSkill", skill = "STAFF" }, { "SKILL_SWORDS", "WeaponSkill", skill = "SWORD" },
    { "SKILL_THROWN_WEAPONS", "WeaponSkill", skill = "THROWN" }, { "SKILL_WANDS", "WeaponSkill", skill = "WAND" },
}
local FOREVER_SKIP_NAMES = {}
for _, foe in ipairs({ "BEAST", "DEMON", "DRAGONKIN", "ELEMENTAL", "GIANT", "HUMANOID", "MECHANICAL", "UNDEAD" }) do
    FOREVER_SKIP_NAMES[#FOREVER_SKIP_NAMES + 1] = "AP_VS_" .. foe
    FOREVER_SKIP_NAMES[#FOREVER_SKIP_NAMES + 1] = "SD_VS_" .. foe
end
for _, school in ipairs({ "ARCANE", "FIRE", "FROST", "NATURE", "SHADOW" }) do
    FOREVER_SKIP_NAMES[#FOREVER_SKIP_NAMES + 1] = school .. "_PENETRATION"
end
for _, skill in ipairs({ "ALCHEMY", "BLACKSMITHING", "COOKING", "DUAL_WIELDING", "ENCHANTING", "ENGINEERING",
                         "FIRST_AID", "FISHING", "HERBALISM", "JEWELCRAFTING", "LEATHERWORKING", "MINING",
                         "SKINNING", "TAILORING" }) do
    FOREVER_SKIP_NAMES[#FOREVER_SKIP_NAMES + 1] = "SKILL_" .. skill
end

-- One TOOLTIP_ITEM_STAT format as a matcher (sign -1 for _DECREASE); its
-- closing full stop is required (see MatchStatTemplate)
local function ForeverStatMatcher(key, sign, numCount)
    local t = FormatToPattern(_G["TOOLTIP_ITEM_STAT_" .. key], { anchor = "start", keepStop = true, numCount = numCount })
    if t then t.sign = sign end
    return t
end

-- A stat format matched from the start of the text: it must take all of it,
-- or end on a full stop with another sentence after it ("+14 Attack Power.
-- This effect is tripled in Forest and Grassland areas."). So "Restores 9
-- mana per 5 sec to your Imp." and "+150 Attack Power against Demons." are
-- no match for "Restores %s mana per 5 sec." and "+%1$d Attack Power.".
local function MatchStatTemplate(t, l)
    if not t then return nil end
    local ok, s, e = pcall(string.find, l, t.pat)
    if not ok or not s then return nil end
    -- the "." of "1.0%" is no full stop: ruRU words a block chance ("... щитом
    -- на 1.0%.") like its block value ("... щитом на %1$d.")
    if l:find("^%.%d", e) then return nil end
    if e < #l and l:sub(e, e) ~= "." and l:sub(e - 2, e) ~= "\227\128\130" then -- "。"
        return nil
    end
    return MatchTemplate(t, l)
end

local _globalMatchers = nil

local function GetGlobalMatchers()
    if _globalMatchers then return _globalMatchers end
    local m = { skip = {}, forever = {}, stats = {}, resistSingle = nil, resistAll = nil, resistNamed = {},
                schoolNames = {}, dps = nil, speed = {} }

    for _, def in ipairs(GLOBAL_SKIP_DEFS) do
        local t = FormatToPattern(_G[def[1]], { anchor = "start", anchorEnd = def.anchorEnd })
        if t then m.skip[#m.skip + 1] = t end
    end

    -- WoW Forever's stat lines: the ones GSI leaves out first (they read like
    -- the plain ones plus "against Undead"), then healing and damage in one line
    for _, name in ipairs(FOREVER_SKIP_NAMES) do
        for _, dir in ipairs({ "_INCREASE", "_DECREASE" }) do
            local t = ForeverStatMatcher(name .. dir, 1)
            if t then
                t.skip = true
                m.forever[#m.forever + 1] = t
            end
        end
    end
    for _, heal in ipairs({ "INCREASE", "DECREASE" }) do
        for _, dmg in ipairs({ "INCREASE", "DECREASE" }) do
            local t = ForeverStatMatcher("SPELL_HEALING_" .. heal .. "_DAMAGE_" .. dmg, heal == "INCREASE" and 1 or -1, 2)
            if t then
                t.healDamage, t.sign2 = true, dmg == "INCREASE" and 1 or -1
                m.forever[#m.forever + 1] = t
            end
        end
    end
    for _, def in ipairs(FOREVER_STAT_DEFS) do
        for _, dir in ipairs({ "_INCREASE", "_DECREASE" }) do
            local t = ForeverStatMatcher(def[1] .. dir, dir == "_INCREASE" and 1 or -1, 1)
            if t then
                t.stat, t.max, t.all, t.skill, t.universal = def[2], def.max, def.all, def.skill, def.universal
                m.forever[#m.forever + 1] = t
            end
        end
    end

    -- Stat formats are matched from the start of the line's text, after "Equip:"
    -- (ScanGlobalStringLine): an effect against one kind of foe or in some areas
    -- puts words before them (koKR "언데드에 대한 전투력이 78만큼 증가합니다.",
    -- zhTW "在鬧鬼區域，每5秒恢復9點法力。"), and is no lasting stat.
    local equip = _G.ITEM_SPELL_TRIGGER_ONEQUIP
    if type(equip) == "string" and equip ~= "" then m.equipPrefix = NormalizeTooltipText(equip) end
    for _, def in ipairs(GLOBAL_STAT_DEFS) do
        local t = FormatToPattern(_G[def[1]], {
            numericS = true, numCount = 1, needPercent = def.percent, anchor = "start",
        })
        if t then
            t.stat, t.universal, t.max = def[2], def.universal, def.max
            m.stats[#m.stats + 1] = t
        end
    end

    -- Resistances: "%c%d %s Resistance" with the school name as text, "+%d to All Resistances"
    m.resistSingle = FormatToPattern(_G.ITEM_RESIST_SINGLE, {
        subs = { [2] = FMT_NUM, [3] = FMT_STR }, numCount = 1, anchor = "value",
    })
    m.resistAll = FormatToPattern(_G.ITEM_RESIST_ALL, { numericS = true, numCount = 1, anchor = "value" })
    for n, stat in pairs(RESIST_SCHOOL_STATS) do
        local names = {}
        -- DAMAGE_SCHOOLn counts from 1 (DAMAGE_SCHOOL5 is Frost, SPELL_SCHOOL5 Shadow): one more.
        -- With the same index Frost resistance was read as Shadow, Nature as Frost, and so on.
        for _, key in ipairs({ "SPELL_SCHOOL" .. n .. "_CAP", "SPELL_SCHOOL" .. n .. "_NAME",
                               "RESISTANCE" .. n .. "_NAME", "DAMAGE_SCHOOL" .. (n + 1) }) do
            local v = _G[key]
            if type(v) == "string" and v ~= "" then
                names[#names + 1] = NormalizeTooltipText(v)
            end
        end
        m.schoolNames[stat] = names
        -- "+10 Fire Resistance" built from the full resistance name
        local full = _G["RESISTANCE" .. n .. "_NAME"]
        if type(full) == "string" and full ~= "" then
            local pat = "^[%+%-]?" .. NUM_CAPTURE .. "%s+" .. EscapePattern(NormalizeTooltipText(full))
            if pcall(string.find, "", pat) then
                m.resistNamed[#m.resistNamed + 1] = {
                    pat = pat, stat = stat, caps = { { kind = "num", arg = 1 } }, sorted = { 1 },
                }
            end
        end
    end

    -- Weapon DPS "(%.1f damage per second)" and speed ("Speed 2.60" / "Speed %.2f")
    m.dps = FormatToPattern(_G.DPS_TEMPLATE, { numericS = true, numCount = 1 })
    for _, key in ipairs({ "WEAPON_SPEED", "SPEED" }) do
        local g = _G[key]
        if type(g) == "string" and g ~= "" then
            local t
            if g:find("%", 1, true) then
                t = FormatToPattern(g, { numericS = true, numCount = 1, anchor = "start" })
            else
                local pat = "^" .. EscapePattern(NormalizeTooltipText(g)) .. "%s*:?%s*" .. NUM_CAPTURE
                if #NormalizeTooltipText(g) >= 2 and pcall(string.find, "", pat) then
                    t = { pat = pat, caps = { { kind = "num", arg = 1 } }, sorted = { 1 } }
                end
            end
            if t then m.speed[#m.speed + 1] = t end
        end
    end

    _globalMatchers = m
    return m
end

local function ResistStatForName(m, name)
    if type(name) ~= "string" then return nil end
    name = name:match("^%s*(.-)%s*$")
    if not name or #name < 2 then return nil end
    -- the school's own name first; a part of a name only when nothing matches whole
    for stat, names in pairs(m.schoolNames) do
        for _, cand in ipairs(names) do
            if cand == name then return stat end
        end
    end
    for stat, names in pairs(m.schoolNames) do
        for _, cand in ipairs(names) do
            if (#name >= 3 and cand:find(name, 1, true)) or (#cand >= 3 and name:find(cand, 1, true)) then
                return stat
            end
        end
    end
    return nil
end

-- Handles one raw tooltip line with the GlobalStrings patterns.
-- Returns handled (skip the EN/DE/RU fallback for this line), found, universalSpellPower.
local function ScanGlobalStringLine(line, stats, apiFound)
    local m = GetGlobalMatchers()
    local l = NormalizeTooltipText(line)
    if l == "" then return false, false, false end

    for _, t in ipairs(m.skip) do
        local ok, hit = pcall(string.find, l, t.pat)
        if ok and hit then return true, false, false end
    end

    local function Add(stat, value)
        if stats[stat] == nil then return end
        if not apiFound[stat] then
            stats[stat] = stats[stat] + value
        end
    end

    for _, t in ipairs(m.forever) do
        local r = MatchStatTemplate(t, l)
        if r and r.nums[1] then
            if t.skip then return true, false, false end
            local v = CleanNumber(r.nums[1]) * t.sign
            if t.healDamage then
                local dv = CleanNumber(r.nums[2] or "0") * t.sign2
                Add("HealingPower", v)
                Add("SpellPower", dv)
                return true, true, dv > 0 and dv == v
            elseif t.all then
                for _, stat in ipairs(t.all) do Add(stat, v) end
            elseif t.max then
                if v > (stats[t.stat] or 0) then stats[t.stat] = v end
            else
                Add(t.stat, v)
                if t.skill then stats.WeaponSkillType = t.skill end
            end
            return true, true, t.universal == true
        end
    end

    local body = l
    local prefix = m.equipPrefix
    if prefix and l:sub(1, #prefix) == prefix then
        body = l:sub(#prefix + 1):match("^%s*(.-)$") or l
    end

    for _, t in ipairs(m.stats) do
        local r = MatchStatTemplate(t, body)
        if r and r.nums[1] then
            local v = CleanNumber(r.nums[1]) * r.sign
            if t.max then
                if v > (stats[t.stat] or 0) then stats[t.stat] = v end
            else
                Add(t.stat, v)
            end
            return true, true, t.universal == true
        end
    end

    local r = MatchTemplate(m.resistAll, l)
    if r and r.nums[1] then
        local v = CleanNumber(r.nums[1]) * r.sign
        for _, stat in ipairs(RESIST_ALL_STATS) do Add(stat, v) end
        return true, true, false
    end
    r = MatchTemplate(m.resistSingle, l)
    if r and r.nums[1] then
        local stat = ResistStatForName(m, r.strs[1])
        if stat then
            Add(stat, CleanNumber(r.nums[1]) * r.sign)
            return true, true, false
        end
    end
    for _, t in ipairs(m.resistNamed) do
        r = MatchTemplate(t, l)
        if r and r.nums[1] then
            Add(t.stat, CleanNumber(r.nums[1]))
            return true, true, false
        end
    end

    return false, false, false
end
GSI_ItemScore.ScanGlobalStringLine = ScanGlobalStringLine

-- Checks if an item is currently equipped by the player (prevents cap double-addition)
local function IsItemCurrentlyEquipped(itemLink, targetSlotID)
    local itemID = ExtractItemID(itemLink)
    if not itemID then return false, nil end

    if targetSlotID then
        local eqLink = GetInventoryItemLink("player", targetSlotID)
        if eqLink and ExtractItemID(eqLink) == itemID then
            return true, targetSlotID
        end
        return false, nil
    end

    local slots = (GSI_ClassicData and GSI_ClassicData.EQUIP_SLOTS) or EQUIP_SLOTS_ALL
    for _, slotID in ipairs(slots) do
        local eqLink = GetInventoryItemLink("player", slotID)
        if eqLink and ExtractItemID(eqLink) == itemID then
            return true, slotID
        end
    end
    return false, nil
end

-- Checks if an equipLoc represents a melee weapon or ranged slot
function GSI_ItemScore:IsWeapon(equipLoc)
    return equipLoc == "INVTYPE_WEAPON"
        or equipLoc == "INVTYPE_2HWEAPON"
        or equipLoc == "INVTYPE_WEAPONMAINHAND"
        or equipLoc == "INVTYPE_WEAPONOFFHAND"
end

function GSI_ItemScore:IsRanged(equipLoc)
    return equipLoc == "INVTYPE_RANGED"
        or equipLoc == "INVTYPE_RANGEDRIGHT"
        or equipLoc == "INVTYPE_THROWN"
end

-- Extracts weapon DPS and attack speed from the item tooltip
function GSI_ItemScore:GetWeaponInfo(itemLink)
    if WeaponInfoCache[itemLink] then return WeaponInfoCache[itemLink] end

    EnsureScanTooltip()
    _scanTooltip:ClearLines()
    local ok = pcall(SetScanTooltipHyperlink, itemLink)
    if not ok then return { dps = 0, speed = 2.0 } end

    local dps = 0
    local speed = 2.0

    -- DPS straight from the API (locale-independent); the tooltip is the fallback
    local apiStats = GetItemStatsFn and GetItemStatsFn(itemLink)
    local apiDps = apiStats and (apiStats.ITEM_MOD_DAMAGE_PER_SECOND_SHORT or apiStats.ITEM_MOD_DAMAGE_PER_SECOND)
    if type(apiDps) == "number" and apiDps > 0 then
        dps = apiDps
    end

    -- The speed sits in the right-hand text of the damage line ("Speed 3.60",
    -- ruRU "Скорость 3,60"), which the left-only scan never saw: read both.
    local tipName = _scanTooltip:GetName()
    local gm = GetGlobalMatchers()
    for i = 1, _scanTooltip:NumLines() do
        local left = GetTooltipLine(_scanTooltip, i)
        local rightObj = _G[tipName .. "TextRight" .. i]
        local right = rightObj and rightObj:IsShown() and rightObj:GetText() or nil
        for _, line in ipairs({ left or "", right or "" }) do
            if line:find("%d") then
                -- Client GlobalStrings first (DPS_TEMPLATE, WEAPON_SPEED / SPEED)
                local gl = NormalizeTooltipText(line)
                local gDps = MatchTemplate(gm.dps, gl)
                if gDps and gDps.nums[1] and dps == 0 then
                    dps = CleanNumber(gDps.nums[1])
                end
                local gSpeedFound = false
                for _, t in ipairs(gm.speed) do
                    local r = MatchTemplate(t, gl)
                    if r and r.nums[1] then
                        local v = CleanNumber(r.nums[1])
                        if v > 0 then
                            speed = v
                            gSpeedFound = true
                            break
                        end
                    end
                end

                -- EN/DE/RU text fallback
                local dpsStr = line:match("%(([%d,%.]+)%s*[Ss]chaden pro [Ss]ekunde%)")
                            or line:match("%(([%d,%.]+)%s*damage per second%)")
                            or line:match("%(([%d,%.]+)%s*ед%.%s*урона в секунду%)")
                            or line:match("%(([%d,%.]+)%s*[Dd][Pp][Ss]%)")
                            or line:match("([%d,%.]+)%s*[Dd][Pp][Ss]")
                if dpsStr and dps == 0 then
                    dps = CleanNumber(dpsStr)
                end

                local spdStr = line:match("[Gg]eschwindigkeit%s+([%d,%.]+)")
                            or line:match("[Tt]empo%s+([%d,%.]+)")
                            or line:match("[Ss]peed%s+([%d,%.]+)")
                            or line:match("Скорость%s+([%d,%.]+)")
                            or line:match("скорость%s+([%d,%.]+)")
                if spdStr and not gSpeedFound then
                    speed = CleanNumber(spdStr)
                end
            end
        end
    end

    local info = { dps = dps, speed = speed }
    if _scanTooltip:NumLines() >= 2 then
        WeaponInfoCache[itemLink] = info
    end
    return info
end

-- Sentences of an Equip line whose numbers are no lasting stat, cut before
-- the EN/DE and RU text fallbacks read the line (l is lower case):
--   against one kind of foe or on the wearer: "+150 Attack Power against
--     Demons", "Schaden gegen Untote um bis zu 85", "против нежити", "the hit
--     chance of Stun and Fear effects against you by 1%", "по вам";
--   lasting a while (procs): "... Spirit by 150 for 15 sec.", "15 Sek. lang",
--     "на 15 сек.", "с вероятностью 3%";
--   only in some areas or states (Forever): "Spirit by 16 in Cavernous or
--     Underground areas.", "in Höhlen oder im Untergrund", "в лесах и полях",
--     "в пустошах", "while affected by a Bleed", "während", "когда на вас";
--   with the off hand only ("to hit with Off Hand attacks by 2.0%", "mit der
--     Schildhand", "в левой руке"): no hit chance of the character;
--   for a pet: "9 mana per 5 sec to your Imp", "für Euren Wichtel", "бесу".
-- Before these were read as the item's own stats on the EN/DE/RU clients
-- only: the other languages take the stats by item ID (LibForeverItemData,
-- which leaves them out), so the same item scored differently by language.
-- Procs are scored by item ID (LibForeverTrinketData, Overrides) in every
-- language. A bonus on top ("+30 Attack Power, doubled against Mechanical
-- units", "This effect is tripled in Forest ... areas") keeps the base value.
local CONDITIONAL_MARKERS = {
    " against ", "when fighting", " gegen ", "против ", "нежит", "по вам",
    "for %d+ sec", "for %d+ min", "%d+ sek lang", "%d+ min lang", "на %d+ сек", "в течение %d+ сек",
    "с вероятностью", "с некоторой вероятностью", "chance on ",
    " areas", " while ", "gebiet", "grünland", "untergrund", "wüste", "städten", "während",
    "местност", "в лесах", "подземель", "пустын", "в пустошах", "на болотах", "в крепостях", "когда на вас",
    "with off hand attacks", "mit der schildhand", "в левой руке",
    "to your imp", "your pet", "wichtel", "вашему бес", "питомц",
}
local CONDITIONAL_SENTENCES = {}
for i, m in ipairs(CONDITIONAL_MARKERS) do CONDITIONAL_SENTENCES[i] = "[^%.]*" .. m .. "[^%.]*%.?" end

-- A sentence is cut as a whole, so a "." inside it must not look like its end.
-- Such a point is marked \1 while the line is cut.
-- Russian units are written with one: "максимум на 18 ед., а урон ...", "раз в
-- 5 сек. в лесах и полях". It ends the sentence only at the end of the line or
-- before a capital letter, so this needs the line before it is folded.
local function MarkRussianUnits(line)
    for _, unit in ipairs({ "ед", "сек", "мин" }) do
        line = line:gsub("(%d+ " .. unit .. ")%.()", function(text, pos)
            if not line:find("^%s*$", pos) and not line:find("^%s*\208[\129\144-\175]", pos) then return text .. "\1" end
        end)
    end
    return line
end

local function StripConditionalEffects(l)
    -- resistance lines ("Widerstand gegen ...", "сопротивление ... против") stay whole
    if not (l:find("resist") or l:find("widerstand") or l:find("сопротивлени") or l:find("устойчивост")) then
        -- a decimal point ("by 2.0%") and "Sek. lang" are no sentence ends
        l = l:gsub("(%d)%.(%d)", "%1\1%2"):gsub("(%d+ sek)%.", "%1"):gsub("(%d+ min)%. lang", "%1 lang")
        -- a multiplier on top of the base value goes, the base stays
        l = l:gsub(",%s*doubled[^%.]*", ""):gsub(",%s*tripled[^%.]*", "")
             :gsub(",%s*verdoppelt[^%.]*", ""):gsub(",%s*verdreifacht[^%.]*", "")
        for _, pat in ipairs(CONDITIONAL_SENTENCES) do
            l = l:gsub(pat, "")
        end
    end
    return (l:gsub("\1", "."))
end
GSI_ItemScore.StripConditionalEffects = StripConditionalEffects

-- Hit with ranged weapons only ("Improves your chance to hit with ranged
-- weapons by 3.0%.", "mit Fernkampfwaffen", "оружием дальнего боя"): no hit
-- chance of a character who fights in melee or with spells, so the sentence
-- is cut for every class but the hunter. WoW Forever has no stat format of its
-- own for it, so only the text fallbacks read it (l is lower case).
local RANGED_ONLY_SENTENCES = {}
for i, m in ipairs({ "with ranged weapons", "mit fernkampfwaffen", "оружием дальнего боя" }) do
    RANGED_ONLY_SENTENCES[i] = "[^%.]*" .. m .. "[^%.]*%.?"
end

local function StripRangedOnly(l)
    local class = GSI_ClassicData and GSI_ClassicData.GetPlayerClass and GSI_ClassicData:GetPlayerClass()
    if class == "HUNTER" then return l end
    l = l:gsub("(%d)%.(%d)", "%1\1%2")
    for _, pat in ipairs(RANGED_ONLY_SENTENCES) do
        l = l:gsub(pat, "")
    end
    return (l:gsub("\1", "."))
end

-- Parses all item stats from client API and tooltip text (bilingual DE & EN)
function GSI_ItemScore:GetParsedStats(itemLink)
    if not itemLink then return {} end
    if ParsedStatsCache[itemLink] then return ParsedStatsCache[itemLink] end

    local stats = {
        Strength = 0, Agility = 0, Stamina = 0, Intellect = 0, Spirit = 0,
        AttackPower = 0, RangedAttackPower = 0, FeralAttackPower = 0,
        SpellPower = 0, HealingPower = 0,
        ArcaneSpellPower = 0, FireSpellPower = 0, FrostSpellPower = 0,
        ShadowSpellPower = 0, NatureSpellPower = 0, HolySpellPower = 0,
        SpellPenetration = 0,
        Hit = 0, Crit = 0, Haste = 0, ArmorPenetration = 0,
        Mana = 0, MP5 = 0, HP5 = 0, Armor = 0,
        Defense = 0, Dodge = 0, Parry = 0, Block = 0, BlockValue = 0,
        WeaponSkill = 0, WeaponSkillType = nil, AvoidanceReduction = 0,
        FlatWeaponDamage = 0,
        FireResist = 0, NatureResist = 0, FrostResist = 0, ShadowResist = 0, ArcaneResist = 0
    }

    local foundAnyStat = false
    local hasUniversalSP = false
    local apiFoundStats = {}
    local apiRatingFallback = {}

    -- 1. Base stats from WoW API (when supported by client)
    -- Rating keys (Crit, Hit, Haste, Dodge, Parry, Block, Defense, Expertise) return internal
    -- Level-60 ratings rather than tooltip flat percentages, so defer them as converted fallback
    -- and let the tooltip parser read the authoritative flat values first.
    local apiStats = GetItemStatsFn and GetItemStatsFn(itemLink)
    if apiStats then
        for apiKey, value in pairs(apiStats) do
            if value and value > 0 then
                local ratingCfg = RATING_API_KEYS[apiKey]
                if ratingCfg then
                    apiRatingFallback[ratingCfg.stat] = (apiRatingFallback[ratingCfg.stat] or 0) + (value / ratingCfg.divisor)
                else
                    local mapped = GSI_Config.StatMap[apiKey]
                    if mapped and stats[mapped] ~= nil then
                        stats[mapped] = stats[mapped] + value
                        apiFoundStats[mapped] = true
                        foundAnyStat = true
                        if apiKey == "ITEM_MOD_SPELL_POWER" or apiKey == "ITEM_MOD_SPELL_POWER_SHORT" then
                            hasUniversalSP = true
                        end
                    end
                end
            end
        end
    end

    -- 2. Tooltip scraper for base stats, equip effects, and custom Forever lines
    EnsureScanTooltip()
    _scanTooltip:ClearLines()
    local ok = pcall(SetScanTooltipHyperlink, itemLink)
    local numLines = ok and _scanTooltip:NumLines() or 0

    if ok and numLines >= 2 then
        for i = 1, numLines do
            local line = GetTooltipLine(_scanTooltip, i)
            -- Any client language first: the client's own GlobalStrings patterns.
            -- A line they handle (a stat, or a requirement/durability/set/use line)
            -- skips the RU / EN-DE text fallback below, so nothing is counted twice.
            if line and line:find("%d") then
                local handled, gFound, gUniversal = ScanGlobalStringLine(line, stats, apiFoundStats)
                if gFound then foundAnyStat = true end
                if gUniversal then hasUniversalSP = true end
                if handled then line = nil end
            end
            -- Skip digit-free lines immediately to cut regex work
            if line and line:find("%d") and line:find("[\208\209]") then
                -- Cyrillic line: Russian client
                local l = StripRangedOnly(StripConditionalEffects(LowerUTF8(MarkRussianUnits(line))))
                local found, universal = ParseRussianLine(l, stats, apiFoundStats)
                if found then foundAnyStat = true end
                if universal then hasUniversalSP = true end
            elseif line and line:find("%d") then
                -- German spell texts count in "Punkt(e)": "13 Punkt(e) Feuerschaden", "4 Punkt(e) Mana"
                local l = StripRangedOnly(StripConditionalEffects((LowerUTF8(line):gsub("punkt%(e%)%s*", ""))))
                if not l:find("haltbarkeit") and not l:find("durability")
                   and not l:match("^%(%d+%)%s*set:") and not l:match("^set:")
                   and not l:match("^verzaubert:") and not l:match("^enchanted:")
                then
                    -- Armor vs Armor Penetration (never parse "ignore X armor" into defensive Armor)
                    if not l:find("ignor") and not l:find("penetration") and not l:find("durchschlag")
                       and not l:find("pierc") and not l:find("verringert") and not l:find("reduces")
                    then
                        local armStr = l:match("([%d%.,]+)%s+rüstung")
                                    or l:match("rüstung:?%s*([%d%.,]+)")
                                    or l:match("([%d%.,]+)%s+armor")
                                    or l:match("armor:?%s*([%d%.,]+)")
                        if armStr then
                            local armVal = CleanNumber(armStr)
                            if armVal > stats.Armor then stats.Armor = armVal end
                            foundAnyStat = true
                        end
                    elseif not l:find("chance") and not l:find("for %d+ sec") and not l:find("%d+ sek")
                           and not l:find("^use:") and not l:find("^benutzen:") and not l:find("%%")
                    then
                        local arpStr = l:match("attacks ignore%s+([%d%.,]+)%s+of your opponent.*armor")
                                    or l:match("ignore%s+([%d%.,]+)%s+.*armor")
                                    or l:match("armor penetration.*by%s+([%d%.,]+)")
                                    or l:match("%+?%s*([%d%.,]+)%s+armor penetration")
                                    or l:match("ignorier[etn]*%s+([%d%.,]+)%s+.*rüstung")
                                    or l:match("([%d%.,]+)%s+rüstung.*ignorier")
                                    or l:match("rüstungsdurchschlag.*um%s+([%d%.,]+)")
                                    or l:match("%+?%s*([%d%.,]+)%s+rüstungsdurchschlag")
                                    or l:match("rüstungsverringerung.*um%s+([%d%.,]+)")
                        if arpStr then
                            local v = CleanNumber(arpStr)
                            if not apiFoundStats.ArmorPenetration then
                                stats.ArmorPenetration = stats.ArmorPenetration + v
                            end
                            foundAnyStat = true
                        end
                    end

                    -- Stamina
                    local staStr = l:match("%+?%s*([%d%.,]+)%s+ausdauer")
                                or l:match("ausdauer.*um%s+([%d%.,]+)")
                                or l:match("%+?%s*([%d%.,]+)%s+stamina")
                                or l:match("stamina.*by%s+([%d%.,]+)")
                    if staStr then
                        local v = CleanNumber(staStr)
                        if not apiFoundStats.Stamina then
                            stats.Stamina = stats.Stamina + v
                        end
                        foundAnyStat = true
                    end

                    -- Agility
                    local agiStr = l:match("%+?%s*([%d%.,]+)%s+beweglichkeit")
                                or l:match("beweglichkeit.*um%s+([%d%.,]+)")
                                or l:match("%+?%s*([%d%.,]+)%s+agility")
                                or l:match("agility.*by%s+([%d%.,]+)")
                    if agiStr then
                        local v = CleanNumber(agiStr)
                        if not apiFoundStats.Agility then
                            stats.Agility = stats.Agility + v
                        end
                        foundAnyStat = true
                    end

                    -- Strength
                    local strStr = l:match("%+?%s*([%d%.,]+)%s+stärke")
                                or l:match("stärke.*um%s+([%d%.,]+)")
                                or l:match("%+?%s*([%d%.,]+)%s+strength")
                                or l:match("strength.*by%s+([%d%.,]+)")
                    if strStr then
                        local v = CleanNumber(strStr)
                        if not apiFoundStats.Strength then
                            stats.Strength = stats.Strength + v
                        end
                        foundAnyStat = true
                    end

                    -- Intellect
                    local intStr = l:match("%+?%s*([%d%.,]+)%s+intelligenz")
                                or l:match("intelligenz.*um%s+([%d%.,]+)")
                                or l:match("%+?%s*([%d%.,]+)%s+intellect")
                                or l:match("intellect.*by%s+([%d%.,]+)")
                    if intStr then
                        local v = CleanNumber(intStr)
                        if not apiFoundStats.Intellect then
                            stats.Intellect = stats.Intellect + v
                        end
                        foundAnyStat = true
                    end

                    -- Spirit
                    local spiStr = l:match("%+?%s*([%d%.,]+)%s+willenskraft")
                                or l:match("willenskraft.*um%s+([%d%.,]+)")
                                or l:match("%+?%s*([%d%.,]+)%s+spirit")
                                or l:match("spirit.*by%s+([%d%.,]+)")
                    if spiStr then
                        local v = CleanNumber(spiStr)
                        if not apiFoundStats.Spirit then
                            stats.Spirit = stats.Spirit + v
                        end
                        foundAnyStat = true
                    end

                    -- All Stats
                    local allVal = l:match("%+?%s*([%d%.,]+)%s+.*alle werte")
                                or l:match("alle werte.*%+?([%d%.,]+)")
                                or l:match("%+?%s*([%d%.,]+)%s+all stats")
                    if allVal then
                        local av = CleanNumber(allVal)
                        if not apiFoundStats.Stamina then stats.Stamina = stats.Stamina + av end
                        if not apiFoundStats.Agility then stats.Agility = stats.Agility + av end
                        if not apiFoundStats.Strength then stats.Strength = stats.Strength + av end
                        if not apiFoundStats.Intellect then stats.Intellect = stats.Intellect + av end
                        if not apiFoundStats.Spirit then stats.Spirit = stats.Spirit + av end
                        foundAnyStat = true
                    end

                    -- Defense
                    local defStr = l:match("verteidigung.*um%s+([%d%.,]+)")
                                or l:match("verteidigung%s*%+%s*([%d%.,]+)")
                                or l:match("%+?%s*([%d%.,]+)%s+verteidigung")
                                or l:match("defense.*by%s+([%d%.,]+)")
                                or l:match("defense%s*%+%s*([%d%.,]+)")
                                or l:match("%+?%s*([%d%.,]+)%s+defense")
                    if defStr then
                        local v = CleanNumber(defStr)
                        if not apiFoundStats.Defense then
                            stats.Defense = stats.Defense + v
                        end
                        foundAnyStat = true
                    end

                    -- Dodge (exclude offensive "reduces the chance ... dodged/ausgewichen")
                    if not l:find("verringert") and not l:find("reduces")
                       and not l:find("dodged") and not l:find("ausgewichen") and not l:find("parried")
                    then
                        local dgeStr = l:match("auszuweichen.*um%s+([%d%.,]+)%%")
                                    or l:match("ausweichen.*um%s+([%d%.,]+)%%")
                                    or l:match("ausweich.*um%s+([%d%.,]+)%%")
                                    or l:match("%+?%s*([%d%.,]+)%%%s+ausweichen")
                                    or l:match("dodge.*by%s+([%d%.,]+)%%")
                                    or l:match("%+?%s*([%d%.,]+)%%%s+dodge")
                        if dgeStr then
                            local v = CleanNumber(dgeStr)
                            if not apiFoundStats.Dodge then
                                stats.Dodge = stats.Dodge + v
                            end
                            foundAnyStat = true
                        end
                    end

                    -- Parry (exclude offensive "reduces the chance ... parried/pariert")
                    if not l:find("verringert") and not l:find("reduces")
                       and not l:find("parried") and not l:find("pariert")
                    then
                        local parStr = l:match("parieren.*um%s+([%d%.,]+)%%")
                                    or l:match("parier.*um%s+([%d%.,]+)%%")
                                    or l:match("%+?%s*([%d%.,]+)%%%s+parieren")
                                    or l:match("parry.*by%s+([%d%.,]+)%%")
                                    or l:match("%+?%s*([%d%.,]+)%%%s+parry")
                        if parStr then
                            local v = CleanNumber(parStr)
                            if not apiFoundStats.Parry then
                                stats.Parry = stats.Parry + v
                            end
                            foundAnyStat = true
                        end
                    end

                    -- Block
                    if not l:find("blockwert") and not l:find("block value") then
                        local blkStr = l:match("block.*um%s+([%d%.,]+)%%")
                                    or l:match("%+?%s*([%d%.,]+)%%%s+block")
                                    or l:match("block.*by%s+([%d%.,]+)%%")
                        if blkStr then
                            local v = CleanNumber(blkStr)
                            if not apiFoundStats.Block then
                                stats.Block = stats.Block + v
                            end
                            foundAnyStat = true
                        end
                    end

                    -- Block Value
                    local bvStr = l:match("blockwert.*um%s+([%d%.,]+)")
                               or l:match("%+?%s*([%d%.,]+)%s+blockwert")
                               or l:match("block value.*by%s+([%d%.,]+)")
                               or l:match("%+%s*([%d%.,]+)%s+block value")
                               or l:match("([%d%.,]+)%s+blocken$")
                               or l:match("([%d%.,]+)%s+block$")
                               or l:match("^([%d%.,]+)%s+block%s*$")
                               or l:match("^([%d%.,]+)%s+blocken%s*$")
                    if bvStr then
                        local v = CleanNumber(bvStr)
                        if not apiFoundStats.BlockValue then
                            stats.BlockValue = stats.BlockValue + v
                        end
                        foundAnyStat = true
                    end

                    -- Crit (Melee & Spell)
                    local critStr = l:match("kritisch.*um%s+([%d%.,]+)%%")
                                 or l:match("%+?%s*([%d%.,]+)%%%s+kritisch")
                                 or l:match("critical.*by%s+([%d%.,]+)%%")
                                 or l:match("%+?%s*([%d%.,]+)%%%s+crit")
                    if critStr then
                        local v = CleanNumber(critStr)
                        if not apiFoundStats.Crit then
                            stats.Crit = stats.Crit + v
                        end
                        foundAnyStat = true
                    end

                    -- Hit (guard against German "kritischen Treffer" matching "treffer.*um")
                    if not l:find("kritisch") and not l:find("critical") and not l:find("crit") then
                        local hitStr = l:match("treffe[rn]?.*um%s+([%d%.,]+)%%")
                                    or l:match("%+?%s*([%d%.,]+)%%%s+treffer")
                                    or l:match("hit.*by%s+([%d%.,]+)%%")
                                    or l:match("%+?%s*([%d%.,]+)%%%s+hit")
                        if hitStr then
                            local v = CleanNumber(hitStr)
                            if not apiFoundStats.Hit then
                                stats.Hit = stats.Hit + v
                            end
                            foundAnyStat = true
                        end
                    end

                    -- Haste (flat % attack/casting speed; exclude procs, durations, movement speed, raw weapon speed)
                    if not l:find("chance") and not l:find("for %d+ sec") and not l:find("%d+ sek")
                       and not l:find("^use:") and not l:find("^benutzen:")
                       and not l:find("movement") and not l:find("run speed") and not l:find("mount") and not l:find("swim")
                       and not l:find("bewegungs") and not l:find("lauftempo") and not l:find("reit")
                    then
                        local hasteStr = l:match("attack and casting speed.*by%s+([%d%.,]+)%%")
                                      or l:match("attack speed.*by%s+([%d%.,]+)%%")
                                      or l:match("spell casting speed.*by%s+([%d%.,]+)%%")
                                      or l:match("casting speed.*by%s+([%d%.,]+)%%")
                                      or l:match("haste.*by%s+([%d%.,]+)%%")
                                      or l:match("%+?%s*([%d%.,]+)%%%s+haste")
                                      or l:match("angriffs%-? und zaubertempo.*um%s+([%d%.,]+)%%")
                                      or l:match("angriffstempo.*um%s+([%d%.,]+)%%")
                                      or l:match("zaubertempo.*um%s+([%d%.,]+)%%")
                                      or l:match("tempo.*um%s+([%d%.,]+)%%")
                                      or l:match("%+?%s*([%d%.,]+)%%%s+tempo")
                        if hasteStr then
                            local v = CleanNumber(hasteStr)
                            if not apiFoundStats.Haste then
                                stats.Haste = stats.Haste + v
                            end
                            foundAnyStat = true
                        end
                    end

                    -- Attack Power (exclude Ranged AP)
                    if not l:find("distanz") and not l:find("ranged") then
                        local apStr = l:match("angriffskraft.*um%s+([%d%.,]+)")
                                   or l:match("%+?%s*([%d%.,]+)%s+angriffskraft")
                                   or l:match("attack power.*by%s+([%d%.,]+)")
                                   or l:match("%+?%s*([%d%.,]+)%s+attack power")
                        if apStr then
                            local v = CleanNumber(apStr)
                            if not apiFoundStats.AttackPower then
                                stats.AttackPower = stats.AttackPower + v
                            end
                            foundAnyStat = true
                        end
                    end

                    -- Ranged Attack Power
                    local rapStr = l:match("distanzangriffskraft.*um%s+([%d%.,]+)")
                                or l:match("%+?%s*([%d%.,]+)%s+distanzangriffskraft")
                                or l:match("ranged attack power.*by%s+([%d%.,]+)")
                                or l:match("%+?%s*([%d%.,]+)%s+ranged attack power")
                    if rapStr then
                        local v = CleanNumber(rapStr)
                        if not apiFoundStats.RangedAttackPower then
                            stats.RangedAttackPower = stats.RangedAttackPower + v
                        end
                        foundAnyStat = true
                    end

                    -- Feral Attack Power
                    local fapStr = l:match("angriffskraft in katzen.*um%s+([%d%.,]+)")
                                or l:match("%+?%s*([%d%.,]+)%s+angriffskraft in katzen")
                                or l:match("angriffskraft in bären.*um%s+([%d%.,]+)")
                                or l:match("attack power in cat.*by%s+([%d%.,]+)")
                                or l:match("%+?%s*([%d%.,]+)%s+attack power in cat")
                    if fapStr then
                        if not apiFoundStats.FeralAttackPower then
                            stats.FeralAttackPower = stats.FeralAttackPower + CleanNumber(fapStr)
                        end
                        foundAnyStat = true
                    end

                    -- Avoidance Reduction (% Expertise / reduces enemy dodge or parry chance)
                    local arStr = l:match("verringert die chance.*auszuweichen.*um%s+([%d%.,]+)%%")
                               or l:match("verringert die chance.*ausgewichen.*um%s+([%d%.,]+)%%")
                               or l:match("verringert die chance.*pariert.*um%s+([%d%.,]+)%%")
                               or l:match("verringert die chance.*ausweichen.*um%s+([%d%.,]+)%%")
                               or l:match("reduces chance to be dodged.*by%s+([%d%.,]+)%%")
                               or l:match("reduces the chance.*to dodge.*by%s+([%d%.,]+)%%")
                               or l:match("reduces the chance.*dodged.*by%s+([%d%.,]+)%%")
                               or l:match("reduces the chance.*parried.*by%s+([%d%.,]+)%%")
                               or l:match("waffenkunde.*um%s+([%d%.,]+)%%")
                               or l:match("%+?%s*([%d%.,]+)%%%s+waffenkunde")
                               or l:match("expertise.*by%s+([%d%.,]+)%%")
                               or l:match("%+?%s*([%d%.,]+)%%%s+expertise")
                    if arStr then
                        local v = CleanNumber(arStr)
                        if not apiFoundStats.AvoidanceReduction then
                            stats.AvoidanceReduction = stats.AvoidanceReduction + v
                        end
                        foundAnyStat = true
                    end

                    -- Weapon Skill (flat skill only, never % expertise or profession/level requirements)
                    if not l:find("%%") and not l:find("requires") and not l:find("benötigt") and not l:find("erfordert")
                       and not l:find("riding") and not l:find("reiten") and not l:find("fishing") and not l:find("angeln")
                       and not l:find("defense") and not l:find("verteidigung")
                       and not l:find("skinning") and not l:find("kürschner") and not l:find("mining") and not l:find("bergbau")
                       and not l:find("herbalism") and not l:find("kräuterkunde") and not l:find("engineering") and not l:find("ingenieurs")
                       and not l:find("lockpicking") and not l:find("schlossknacken") and not l:find("blacksmith") and not l:find("schmiede")
                       and not l:find("alchemy") and not l:find("alchimie") and not l:find("enchanting") and not l:find("verzauber")
                       and not l:find("tailoring") and not l:find("schneider") and not l:find("leatherwork") and not l:find("leder")
                       and not l:find("cooking") and not l:find("koch") and not l:find("first aid") and not l:find("erste hilfe")
                       and not l:find("stealth") and not l:find("verstohlenheit") and not l:find("disarm") and not l:find("entwaffn")
                    then
                        local wsStr = l:match("waffenfertigkeit.*um%s+([%d%.,]+)")
                                   or l:match("%+?%s*([%d%.,]+)%s+waffenfertigkeit")
                                   or l:match("fertigkeit mit .*um%s+([%d%.,]+)")
                                   or l:match("[a-zäöüß]+fertigkeit.*um%s+([%d%.,]+)")
                                   or l:match("%+?%s*([%d%.,]+)%s+[a-zäöüß]+fertigkeit")
                                   or l:match("waffenkunde.*um%s+([%d%.,]+)")
                                   or l:match("weapon skill.*by%s+([%d%.,]+)")
                                   or l:match("%+?%s*([%d%.,]+)%s+weapon skill")
                                   or l:match("skill with .*by%s+([%d%.,]+)")
                                   or l:match("%+?%s*([%d%.,]+)%s+[a-z]+%s+skill")
                                   or l:match("expertise.*by%s+([%d%.,]+)")
                        if not wsStr and (l:find("increased ") or l:find("erhöht ")) then
                            if l:find("crossbow") or l:find("bow") or l:find("gun") or l:find("thrown") or l:find("wand")
                               or l:find("fist") or l:find("polearm") or l:find("staff") or l:find("staves")
                               or l:find("axe") or l:find("sword") or l:find("dagger") or l:find("mace")
                               or l:find("armbrust") or l:find("armbrüste") or l:find("bogen") or l:find("bögen")
                               or l:find("schusswaffe") or l:find("gewehr") or l:find("wurfwaffe")
                               or l:find("zauberstab") or l:find("zauberstäbe")
                               or l:find("faustwaffe") or l:find("stangenwaffe") or l:find("stab") or l:find("stäbe")
                               or l:find("axt") or l:find("äxte") or l:find("schwert") or l:find("dolch")
                               or l:find("streitkolben") or l:find("kolben")
                            then
                                wsStr = l:match("increased%s+[a-z%-%s]+%+%s*([%d%.,]+)")
                                     or l:match("erhöht%s+[a-zäöüß%-%s]+%+%s*([%d%.,]+)")
                            end
                        end
                        -- Forever's Feral Combat skill, the weapon skill of Cat and Bear Form:
                        -- "Increased Feral Combat +1." / "Verbesserter Wilder Kampf +1."
                        local feralStr = l:match("feral combat%s*%+%s*([%d%.,]+)")
                                      or l:match("wilde[rnm]? kampf%s*%+%s*([%d%.,]+)")
                        if feralStr then wsStr = feralStr end
                        if wsStr then
                            local v = CleanNumber(wsStr)
                            if not apiFoundStats.WeaponSkill then
                                stats.WeaponSkill = stats.WeaponSkill + v
                            end
                            -- Specific weapon types MUST be checked before general "waffenfertigkeit"
                            -- (e.g. "schusswaffenfertigkeit" / "faustwaffenfertigkeit" contain "waffenfertigkeit")
                            if feralStr then
                                stats.WeaponSkillType = "FERAL"
                            elseif l:find("armbrust") or l:find("armbrüste") or l:find("crossbow") then
                                stats.WeaponSkillType = "CROSSBOW"
                            elseif l:find("bogen") or l:find("bögen") or l:find("bow") then
                                stats.WeaponSkillType = "BOW"
                            elseif l:find("schusswaffe") or l:find("gewehr") or l:find("gun") then
                                stats.WeaponSkillType = "GUN"
                            elseif l:find("wurfwaffe") or l:find("thrown") then
                                stats.WeaponSkillType = "THROWN"
                            elseif l:find("zauberstab") or l:find("zauberstäbe") or l:find("wand") then
                                stats.WeaponSkillType = "WAND"
                            elseif l:find("faustwaffe") or l:find("fist") then
                                stats.WeaponSkillType = "FIST"
                            elseif l:find("stangenwaffe") or l:find("polearm") then
                                stats.WeaponSkillType = "POLEARM"
                            elseif l:find("stab") or l:find("stäbe") or l:find("staff") or l:find("staves") then
                                stats.WeaponSkillType = "STAFF"
                            elseif l:find("axt") or l:find("äxte") or l:find("axe") then
                                stats.WeaponSkillType = "AXE"
                            elseif l:find("schwert") or l:find("schwerter") or l:find("sword") then
                                stats.WeaponSkillType = "SWORD"
                            elseif l:find("dolch") or l:find("dolche") or l:find("dagger") then
                                stats.WeaponSkillType = "DAGGER"
                            elseif l:find("streitkolben") or l:find("kolben") or l:find("mace") then
                                stats.WeaponSkillType = "MACE"
                            elseif l:find("waffenfertigkeit") or l:find("weapon skill")
                                or l:find("waffenkunde") or l:find("expertise")
                                or l:find("alle waffen") or l:find("all weapon")
                            then
                                stats.WeaponSkillType = "ALL"
                            else
                                stats.WeaponSkillType = "UNKNOWN"
                            end
                            foundAnyStat = true
                        end
                    end

                    -- Flat Weapon Damage (e.g. reworked Edgemaster's Handguards "+1 Weapon Damage")
                    local fwdStr = l:match("waffenschaden.*um%s+([%d%.,]+)")
                                or l:match("%+?%s*([%d%.,]+)%s+waffenschaden")
                                or l:match("weapon damage.*by%s+([%d%.,]+)")
                                or l:match("%+?%s*([%d%.,]+)%s+weapon damage")
                    if fwdStr and not l:find("dps") and not l:find("schaden pro sekunde") then
                        local v = CleanNumber(fwdStr)
                        if not apiFoundStats.FlatWeaponDamage then
                            stats.FlatWeaponDamage = stats.FlatWeaponDamage + v
                        end
                        foundAnyStat = true
                    end

                    -- Spell Penetration / Spell Piercing
                    local spenStr = l:match("increases spell piercing by%s+([%d%.,]+)")
                                 or l:match("spells pierce%s+([%d%.,]+)%s+magical resistance")
                                 or l:match("%+?%s*([%d%.,]+)%s+spell piercing")
                                 or l:match("%+?%s*([%d%.,]+)%s+spell pierce")
                                 or l:match("erhöht die zauberdurchdringung um%s+([%d%.,]+)")
                                 or l:match("zauber durchdringen%s+([%d%.,]+)%s+magiewiderstand")
                                 or l:match("%+?%s*([%d%.,]+)%s+zauberdurchdringung")
                                 or l:match("increases spell penetration by%s+([%d%.,]+)")
                                 or l:match("%+?%s*([%d%.,]+)%s+spell penetration")
                                 or l:match("decreases the magical resistances.*by%s+([%d%.,]+)")
                                 or l:match("erhöht den zauberdurchschlag um%s+([%d%.,]+)")
                                 or l:match("%+?%s*([%d%.,]+)%s+zauberdurchschlag")
                                 or l:match("zauber ignorieren%s+([%d%.,]+)%s+punkte der magiewiderstände")
                    if spenStr then
                        local v = CleanNumber(spenStr)
                        if not apiFoundStats.SpellPenetration then
                            stats.SpellPenetration = stats.SpellPenetration + v
                        end
                        foundAnyStat = true
                    end

                    -- Spell Power & Healing Power (handle dual-value lines first, then universal SP, pure SP, pure Heal)
                    local matchedDualSPHeal = false
                    local dualHealStr, dualDmgStr = l:match("heilung[^%d]*um bis zu%s+([%d%.,]+).-schaden[^%d]*um bis zu%s+([%d%.,]+)")
                    if not dualHealStr then
                        dualDmgStr, dualHealStr = l:match("schaden[^%d]*um bis zu%s+([%d%.,]+).-heilung[^%d]*um bis zu%s+([%d%.,]+)")
                    end
                    if not dualHealStr then
                        dualHealStr, dualDmgStr = l:match("healing done[^%d]*by up to%s+([%d%.,]+).-damage done[^%d]*by up to%s+([%d%.,]+)")
                    end
                    if not dualHealStr then
                        dualDmgStr, dualHealStr = l:match("damage done[^%d]*by up to%s+([%d%.,]+).-healing done[^%d]*by up to%s+([%d%.,]+)")
                    end
                    if not dualHealStr then
                        dualHealStr, dualDmgStr = l:match("increases healing[^%d]*by up to%s+([%d%.,]+).-damage[^%d]*by up to%s+([%d%.,]+)")
                    end
                    if not dualHealStr then
                        dualDmgStr, dualHealStr = l:match("increases damage[^%d]*by up to%s+([%d%.,]+).-healing[^%d]*by up to%s+([%d%.,]+)")
                    end

                    if dualHealStr and dualDmgStr then
                        local hv = CleanNumber(dualHealStr)
                        local dv = CleanNumber(dualDmgStr)
                        if not apiFoundStats.HealingPower then
                            stats.HealingPower = stats.HealingPower + hv
                        end
                        if not apiFoundStats.SpellPower then
                            stats.SpellPower = stats.SpellPower + dv
                        end
                        if dv > 0 and dv == hv then
                            hasUniversalSP = true
                        end
                        matchedDualSPHeal = true
                        foundAnyStat = true
                    end

                    if not matchedDualSPHeal then
                        -- Universal Spell Power ("Increases spell power" / "damage and healing") OR pure spell damage.
                        -- Pure German healing lines without "schaden" must NEVER parse into SpellPower or set hasUniversalSP.
                        local isUniversalLine = false
                        local spStr = l:match("schaden und [^%d]*heilung um bis zu%s+([%d%.,]+)")
                                   or l:match("heilung und [^%d]*schaden um bis zu%s+([%d%.,]+)")
                                   or l:match("zauberschaden und heilung um bis zu%s+([%d%.,]+)")
                                   or l:match("zaubermacht.*um%s+([%d%.,]+)")
                                   or l:match("%+?%s*([%d%.,]+)%s+zaubermacht")
                                   or l:match("damage and healing done by magical spells.*by up to%s+([%d%.,]+)")
                                   or l:match("spell damage and healing by up to%s+([%d%.,]+)")
                                   or l:match("increases spell power by%s+([%d%.,]+)")
                                   or l:match("spell power.*by%s+([%d%.,]+)")
                                   or l:match("%+?%s*([%d%.,]+)%s+spell power")
                        if spStr then
                            isUniversalLine = true
                        else
                            spStr = l:match("magische zauber und effekte.*schaden.*um bis zu%s+([%d%.,]+)")
                                 or l:match("zauber und magische effekte.*schaden.*um bis zu%s+([%d%.,]+)")
                                 or l:match("^zauberschaden um bis zu%s+([%d%.,]+)")
                                 or l:match("[^a-zäöüß]zauberschaden um bis zu%s+([%d%.,]+)")
                                 or l:match("damage done by magical spells.*by up to%s+([%d%.,]+)")
                                 or l:match("damage done by up to%s+([%d%.,]+).*magical spells")
                        end
                        if spStr then
                            local v = CleanNumber(spStr)
                            if not apiFoundStats.SpellPower then
                                stats.SpellPower = stats.SpellPower + v
                            end
                            if isUniversalLine then
                                hasUniversalSP = true
                            end
                            foundAnyStat = true
                        end

                        -- Pure Healing Power (exclude universal "damage and healing" / "spell power" lines)
                        if not isUniversalLine and not l:find("damage and healing") and not l:find("schaden und heilung")
                           and not l:find("heilung und schaden") and not l:find("spell power") and not l:find("zaubermacht")
                        then
                            local healStr = l:match("heilzauber erzielte heilung um bis zu%s+([%d%.,]+)")
                                         or l:match("erzielte heilung um bis zu%s+([%d%.,]+)")
                                         or l:match("verursachte heilung um bis zu%s+([%d%.,]+)")
                                         or l:match("gewirkte heilung um bis zu%s+([%d%.,]+)")
                                         or (not l:find("schaden") and l:match("heilung[^%d]*um bis zu%s+([%d%.,]+)"))
                                         or l:match("%+?%s*([%d%.,]+)%s+heilung")
                                         or l:match("healing done by spells[^%d]*by up to%s+([%d%.,]+)")
                                         or l:match("healing done by up to%s+([%d%.,]+)")
                                         or l:match("increases healing[^%d]*by up to%s+([%d%.,]+)")
                                         or l:match("increases healing[^%d]*by%s+([%d%.,]+)")
                                         or l:match("%+?%s*([%d%.,]+)%s+healing spells")
                            if healStr then
                                local v = CleanNumber(healStr)
                                if not apiFoundStats.HealingPower then
                                    stats.HealingPower = stats.HealingPower + v
                                end
                                foundAnyStat = true
                            end
                        end
                    end

                    -- MP5 (Mana per 5 seconds)
                    local mp5Str = l:match("alle 5 sek%.?%s+%+?([%d%.,]+)%s+mana")
                                or l:match("([%d%.,]+)%s+mana alle 5 sek")
                                or l:match("([%d%.,]+)%s+mana per 5 sec")
                                or l:match("([%d%.,]+)%s+mana every 5 sec")
                    if mp5Str then
                        local v = CleanNumber(mp5Str)
                        if not apiFoundStats.MP5 then
                            stats.MP5 = stats.MP5 + v
                        end
                        foundAnyStat = true
                    elseif not l:find("sek") and not l:find("sec") and not l:find("%%")
                           and not l:find("kosten") and not l:find("cost")
                    then
                        -- Flat Mana (+X Mana); not "Manatränke ... um 20%" or "Manakosten ... um 10"
                        local manaStr = l:match("%+?%s*([%d%.,]+)%s+mana")
                                     or l:match("mana.*um%s+([%d%.,]+)")
                        if manaStr then
                            local v = CleanNumber(manaStr)
                            if not apiFoundStats.Mana then
                                stats.Mana = stats.Mana + v
                            end
                            foundAnyStat = true
                        end
                    end

                    -- HP5 (Health per 5 seconds)
                    local hp5Str = l:match("alle 5 sek%.?%s+%+?([%d%.,]+)%s+gesundheit")
                                or l:match("gesundheit.*alle 5 sek%.?%s+([%d%.,]+)")
                                or l:match("([%d%.,]+)%s+gesundheit alle 5 sek")
                                or l:match("([%d%.,]+)%s+health per 5 sec")
                                or l:match("([%d%.,]+)%s+health every 5 sec")
                                or l:match("health.*per 5 sec.*([%d%.,]+)")
                                or l:match("restores ([%d%.,]+)%s+health every 5")
                                or l:match("([%d%.,]+)%s+hp per 5%s*s")
                    if hp5Str then
                        local v = CleanNumber(hp5Str)
                        if not apiFoundStats.HP5 then
                            stats.HP5 = stats.HP5 + v
                        end
                        foundAnyStat = true
                    end

                    -- Arcane Spell Power
                    local arcStr = l:match("arkanzauber.*um bis zu%s+([%d%.,]+)")
                                or l:match("arcane spells.*by up to%s+([%d%.,]+)")
                                or l:match("%+?%s*([%d%.,]+)%s+arkanzauberschaden")
                                or l:match("%+?%s*([%d%.,]+)%s+arcane spell damage")
                                or l:match("%+?%s*([%d%.,]+)%s+arcane spell power")
                                or l:match("%+%s*([%d%.,]+)%s+arcane damage")
                    if arcStr then
                        stats.ArcaneSpellPower = stats.ArcaneSpellPower + CleanNumber(arcStr)
                        foundAnyStat = true
                    end

                    -- Fire Spell Power
                    local fireStr = l:match("feuerzauber.*um bis zu%s+([%d%.,]+)")
                                 or l:match("fire spells.*by up to%s+([%d%.,]+)")
                                 or l:match("%+?%s*([%d%.,]+)%s+feuerzauberschaden")
                                 or l:match("%+?%s*([%d%.,]+)%s+feuermacht")
                                 or l:match("%+?%s*([%d%.,]+)%s+fire spell damage")
                                 or l:match("%+?%s*([%d%.,]+)%s+fire spell power")
                                 or l:match("%+%s*([%d%.,]+)%s+fire damage")
                    if fireStr then
                        stats.FireSpellPower = stats.FireSpellPower + CleanNumber(fireStr)
                        foundAnyStat = true
                    end

                    -- Frost Spell Power
                    local frostStr = l:match("frostzauber.*um bis zu%s+([%d%.,]+)")
                                  or l:match("frost spells.*by up to%s+([%d%.,]+)")
                                  or l:match("%+?%s*([%d%.,]+)%s+frostzauberschaden")
                                  or l:match("%+?%s*([%d%.,]+)%s+frostmacht")
                                  or l:match("%+?%s*([%d%.,]+)%s+frost spell damage")
                                  or l:match("%+?%s*([%d%.,]+)%s+frost spell power")
                                  or l:match("%+%s*([%d%.,]+)%s+frost damage")
                    if frostStr then
                        stats.FrostSpellPower = stats.FrostSpellPower + CleanNumber(frostStr)
                        foundAnyStat = true
                    end

                    -- Shadow Spell Power
                    local shadowStr = l:match("schattenzauber.*um bis zu%s+([%d%.,]+)")
                                   or l:match("shadow spells.*by up to%s+([%d%.,]+)")
                                   or l:match("%+?%s*([%d%.,]+)%s+schattenzauberschaden")
                                   or l:match("%+?%s*([%d%.,]+)%s+schattenmacht")
                                   or l:match("%+?%s*([%d%.,]+)%s+shadow spell damage")
                                   or l:match("%+?%s*([%d%.,]+)%s+shadow spell power")
                                   or l:match("%+%s*([%d%.,]+)%s+shadow damage")
                    if shadowStr then
                        stats.ShadowSpellPower = stats.ShadowSpellPower + CleanNumber(shadowStr)
                        foundAnyStat = true
                    end

                    -- Nature Spell Power
                    local natStr = l:match("naturzauber.*um bis zu%s+([%d%.,]+)")
                                or l:match("nature spells.*by up to%s+([%d%.,]+)")
                                or l:match("%+?%s*([%d%.,]+)%s+naturzauberschaden")
                                or l:match("%+?%s*([%d%.,]+)%s+nature spell damage")
                                or l:match("%+?%s*([%d%.,]+)%s+nature spell power")
                                or l:match("%+%s*([%d%.,]+)%s+nature damage")
                    if natStr then
                        stats.NatureSpellPower = stats.NatureSpellPower + CleanNumber(natStr)
                        foundAnyStat = true
                    end

                    -- Holy Spell Power
                    local holyStr = l:match("heiligzauber.*um bis zu%s+([%d%.,]+)")
                                 or l:match("holy spells.*by up to%s+([%d%.,]+)")
                                 or l:match("%+?%s*([%d%.,]+)%s+heiligzauberschaden")
                                 or l:match("%+?%s*([%d%.,]+)%s+holy spell damage")
                                 or l:match("%+?%s*([%d%.,]+)%s+holy spell power")
                                 or l:match("%+%s*([%d%.,]+)%s+holy damage")
                    if holyStr then
                        stats.HolySpellPower = stats.HolySpellPower + CleanNumber(holyStr)
                        foundAnyStat = true
                    end

                    -- Resistances
                    local fr = l:match("%+?%s*([%d%.,]+)%s+feuerwiderstand") or l:match("%+?%s*([%d%.,]+)%s+fire resistance")
                    if fr then if not apiFoundStats.FireResist then stats.FireResist = stats.FireResist + CleanNumber(fr) end; foundAnyStat = true end

                    local nr = l:match("%+?%s*([%d%.,]+)%s+naturwiderstand") or l:match("%+?%s*([%d%.,]+)%s+nature resistance")
                    if nr then if not apiFoundStats.NatureResist then stats.NatureResist = stats.NatureResist + CleanNumber(nr) end; foundAnyStat = true end

                    local frost = l:match("%+?%s*([%d%.,]+)%s+frostwiderstand") or l:match("%+?%s*([%d%.,]+)%s+frost resistance")
                    if frost then if not apiFoundStats.FrostResist then stats.FrostResist = stats.FrostResist + CleanNumber(frost) end; foundAnyStat = true end

                    local sr = l:match("%+?%s*([%d%.,]+)%s+schattenwiderstand") or l:match("%+?%s*([%d%.,]+)%s+shadow resistance")
                    if sr then if not apiFoundStats.ShadowResist then stats.ShadowResist = stats.ShadowResist + CleanNumber(sr) end; foundAnyStat = true end

                    local ar = l:match("%+?%s*([%d%.,]+)%s+arkanwiderstand") or l:match("%+?%s*([%d%.,]+)%s+arcane resistance")
                    if ar then if not apiFoundStats.ArcaneResist then stats.ArcaneResist = stats.ArcaneResist + CleanNumber(ar) end; foundAnyStat = true end
                end
            end
        end
    end

    -- Clients in a language the text parsers above do not read (French, Spanish,
    -- Portuguese, Italian, Korean, Chinese): the item's stats beyond the primary
    -- ones and armor by item ID (LibForeverItemData, from wowsims), where neither
    -- the API nor the client's own GlobalStrings patterns found them.
    if not TEXT_PARSED_LOCALES[GSI_LOCALE or "enUS"] and LFID and LFID.GetItemStats then
        local data = LFID:GetItemStats(ExtractItemID(itemLink))
        if data then
            for k, v in pairs(data) do
                if type(v) == "number" and stats[k] ~= nil and (stats[k] or 0) == 0 and not apiFoundStats[k] then
                    stats[k] = v
                    foundAnyStat = true
                    if k == "WeaponSkill" then stats.WeaponSkillType = data.WeaponSkillType or "ALL" end
                end
            end
            if (data.SpellPower or 0) > 0 and (data.HealingPower or 0) == 0 then hasUniversalSP = true end
            -- hit and crit with ranged weapons only: a hunter's (StripRangedOnly)
            local class = GSI_ClassicData and GSI_ClassicData.GetPlayerClass and GSI_ClassicData:GetPlayerClass()
            if class == "HUNTER" then
                if data.RangedHit then stats.Hit = stats.Hit + data.RangedHit; foundAnyStat = true end
                if data.RangedCrit then stats.Crit = stats.Crit + data.RangedCrit; foundAnyStat = true end
            end
        end
    end

    -- Apply converted rating API fallback only when tooltip parsing did not already find the stat
    for statKey, convertedVal in pairs(apiRatingFallback) do
        if (stats[statKey] or 0) == 0 and convertedVal > 0 then
            stats[statKey] = math.floor(convertedVal * 100 + 0.5) / 100
            foundAnyStat = true
        end
    end

    -- Cache guard: only cache when tooltip actually loaded lines OR API returned stats
    if numLines >= 2 or foundAnyStat then
        ParsedStatsCache[itemLink] = stats
        ParsedStatsMetaCache[itemLink] = { universalSP = hasUniversalSP }
    end
    return stats
end

function GSI_ItemScore:IsUniversalSpellPower(itemLink)
    if not itemLink then return false end
    if not ParsedStatsMetaCache[itemLink] then
        self:GetParsedStats(itemLink)
    end
    local meta = ParsedStatsMetaCache[itemLink]
    return (meta and meta.universalSP) == true
end


-- Expose scanner API on GSI_TooltipScanner
GSI_TooltipScanner.GetWeaponInfo = function(self, itemLink) return GSI_ItemScore:GetWeaponInfo(itemLink) end
GSI_TooltipScanner.GetParsedStats = function(self, itemLink) return GSI_ItemScore:GetParsedStats(itemLink) end
GSI_TooltipScanner.IsUniversalSpellPower = function(self, itemLink) return GSI_ItemScore:IsUniversalSpellPower(itemLink) end
GSI_TooltipScanner.IsItemCurrentlyEquipped = IsItemCurrentlyEquipped

function GSI_TooltipScanner:ResetCache()
    ParsedStatsCache = {}
    ParsedStatsMetaCache = {}
    WeaponInfoCache = {}
    ItemIDCache = {}
end

function GSI_TooltipScanner:WarmTooltip(itemLink)
    EnsureScanTooltip()
    _scanTooltip:ClearLines()
    pcall(SetScanTooltipHyperlink, itemLink)
end

function GSI_TooltipScanner:HasTooltipLines()
    EnsureScanTooltip()
    return (_scanTooltip:NumLines() or 0) >= 2
end
