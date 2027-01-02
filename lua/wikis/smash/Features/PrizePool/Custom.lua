---
-- @Liquipedia
-- page=Module:Features/PrizePool/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Json = Lua.import('Module:Json')
local Logic = Lua.import('Module:Logic')
local Tournament = Lua.import('Module:Tournament')
local Variables = Lua.import('Module:Variables')

local Opponent = Lua.import('Module:Opponent/Custom')

local Controller = Lua.import('Module:Features/PrizePool/Controller')

local TIER_VALUE = {8, 4, 2}

---@param prizeMoney number
---@param tier string?
---@param place integer
---@param entrants string|number?
---@return integer
local function calculateWeight(prizeMoney, tier, place, entrants)
	local tierValue = TIER_VALUE[tier] or TIER_VALUE[tonumber(tier)] or 1

	return (tierValue * (tonumber(entrants) or 0) + prizeMoney * 0.5) / (place * place)
end

---@type PrizePoolCustomConfig
local CustomConfig = {
	adjustArgs = function(args)
		args.syncPlayers = true
		args.import = Logic.nilOr(Logic.readBoolOrNil(args.import), true)
	end,
	adjustLpdbData = function(record, slot, opponent)
		local isDuo = opponent.opponentData.type == Opponent.duo
		record.weight = calculateWeight(
			record.prizemoney,
			Tournament.partialTournamentFromContext().liquipediaTier,
			slot.placeStart,
			isDuo and Variables.varDefault('doubles_entrants') or Variables.varDefault('tournament_entrants')
		)

		if opponent.opponentData.type == Opponent.solo then
			record.mode = 'singles'
			if opponent.additionalData.LASTVS then
				record.extradata.lastvsflag = opponent.additionalData.LASTVS.players[1].flag
			end
		end

		if isDuo then
			record.mode = 'doubles'
		end

		record.extradata.matchid = opponent.additionalData.LASTVSMATCHID

		record.extradata.circuit = Variables.varDefault('circuit')
		record.extradata.circuit_tier = Variables.varDefault('circuit_tier')
		record.extradata.circuit2 = Variables.varDefault('circuit2')
		record.extradata.circuit2_tier = Variables.varDefault('circuit2_tier')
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
