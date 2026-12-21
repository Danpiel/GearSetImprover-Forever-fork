--[[
LibForeverLoot-1.0: WoW Forever's dungeons and raids, their bosses, and what each of them drops.
https://github.com/Danpiel/LibForeverLoot - MIT licence; where the data comes from: NOTICE.md.

	local LFL = LibStub("LibForeverLoot-1.0")
	local boss, instance = LFL:GetBossByEncounter(encounterID)    -- ENCOUNTER_END's encounterID
	for itemID, chance in LFL:IterateLoot(boss) do                -- chance: percent, nil if unknown
		print(LFL:GetBossName(boss), itemID, chance)
	end
	for _, drop in ipairs(LFL:GetItemDrops(itemID)) do           -- and the creatures, chests, veins
		print(drop.name, drop.chance)
	end
	local side = LFL:GetItemSide(itemID)                          -- a PvP reward's side: "Alliance", "Horde"
	if side and side ~= UnitFactionGroup("player") then          -- or nil (both sides')
		print("the other side's")
	end

The data files (Data/*.lua) are rebuilt three times a day by the repository's CI from the game's own tables,
its server's hotfixes, EG Link (what players saw drop, from bosses and from every other creature and chest),
AllTheThings and AtlasLoot Forever's loot lists (where the others have nothing); a release is made when they
change. README.md documents every function and the records they return. The records are the
library's own tables: read them, don't change them.
]]

local MAJOR, MINOR = "LibForeverLoot-1.0", 2026122101
assert(LibStub, MAJOR .. " needs LibStub")
local lib = LibStub:NewLibrary(MAJOR, MINOR)
if not lib then
	return
end

lib.version = "2026.12.21"

-- The data files lib.xml loads after this one fill lib.instances, lib.names, lib.drops, lib.creatures,
-- lib.objects and lib.pvp, but only while this copy is loading, which Loaded.lua ends: an older copy, or the
-- same one, embedded in another addon and loaded after this one leaves the data as this copy put it.
lib.loading = true
lib.instances = {}
lib.names = {}
-- (Data/Drops.lua's are texts, a line a record: GetItemDrops, GetCreature and GetObject read them)
lib.drops = ""
lib.creatures = ""
lib.objects = ""
-- (Data/PvP.lua's text, a line an item: GetPvPItem, GetItemSide and IteratePvPItems read it)
lib.pvp = ""
lib.build = nil
lib.index = nil

local ipairs, type, tonumber, strsplit = ipairs, type, tonumber, strsplit
local strmatch, strfind, strsub, gmatch = string.match, string.find, string.sub, string.gmatch
local EMPTY = {}

-- (built on first use, again after a newer copy loaded: the bosses by encounter, creature, object
-- and item, the instances by map, and each boss's instance)
local function Index()
	local index = lib.index
	if index then
		return index
	end
	index = { encounter = {}, creature = {}, object = {}, item = {}, map = {}, instanceOf = {} }
	for _, inst in ipairs(lib.instances) do
		local wings = index.map[inst.map]
		if not wings then
			wings = {}
			index.map[inst.map] = wings
		end
		wings[#wings + 1] = inst
		for _, boss in ipairs(inst.bosses) do
			index.instanceOf[boss] = inst
			if boss.encounter and not index.encounter[boss.encounter] then
				index.encounter[boss.encounter] = boss
			end
			for _, npc in ipairs(boss.creatures or EMPTY) do
				if not index.creature[npc] then
					index.creature[npc] = boss
				end
			end
			for _, obj in ipairs(boss.objects or EMPTY) do
				if not index.object[obj] then
					index.object[obj] = boss
				end
			end
			local loot = boss.loot
			for i = 1, #loot, 2 do
				local where = index.item[loot[i]]
				if not where then
					where = {}
					index.item[loot[i]] = where
				end
				where[#where + 1] = boss
			end
		end
	end
	lib.index = index
	return index
end

--- Every dungeon and raid, dungeons by level first, then the raids. A dungeon with wings the group
--- finder lists apart (Dire Maul, Scarlet Monastery, Stratholme) is one record per wing.
--- @return table[] instances
function lib:GetInstances()
	return lib.instances
end

--- The instances (wings) on an instance map, as GetInstanceInfo()'s 8th value names it.
--- @param mapID number
--- @return table[]|nil instances
function lib:GetInstancesForMap(mapID)
	return Index().map[mapID]
end

--- An instance by its map, and of its wings the one the group finder lists as lfgID.
--- @param mapID number
--- @param lfgID number|nil a GroupFinderActivity ID
--- @return table|nil instance
function lib:GetInstance(mapID, lfgID)
	local wings = Index().map[mapID]
	if not wings then
		return nil
	end
	if lfgID then
		for _, inst in ipairs(wings) do
			for _, id in ipairs(inst.lfg) do
				if id == lfgID then
					return inst
				end
			end
		end
	end
	return wings[1]
end

--- The boss of an encounter (ENCOUNTER_START and ENCOUNTER_END give its ID), and its instance.
--- @param encounterID number a DungeonEncounter ID
--- @return table|nil boss, table|nil instance
function lib:GetBossByEncounter(encounterID)
	local index = Index()
	local boss = index.encounter[encounterID]
	return boss, boss and index.instanceOf[boss]
end

--- The boss (or rare) a creature is, and its instance.
--- @param npcID number
--- @return table|nil boss, table|nil instance
function lib:GetBossByCreature(npcID)
	local index = Index()
	local boss = index.creature[npcID]
	return boss, boss and index.instanceOf[boss]
end

--- The boss (or chest) a unit's or a loot source's GUID is, and its instance. A GUID the game keeps
--- secret (in a fight, in an instance) is nil.
--- @param guid string "Creature-0-...", "Vehicle-0-..." or "GameObject-0-..."
--- @return table|nil boss, table|nil instance
function lib:GetBossByGUID(guid)
	if issecretvalue and issecretvalue(guid) or type(guid) ~= "string" then
		return nil
	end
	local kind, _, _, _, _, id = strsplit("-", guid)
	id = tonumber(id)
	if not id then
		return nil
	end
	local index = Index()
	local boss
	if kind == "Creature" or kind == "Vehicle" then
		boss = index.creature[id]
	elseif kind == "GameObject" then
		boss = index.object[id]
	end
	return boss, boss and index.instanceOf[boss]
end

--- The instance a boss record belongs to.
--- @param boss table
--- @return table|nil instance
function lib:GetInstanceOf(boss)
	return Index().instanceOf[boss]
end

--- What a boss drops, the best quality first, then the likelier: for itemID, chance in LFL:IterateLoot(boss).
--- chance is the percent of kills (loot windows) that had the item, as players saw it in WoW Forever,
--- or nil where nobody has seen it drop yet (the item is listed by AllTheThings or AtlasLoot Forever).
--- @param boss table
function lib:IterateLoot(boss)
	local loot, i = boss and boss.loot or EMPTY, -1
	return function()
		i = i + 2
		local item = loot[i]
		if item then
			local chance = loot[i + 1]
			return item, chance > 0 and chance or nil
		end
	end
end

--- Where an item drops: { { boss = , instance = , chance = (percent or nil) }, ... }, the likeliest first.
--- Shared and trash records count too (their kind says so).
--- @param itemID number
--- @return table[] sources (a new table; empty if no boss drops it)
function lib:GetItemSources(itemID)
	local index = Index()
	local out = {}
	for _, boss in ipairs(index.item[itemID] or EMPTY) do
		local loot = boss.loot
		for i = 1, #loot, 2 do
			if loot[i] == itemID then
				out[#out + 1] = { boss = boss, instance = index.instanceOf[boss], chance = loot[i + 1] > 0 and loot[i + 1] or nil }
				break
			end
		end
	end
	table.sort(out, function(a, b)
		return (a.chance or 0) > (b.chance or 0)
	end)
	return out
end

-- A record's line in one of Data/Drops.lua's texts (each starts with a line break, and so does every
-- line): what follows its ID, or nil.
local function Line(text, id)
	if type(text) ~= "string" or type(id) ~= "number" then
		return nil
	end
	local key = "\n" .. id .. " "
	local at = strfind(text, key, 1, true)
	if not at then
		return nil
	end
	local from = at + #key
	return strsub(text, from, (strfind(text, "\n", from, true) or 0) - 1)
end

-- A creature's or object's line, "name|uiMap|x|y", "name|@map[:lfg]" or "name": name, uiMap, x, y, the
-- instance it's inside.
local function Place(line)
	if not line then
		return nil
	end
	local name, rest = strmatch(line, "^([^|]*)|?(.*)$")
	local map, lfg = strmatch(rest, "^@(%d+):?(%d*)$")
	if map then
		return name, nil, nil, nil, lib:GetInstance(tonumber(map), tonumber(lfg))
	end
	local uiMap, x, y = strmatch(rest, "^(%d+)|([%d.]+)|([%d.]+)$")
	return name, tonumber(uiMap), tonumber(x), tonumber(y)
end

--- Where else an item drops, besides the bosses, rares and chests GetItemSources gives: the creatures (out
--- in the open world, and the trash inside instances) and the objects (chests, veins, herbs) players saw
--- drop it in WoW Forever, those with a chance first, the likeliest first:
--- { { creature = npcID | object = objectID, name = (English), chance = (percent, or nil from fewer than 10
--- loot windows), instance = (the instance a creature is fought inside, where the library has it) }, ... };
--- a handful at most, and how many creatures and objects drop it in all (a world drop: hundreds).
--- @param itemID number
--- @return table[] drops (a new table; empty if none), number total
function lib:GetItemDrops(itemID)
	local line, out = Line(lib.drops, itemID), {}
	if not line then
		return out, 0
	end
	for id, chance in gmatch(line, "(%-?%d+) ([%d.]+)") do
		id, chance = tonumber(id), tonumber(chance)
		local drop
		if id > 0 then
			local name, _, _, _, instance = Place(Line(lib.creatures, id))
			drop = { creature = id, name = name, instance = instance }
		else
			drop = { object = -id, name = (Place(Line(lib.objects, -id))) }
		end
		drop.chance = chance > 0 and chance or nil
		out[#out + 1] = drop
	end
	return out, tonumber(strmatch(line, "%+(%d+)$")) or #out
end

--- Every item GetItemDrops knows drops: for itemID in LFL:IterateDropItems(), in ID order.
function lib:IterateDropItems()
	local nextID = gmatch(type(lib.drops) == "string" and lib.drops or "", "\n(%d+) ")
	return function()
		local id = nextID()
		return id and tonumber(id)
	end
end

--- A creature GetItemDrops names: its English name, and where it is out in the open world (uiMap, and x,
--- y from 0 to 1 on that map), or the instance it's fought inside; nil for one the library doesn't name.
--- @param npcID number
--- @return string|nil name, number|nil uiMap, number|nil x, number|nil y, table|nil instance
function lib:GetCreature(npcID)
	return Place(Line(lib.creatures, npcID))
end

--- An object (a chest, vein, herb) GetItemDrops names: its English name, and where players saw it out in
--- the open world (uiMap, x, y), where known.
--- @param objectID number
--- @return string|nil name, number|nil uiMap, number|nil x, number|nil y
function lib:GetObject(objectID)
	local name, uiMap, x, y = Place(Line(lib.objects, objectID))
	return name, uiMap, x, y
end

-- The sides as UnitFactionGroup names them (Data/PvP.lua: 1, 2; 0 both sides')
local SIDES = { "Alliance", "Horde" }

-- An item's line in Data/PvP.lua: side, rank, honor and its factions' text, or nil.
local function PvPLine(itemID)
	local line = Line(lib.pvp, itemID)
	if not line then
		return nil
	end
	local side, rank, honor, factions = strmatch(line, "^(%d) (%d+) (%d+) ([%d,]+)$")
	return tonumber(side), tonumber(rank), tonumber(honor), factions
end

--- What PvP gives an item: the PvP ranks' rewards, what honor buys, the battlegrounds' factions' rewards.
--- { side = "Alliance" | "Horde" (as UnitFactionGroup names them; nil: both sides'), rank = (the PvP rank it
--- needs: 1 Private or Scout .. 14 Grand Marshal or High Warlord), honor = (what it costs, where known),
--- factions = { (the battlegrounds' factions whose quartermasters sell it, the Alliance's first) } }, fields
--- with nothing to say left out; nil for an item PvP doesn't give.
--- @param itemID number
--- @return table|nil pvp (a new table)
function lib:GetPvPItem(itemID)
	local side, rank, honor, factions = PvPLine(itemID)
	if not side then
		return nil
	end
	local out = { side = SIDES[side], rank = rank > 0 and rank or nil, honor = honor > 0 and honor or nil }
	if factions ~= "0" then
		out.factions = {}
		for id in gmatch(factions, "%d+") do
			out.factions[#out.factions + 1] = tonumber(id)
		end
	end
	return out
end

--- The side an item is for, as UnitFactionGroup("player") names it: "Alliance" or "Horde"; nil for one both
--- sides can get, and for an item PvP doesn't give (only those have a side here).
--- @param itemID number
--- @return string|nil side
function lib:GetItemSide(itemID)
	local side = PvPLine(itemID)
	return side and SIDES[side]
end

--- Every item PvP gives: for itemID, side in LFL:IteratePvPItems(), in ID order; side as GetItemSide gives it.
function lib:IteratePvPItems()
	local nextLine = gmatch(type(lib.pvp) == "string" and lib.pvp or "", "\n(%d+) (%d)")
	return function()
		local id, side = nextLine()
		if id then
			return tonumber(id), SIDES[tonumber(side)]
		end
	end
end

--- An instance's name in the game's language (the group finder's, or the map's for a raid it
--- doesn't list); English where the game has no other.
--- @param instance table
--- @return string
function lib:GetInstanceName(instance)
	local names = lib.names
	local lfg = instance.lfg[1]
	if lfg then
		return names.lfg and names.lfg[lfg] or instance.name
	end
	return names.map and names.map[instance.map] or instance.name
end

--- A boss's name in the game's language (its encounter's); else as the data has it: English, or in
--- boss.lang where the game's English name isn't known yet. Shared and trash records are "Shared"
--- and "Trash": name those yourself by their kind.
--- @param boss table
--- @return string
function lib:GetBossName(boss)
	local names = lib.names
	return boss.encounter and names.encounter and names.encounter[boss.encounter] or boss.name
end
