---
-- @Liquipedia
-- page=Module:Features/FactionStatistics/Lib/Maps
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Faction = Lua.import('Module:Faction')
local Logic = Lua.import('Module:Logic')
local Operator = Lua.import('Module:Operator')
local Table = Lua.import('Module:Table')

local Types = Lua.import('Module:Features/FactionStatistics/Types')

local FACTIONS = Logic.nilIfEmpty(Faction.coreFactions) or Faction.factions

local MapsUtil = {}

---@return FactionStatisticsMapMatchUps
function MapsUtil.matchUps()
	local vs = {}
	local done = {}

	---@param faction1 string
	---@param faction2 string
	---@return boolean
	local alreadyDone = function(faction1, faction2)
		if done[faction1 .. ',' .. faction2] then
			return true
		end
		done[faction1 .. ',' .. faction2] = true
		if done[faction2 .. ',' .. faction1] then
			return true
		end
		done[faction2 .. ',' .. faction1] = true
		return false
	end

	--- this loop is only wanted/needed so that each faction is on the left at least once...
	Array.forEach(FACTIONS, function(faction, factionIndex)
		local nextFaction = FACTIONS[factionIndex + 1] or FACTIONS[1]
		if faction == nextFaction or alreadyDone(faction, nextFaction) then
			return
		end
		table.insert(vs, faction .. ',' .. nextFaction)
	end)

	Array.forEach(FACTIONS, function(faction1)
		Array.forEach(FACTIONS, function(faction2)
			if not alreadyDone(faction1, faction2) then
				table.insert(vs, faction1 .. ',' .. faction2)
			end
		end)
	end)

	return {
		vs = vs,
		mirrors = Table.copy(FACTIONS), -- copy to remove the metatable which breaks some stuff
	}
end

---@param matchUps FactionStatisticsMapMatchUps
---@param gameData match2game?
---@return FactionStatisticsMapData?
function MapsUtil.makeInitialMapData(matchUps, gameData)
	return {
		map = (gameData or {}).map or 'total',
		mapDisplayName = ((gameData or {}).extradata or {}).displayname,
		total = 0,
		vs = Table.map(matchUps.vs, function(index, key) return key, {w = 0, l = 0} end),
		mirrors = Table.map(matchUps.mirrors, function(index, key) return key, 0 end),
	}
end

---@param gameData match2game
---@return boolean
function MapsUtil.isValidGame(gameData)
	local map = gameData.map
	return map ~= 'skip'
		and (map or ''):lower() ~= 'submatch'
		and #gameData.opponents == 2
		and Array.all(gameData.opponents, function(opponent)
			return opponent.status == 'S'
		end)
end

---@param data table
---@param map string
---@param faction1 string
---@param faction2 string
---@param winnerScore integer
---@param loserScore integer
function MapsUtil.apply(data, map, faction1, faction2, winnerScore, loserScore)
	if faction1 == faction2 then
		data[map].mirrors[faction1] = data[map].mirrors[faction1] + winnerScore + loserScore
		data[map].total = data[map].total + winnerScore + loserScore
		return
	end

	local matchUp = faction1 .. ',' .. faction2
	if not data[map].vs[matchUp] then
		matchUp = faction2 .. ',' .. faction1
		winnerScore, loserScore = loserScore, winnerScore
	end

	data[map].vs[matchUp].w = data[map].vs[matchUp].w + winnerScore
	data[map].vs[matchUp].l = data[map].vs[matchUp].l + loserScore
	data[map].total = data[map].total + winnerScore + loserScore
end

---@param props {data: table<string, FactionStatisticsMapMatchUps>, matchUps: FactionStatisticsMapMatchUps}
---@param gameData match2game
function MapsUtil.process(props, gameData)
	if not MapsUtil.isValidGame(gameData) then
		return
	end

	local data = props.data

	local map = gameData.map

	if Logic.isEmpty(map) or string.lower(map) == 'tbd' then
		map = Types.DEFAULT_MAP_NAME
	end
	gameData.map = map
	data[map] = data[map] or MapsUtil.makeInitialMapData(props.matchUps, gameData)

	local winnerFaction = gameData.extradata.winnerfaction
	if not Table.includes(FACTIONS, winnerFaction) then
		return
	end

	local loserFaction = gameData.extradata.loserfaction
	if not Table.includes(FACTIONS, loserFaction) then
		return
	end

	local winnerIndex = tonumber(gameData.winner) or 0
	local loserIndex = 3 - winnerIndex
	local winnerScore = gameData.opponents[winnerIndex].score or 0
	local loserScore = gameData.opponents[loserIndex].score or 0

	MapsUtil.apply(data, map, winnerFaction, loserFaction, winnerScore, loserScore)
	MapsUtil.apply(data, 'total', winnerFaction, loserFaction, winnerScore, loserScore)
end

---@param data table<string, FactionStatisticsMapData?>
---@param showUnknown boolean
---@return FactionStatisticsMapData[]?
function MapsUtil.toFormattedData(data, showUnknown)
	local total = Table.extract(data, 'total')
	local unknown = Table.extract(data, Types.DEFAULT_MAP_NAME)
	local mapsData = Array.extractValues(data)
	Array.sortInPlaceBy(mapsData, Operator.property('map'))

	return Array.appendWith(
		mapsData,
		showUnknown and unknown or nil,
		#mapsData > 1 and total or nil
	)
end

return MapsUtil
