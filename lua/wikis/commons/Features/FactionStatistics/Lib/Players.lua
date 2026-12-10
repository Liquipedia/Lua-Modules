---
-- @Liquipedia
-- page=Module:Features/FactionStatistics/Lib/Players
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Faction = Lua.import('Module:Faction')
local FnUtil = Lua.import('Module:FnUtil')
local Logic = Lua.import('Module:Logic')
local MatchGroupUtil = Lua.import('Module:MatchGroup/Util/Custom')
local Opponent = Lua.import('Module:Opponent/Custom')
local Table = Lua.import('Module:Table')

local PlayerStatisticsUtil = {}

---@return table<string, {w: integer, l: integer}>
function PlayerStatisticsUtil.newEmptyFactionData()
	return Table.map(Array.append(Faction.knownFactions, 'total'), function(index, key)
		return key, {w = 0, l = 0}
	end)
end

-- can not use Array.extend due to the metatable
---@return string[]
function PlayerStatisticsUtil.getFactionOrder()
	local order = {'total'}
	Array.forEach(Faction.knownFactions, function(faction) table.insert(order, faction) end)
	return order
end

---@param opponents standardOpponent[]
---@param winner integer?
---@return boolean
function PlayerStatisticsUtil.shouldExcludeMatch(opponents, winner)
	return winner ~= 1 and winner ~= 2
		or not opponents[1]
		or not opponents[1]
		or #opponents ~= 2
		or Array.any(opponents, function(opponent)
			return opponent.status and opponent.status ~= 'S' or false
		end)
end

---@param props {datas: FactionStatisticsPlayerStatsDatas, player: string}
---@param record match2
function PlayerStatisticsUtil.processMatch(props, record)
	local datas = props.datas

	---@type standardOpponent[]
	local opponents = Array.map(record.match2opponents, FnUtil.curry(MatchGroupUtil.opponentFromRecord, record))
	local winner = tonumber(record.winner)

	if PlayerStatisticsUtil.shouldExcludeMatch(opponents, winner) then return end

	table.insert(datas.matchIds, record.match2id)

	local side = (opponents[1].name == props.player or Array.any(opponents[1].players or {}, function(playerObj)
		return playerObj.pageName == props.player
	end)) and 1 or 2

	local vsSide = 3 - side
	local result = side == winner and 'w' or 'l'

	local eventType = string.lower(record.type or '') == 'offline' and 'offline' or 'online'
	datas.byType[eventType][result] = datas.byType[eventType][result] + 1

	local opponentType = opponents[vsSide].type
	datas.byOpponentType[opponentType] = datas.byOpponentType[opponentType] or {w = 0, l = 0}
	datas.byOpponentType[opponentType][result] = datas.byOpponentType[opponentType][result] + 1

	local bestof = tostring(tonumber(record.bestof) or -1)
	datas.byBestof[bestof] = datas.byBestof[bestof] or {w = 0, l = 0}
	datas.byBestof[bestof][result] = datas.byBestof[bestof][result] + 1

	if Array.any(opponents, function(opponent) return opponent.type ~= Opponent.solo end) then return end

	datas.byFaction.total[result] = datas.byFaction.total[result] + 1

	local vsFaction = Logic.emptyOr(
		((opponents[vsSide].players or {})[1] or {}).faction,
		Faction.defaultFaction
	)
	if vsFaction == Faction.defaultFaction then return end

	datas.byFaction[vsFaction][result] = datas.byFaction[vsFaction][result] + 1
end

---@param props {player: string, byMap: table<string, table<string, {w: integer, l: integer}>>}
---@param record match2game
function PlayerStatisticsUtil.processGame(props, record)
	local player = props.player
	local byMap = props.byMap

	---@param opponent table
	---@return boolean
	local hasNonScoreStatusOrInvalidNumberOfPlayers = function(opponent)
		return opponent.status and opponent.status ~= 'S'
			or #opponent.players ~= 1
	end

	---@param opponents table[]
	---@param winner integer?
	---@return string?
	---@return string?
	local getResult = function(opponents, winner)
		if Array.any(opponents, hasNonScoreStatusOrInvalidNumberOfPlayers) then
			return
		end

		local player1 = opponents[1].players[1].player
		local faction1 = opponents[1].players[1].faction
		local player2 = opponents[2].players[1].player
		local faction2 = opponents[2].players[1].faction

		if player == player1 and winner == 1 then
			return 'w', faction2
		elseif player == player2 and winner == 2 then
			return 'w', faction1
		elseif player == player1 and winner == 2 then
			return 'l', faction2
		elseif player == player2 and winner == 1 then
			return 'l', faction1
		end
	end

	local result, vsFaction = getResult(record.opponents, tonumber(record.winner))
	if not result then return end

	byMap.total.total[result] = byMap.total.total[result] + 1

	if vsFaction and vsFaction ~= Faction.defaultFaction then
		byMap.total[vsFaction][result] = byMap.total[vsFaction][result] + 1
	end

	local map = Logic.nilIfEmpty(record.map)
	if not map then
		return
	end

	byMap[map] = byMap[map] or PlayerStatisticsUtil.newEmptyFactionData()
	byMap[map].total[result] = byMap[map].total[result] + 1

	if vsFaction and vsFaction ~= Faction.defaultFaction then
		byMap[map][vsFaction][result] = byMap[map][vsFaction][result] + 1
	end
end

return PlayerStatisticsUtil
