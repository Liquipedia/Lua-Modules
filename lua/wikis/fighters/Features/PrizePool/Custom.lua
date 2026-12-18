---
-- @Liquipedia
-- page=Module:Features/PrizePool/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Json = Lua.import('Module:Json')
local Logic = Lua.import('Module:Logic')
local Lpdb = Lua.import('Module:Lpdb')
local Tournament = Lua.import('Module:Tournament')
local Variables = Lua.import('Module:Variables')

local Opponent = Lua.import('Module:Opponent/Custom')

local Controller = Lua.import('Module:Features/PrizePool/Controller')
local PrizePoolTypes = Lua.import('Module:Features/PrizePool/Types')

local PrizeType = PrizePoolTypes.PrizeType

local TIER_VALUE = {8, 4, 2}

---@param prizeMoney number
---@param tier string?
---@param place integer
---@return integer
local function calculateWeight(prizeMoney, tier, place)
	local tierValue = TIER_VALUE[tier] or TIER_VALUE[tonumber(tier)] or 1

	return (tierValue * prizeMoney) / place
end

---@param data placement
---@param index integer
---@param prize string|number|boolean?
local function addPointsDatapoint(data, index, prize)
	local opponentData = Opponent.fromLpdbStruct(data)
	if opponentData and opponentData.type ~= Opponent.solo then
		return
	end
	if Logic.isEmpty(prize) then
		return
	end
	local tournament = Tournament.partialTournamentFromContext()
	local player = opponentData.players[1]
	local prefix = 'circuit' .. (index > 1 and index or '')
	local pointsDataPoint = Lpdb.DataPoint:new{
		objectname = 'Points' .. index .. '_' .. player.pageName,
		type = 'points',
		name = mw.ext.TeamLiquidIntegration.resolve_redirect(data.extradata[prefix]),
		information = player.pageName,
		date = data.date,
		extradata = {
			points = prize,
			placement = data.placement,
			tournament = Variables.varDefault('tournament_link'),
			parent = tournament.pageName,
			shortname = tournament.fullName,
			participant = player.pageName,
			game = tournament.game,
			type = tournament.type,
			participantname = player.displayName,
			participantflag = player.flag,
			publishertier = data.extradata[prefix .. '_tier'] or Variables.varDefault(prefix .. 'tier'),
			region = Variables.varDefault(prefix .. 'region'),
		}
	}
	pointsDataPoint:save()
end

---@type PrizePoolCustomConfig
local CustomConfig = {
	adjustArgs = function(args)
		args.syncPlayers = true
		args.import = Logic.nilOr(Logic.readBoolOrNil(args.import), true)
	end,
	adjustLpdbData = function(record, slot, opponent, prizePool)
		record.weight = calculateWeight(
			record.prizemoney,
			Tournament.partialTournamentFromContext().liquipediaTier,
			slot.placeStart
		)

		if opponent.opponentData.type == Opponent.solo then
			record.mode = 'singles'
			if opponent.additionalData.LASTVS then
				record.extradata.lastvsflag = opponent.additionalData.LASTVS.players[1].flag
			end
		end

		if opponent.opponentData.type == Opponent.duo then
			record.mode = 'doubles'
		end

		record.extradata.matchid = opponent.additionalData.LASTVSMATCHID

		if not Variables.varExists('circuit') then
			return
		end

		record.extradata.circuit = Variables.varDefault('circuit')
		record.extradata.circuit_tier = Variables.varDefault('circuit_tier')
		record.extradata.circuit2 = Variables.varDefault('circuit2')
		record.extradata.circuit2_tier = Variables.varDefault('circuit2_tier')

		Array.forEach(Array.filter(prizePool.prizes, function (prize)
			return prize.type == PrizeType.POINTS
		end), function (prize)
			if Opponent.isTbd(opponent.opponentData) then
				return
			end
			addPointsDatapoint(record, prize.index, opponent.reward(prize.id))
		end)
	end,
	afterBuild = function(prizePool)
		if prizePool.opponentType ~= Opponent.solo then
			return
		end

		---@param slotIndex integer
		local function slotWinner(slotIndex)
			local slot = prizePool.slots[slotIndex]
			local opponent = slot and slot.opponents[1]
			if not opponent or not opponent.opponentData then
				return
			end
			if not opponent.opponentData.players or not opponent.opponentData.players[1] then
				return
			end
			local player = opponent.opponentData.players[1] --[[@as FightersStandardPlayer]]
			return player.displayName, player.pageName, player.flag, table.concat(player.chars or {}, ',')
		end

		local tournament = Json.parseIfTable(Variables.varDefault('tournament_extradata')) or {}
		tournament.winner, tournament.winnerlink, tournament.winnerflag, tournament.winnerheads = slotWinner(1)
		tournament.runnerup, tournament.runneruplink, tournament.runnerupflag, tournament.runnerupheads = slotWinner(2)
		mw.ext.LiquipediaDB.lpdb_tournament('tournament_' .. (Tournament.partialTournamentFromContext().fullName or ''), {
			extradata = Json.stringify(tournament)
		})
	end,
}

return {
	---@param frame Frame
	---@return VNode
	run = function(frame)
		return Controller.run(frame, CustomConfig)
	end,
	---@param frame Frame
	---@return VNode
	runAward = function(frame)
		return Controller.runAward(frame)
	end,
}
