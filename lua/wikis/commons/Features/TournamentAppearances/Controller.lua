---
-- @Liquipedia
-- page=Module:Features/TournamentAppearances/Controller
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Arguments = Lua.import('Module:Arguments')
local Array = Lua.import('Module:Array')
local FnUtil = Lua.import('Module:FnUtil')
local Logic = Lua.import('Module:Logic')
local Operator = Lua.import('Module:Operator')

local InputParser = Lua.import('Module:Features/TournamentAppearances/Lib/ParseInput')
local FetchParticipants = Lua.import('Module:Features/TournamentAppearances/Api/FetchParticipants')
local FetchTournaments = Lua.import('Module:Features/TournamentAppearances/Api/FetchTournaments')
local ParseQueried = Lua.import('Module:Features/TournamentAppearances/Lib/ParseQueried')
local Types = Lua.import('Module:Features/TournamentAppearances/Types')

local TournamentAppearancesTable = Lua.import('Module:Features/TournamentAppearances/Components/Table')

local Controller = {}

---@param frame Frame
---@return Renderable
function Controller.execute(frame)
	local args = Arguments.getArgs(frame)
	local config = InputParser.readConfig(args)

	local tournaments = Array.reverse(FetchTournaments.run(config))

	if Logic.isEmpty(tournaments) then
		return Types.NO_RESULTS_MESSAGE
	end

	local pageNames = Array.map(tournaments, Operator.property('pageName'))

	---@type (standardPlayer[])|(standardOpponent[])?
	local participants = config.tableMode == 'player' and Controller._getPlayers(config, pageNames)
		or Controller._getOpponents(config, pageNames)

	if Logic.isEmpty(participants) then
		return Types.NO_RESULTS_MESSAGE
	end
	---@cast participants -nil

	participants = Array.sortBy(participants, FnUtil.identity, ParseQueried.sort)

	return TournamentAppearancesTable{
		tournaments = tournaments,
		participants = participants,
		config = config,
	}
end

---@param config TournamentAppearancesConfig
---@param pageNames string[]
---@return standardPlayer[]?
function Controller._getPlayers(config, pageNames)
	---@type table<string, standardPlayer>
	local playersTable = {}
	FetchParticipants.run{
		pageNames = pageNames,
		config = config,
		parseFromPlacement = function(placement) ParseQueried.playersFromPlacement(config, playersTable, placement) end,
	}
	local players = Array.extractValues(playersTable)

	if Logic.isEmpty(players) then
		return
	end

	if config.restrictToPlayersParticipatingIn then
		players = Array.filter(players, function(player)
			return player.extradata.results[config.restrictToPlayersParticipatingIn]
		end)
	end

	return players
end

---@param config TournamentAppearancesConfig
---@param pageNames string[]
---@return standardOpponent[]?
function Controller._getOpponents(config, pageNames)
	---@type table<string, standardOpponent>
	local opponentsTable = {}
	FetchParticipants.run{
		pageNames = pageNames,
		config = config,
		parseFromPlacement = function(placement) ParseQueried.opponentFromPlacement(config, opponentsTable, placement) end,
	}

	return Array.extractValues(opponentsTable)
end

return Controller
