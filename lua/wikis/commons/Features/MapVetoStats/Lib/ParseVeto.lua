---
-- @Liquipedia
-- page=Module:Features/MapVetoStats/Lib/ParseVeto
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Logic = Lua.import('Module:Logic')
local Opponent = Lua.import('Module:Opponent/Custom')
local Set = Lua.import('Module:Set')

local Types = Lua.import('Module:Features/MapVetoStats/Types')

local ParseVeto = {}

---@return MapVetoStatsRecord
local function newRecord()
	return {wins = 0, draws = 0, losses = 0}
end

---@param record MapVetoStatsRecord
---@return integer
local function gamesPlayed(record)
	return record.wins + record.draws + record.losses
end

---@param record MapVetoStatsRecord
---@return number # between 0 and 1, 0 when no game was played
local function winRate(record)
	local games = gamesPlayed(record)
	if games == 0 then
		return 0
	end
	return record.wins / games
end

--- W-D-L when there are draws, W-L otherwise.
---@param record MapVetoStatsRecord
---@return string
local function formatRecord(record)
	if record.draws > 0 then
		return record.wins .. '-' .. record.draws .. '-' .. record.losses
	end
	return record.wins .. '-' .. record.losses
end

--- Builds the map stats of every opponent from the matches that have a map veto.
--- The matches are read one at a time through fetchMatches, so they are never all kept in memory.
---@param fetchMatches fun(onMatch: fun(match: table))
---@return MapVetoStatsOpponent[]
function ParseVeto.run(fetchMatches)
	---@type MapVetoStatsOpponent[]
	local opponents = {}

	---@param record table?
	---@return MapVetoStatsOpponent?
	local function getOpponent(record)
		if not record then
			return
		end
		local opponent = Opponent.fromMatch2Record(record)
		if Opponent.isTbd(opponent) then
			return
		end
		local entry = Array.find(opponents, function(existing)
			return Opponent.same(existing.opponent, opponent)
		end)
		if not entry then
			entry = {opponent = opponent, maps = {}}
			table.insert(opponents, entry)
		end
		return entry
	end

	fetchMatches(function(match)
		local vetoes = (match.extradata or {}).mapveto
		if type(vetoes) ~= 'table' or Logic.isEmpty(vetoes) then
			return
		end
		local pickedBy = ParseVeto._getPickers(vetoes)

		Array.forEach(match.match2opponents or {}, function(record, opponentIndex)
			local entry = getOpponent(record)
			if entry then
				ParseVeto._addGames(entry, match.match2games or {}, opponentIndex, pickedBy)
			end
		end)
	end)

	return opponents
end

--- Returns, for each map of the veto, the opponent (1 or 2) who picked it, or 'decider'.
---@param vetoes table[]
---@return table<string, integer|'decider'>
function ParseVeto._getPickers(vetoes)
	local pickedBy = {}
	Array.forEach(vetoes, function(veto)
		if veto.type == 'decider' and Logic.isNotEmpty(veto.decider) then
			pickedBy[veto.decider] = 'decider'
		elseif veto.type == 'pick' then
			Array.forEach({1, 2}, function(opponentIndex)
				local map = veto['team' .. opponentIndex]
				if Logic.isNotEmpty(map) then
					pickedBy[map] = opponentIndex
				end
			end)
		end
	end)
	return pickedBy
end

---@param entry MapVetoStatsOpponent
---@param map string
---@return MapVetoStatsMap
local function getMap(entry, map)
	if not entry.maps[map] then
		entry.maps[map] = {
			total = newRecord(),
			ownPick = newRecord(),
			opponentPick = newRecord(),
			decider = newRecord(),
		}
	end
	return entry.maps[map]
end

---@param entry MapVetoStatsOpponent
---@param games table[]
---@param opponentIndex integer
---@param pickedBy table<string, integer|'decider'>
function ParseVeto._addGames(entry, games, opponentIndex, pickedBy)
	Array.forEach(games, function(game)
		local winner = tonumber(game.winner)
		if Logic.isEmpty(game.map) or (winner ~= Types.DRAW_WINNER and winner ~= 1 and winner ~= 2) then
			return
		end

		local result = winner == Types.DRAW_WINNER and 'draws' or winner == opponentIndex and 'wins' or 'losses'
		local picker = pickedBy[game.map]
		local pickType
		if picker == 'decider' then
			pickType = 'decider'
		elseif picker then
			pickType = picker == opponentIndex and 'ownPick' or 'opponentPick'
		end

		local mapStats = getMap(entry, game.map)
		mapStats.total[result] = mapStats.total[result] + 1
		-- a map missing from the veto only counts in the total
		if pickType then
			mapStats[pickType][result] = mapStats[pickType][result] + 1
		end
	end)
end

--- Data for one cell, or nil when the opponent did not play the map.
---@param mapStats MapVetoStatsMap?
---@return MapVetoStatsCellData?
local function buildCell(mapStats)
	if not mapStats or gamesPlayed(mapStats.total) == 0 then
		return nil
	end
	local total = mapStats.total
	local splitTypes = Array.filter(Types.PICK_TYPES, function(pickType)
		return gamesPlayed(mapStats[pickType.key]) > 0
	end)
	return {
		record = formatRecord(total),
		wins = total.wins,
		losses = total.losses,
		gamesPlayed = gamesPlayed(total),
		winRate = winRate(total),
		splits = Array.map(splitTypes, function(pickType)
			return {
				short = pickType.short,
				long = pickType.long,
				record = formatRecord(mapStats[pickType.key]),
				isDecider = pickType.key == 'decider',
			}
		end),
	}
end

--- Sorts the opponents (most wins, then fewest losses, then name)
--- and lists every map at least one opponent played, in alphabetical order.
---@param opponents MapVetoStatsOpponent[]
---@return MapVetoStatsTableData
function ParseVeto.buildTable(opponents)
	local maps = Set()
	local sortKeys = {}
	Array.forEach(opponents, function(entry)
		local total = newRecord()
		for map, mapStats in pairs(entry.maps) do
			total.wins = total.wins + mapStats.total.wins
			total.draws = total.draws + mapStats.total.draws
			total.losses = total.losses + mapStats.total.losses
			if gamesPlayed(mapStats.total) > 0 then
				maps:add(map)
			end
		end
		sortKeys[entry] = {total = total, name = Opponent.toName(entry.opponent)}
	end)

	local entries = Array.copy(opponents)
	table.sort(entries, function(a, b)
		local keyA, keyB = sortKeys[a], sortKeys[b]
		if keyA.total.wins ~= keyB.total.wins then
			return keyA.total.wins > keyB.total.wins
		end
		if keyA.total.losses ~= keyB.total.losses then
			return keyA.total.losses < keyB.total.losses
		end
		return keyA.name < keyB.name
	end)

	local sortedMaps = maps:toArray()
	table.sort(sortedMaps)

	return {
		maps = sortedMaps,
		rows = Array.map(entries, function(entry)
			local cells = {}
			for map, mapStats in pairs(entry.maps) do
				cells[map] = buildCell(mapStats)
			end
			return {opponent = entry.opponent, cells = cells}
		end),
	}
end

return ParseVeto
