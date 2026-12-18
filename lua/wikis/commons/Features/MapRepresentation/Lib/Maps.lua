---
-- @Liquipedia
-- page=Module:Features/MapRepresentation/Lib/Maps
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Logic = Lua.import('Module:Logic')
local Map = Lua.import('Module:Map')
local Page = Lua.import('Module:Page')

local Maps = {}

---@param count integer
---@param total integer
---@return number
local function calculateRatio(count, total)
	if total <= 0 then
		return 0
	end
	return count / total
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
		local rawMapName = Logic.emptyOr(game.map, game.mapDisplayName)
		if not rawMapName then
			return
		end
		local pageName = Page.pageifyLink(rawMapName)
		local map = mapData[pageName]
		if not map then
			local mapInfo = Map.getMapByPageName(pageName)
			local displayName = game.mapDisplayName
			local linkTarget = pageName
			if mapInfo then
				displayName = Logic.emptyOr(displayName, mapInfo.displayName)
				linkTarget = mapInfo.pageName
			end
			map = {
				name = displayName or rawMapName,
				pageName = linkTarget,
				count = 0,
			}
			mapData[pageName] = map
		end
		map.count = map.count + 1
		total = total + 1
	end)

	local mapList = Array.extractValues(mapData)
	table.sort(mapList, compareMaps)

	local lastCount, rank
	Array.forEach(mapList, function(map, index)
		if map.count ~= lastCount then
			rank, lastCount = index, map.count
		end
		map.rank = rank
		map.ratio = calculateRatio(map.count, total)
	end)

	return mapList, total
end

return Maps
