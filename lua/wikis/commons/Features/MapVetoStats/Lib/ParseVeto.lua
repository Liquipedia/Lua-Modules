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

local Record = Lua.import('Module:Features/MapVetoStats/Lib/Record')
local Types = Lua.import('Module:Features/MapVetoStats/Types')

local ParseVeto = {}

--- Builds the map stats of every opponent from the matches that have a map veto.
---@param matches table[]
---@return MapVetoStatsOpponent[]
function ParseVeto.run(matches)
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

	Array.forEach(matches, function(match)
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
			total = Record.new(),
			ownPick = Record.new(),
			opponentPick = Record.new(),
			decider = Record.new(),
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

return ParseVeto
