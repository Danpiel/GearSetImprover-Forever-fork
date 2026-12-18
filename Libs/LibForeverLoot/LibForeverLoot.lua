--[[
LibForeverLoot-1.0: WoW Forever's dungeons and raids, their bosses, and what each of them drops.
https://github.com/Danpiel/LibForeverLoot - MIT licence; where the data comes from: NOTICE.md.

	local LFL = LibStub("LibForeverLoot-1.0")
	local boss, instance = LFL:GetBossByEncounter(encounterID)    -- ENCOUNTER_END's encounterID
	for itemID, chance in LFL:IterateLoot(boss) do                -- chance: percent, nil if unknown
		print(LFL:GetBossName(boss), itemID, chance)
	end

The data files (Data/*.lua) are rebuilt three times a day by the repository's CI from the game's own tables,
its server's hotfixes, EG Link (what players saw drop), AllTheThings and AtlasLoot Forever's loot lists
(where the others have nothing); a release is made when they
change. README.md documents every function and the records they return. The records are the
library's own tables: read them, don't change them.
]]

local MAJOR, MINOR = "LibForeverLoot-1.0", 2026121702
assert(LibStub, MAJOR .. " needs LibStub")
local lib = LibStub:NewLibrary(MAJOR, MINOR)
if not lib then
	return
end

lib.version = "2026.12.17.2"

-- The data files lib.xml loads after this one fill lib.instances and lib.names, but only while this
-- copy is loading, which Loaded.lua ends: an older copy, or the same one, embedded in another addon
-- and loaded after this one leaves the data as this copy put it.
lib.loading = true
lib.instances = {}
lib.names = {}
lib.build = nil
lib.index = nil

local ipairs, type, tonumber, strsplit = ipairs, type, tonumber, strsplit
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
