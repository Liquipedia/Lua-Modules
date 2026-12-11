---
-- @Liquipedia
-- page=Module:Features/MapRepresentation/Lib/Maps
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Logic = Lua.import('Module:Logic')
local MathUtil = Lua.import('Module:MathUtil')
local Table = Lua.import('Module:Table')

local Maps = {}

---@param count integer
---@param total integer
---@return integer
local function calculatePercentage(count, total)
	if total <= 0 then
		return 0
	end
	return MathUtil.round(100 * count / total)
end

---@param first MapRepresentationMap
---@param second MapRepresentationMap
---@return boolean
local function compareMaps(first, second)
	if first.count ~= second.count then
		return first.count > second.count
	end
	return first.name:lower() < second.name:lower()
end

---@param games MatchGroupUtilGame[]
---@return MapRepresentationMap[]
---@return integer
function Maps.countMaps(games)
	---@type table<string, MapRepresentationMap>
	local mapData = {}
	local total = 0

	Array.forEach(games, function(game)
		local mapKey = Logic.nilIfEmpty(game.map or game.mapDisplayName)
		local name = Logic.nilIfEmpty(game.mapDisplayName or game.map)
		if not mapKey or not name then
			return
		end
		local map = mapData[mapKey]
		if not map then
			map = {name = name, count = 0}
			mapData[mapKey] = map
		end
		map.count = map.count + 1
		total = total + 1
	end)

	local mapList = Array.extractValues(mapData, Table.iter.spairs)
	table.sort(mapList, compareMaps)

	local lastCount, rank
	Array.forEach(mapList, function(map, index)
		if map.count ~= lastCount then
			rank, lastCount = index, map.count
		end
		map.rank = rank
		map.percent = calculatePercentage(map.count, total)
	end)

	return mapList, total
end

return Maps
