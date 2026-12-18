---
-- @Liquipedia
-- page=Module:Features/PrizePool/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Logic = Lua.import('Module:Logic')
local Tournament = Lua.import('Module:Tournament')
local Variables = Lua.import('Module:Variables')

local Opponent = Lua.import('Module:Opponent/Custom')

local Controller = Lua.import('Module:Features/PrizePool/Controller')

local TIER_VALUE = {8, 4, 2}

---@param prizeMoney number
---@param tier string?
---@param place integer
---@return integer
local function calculateWeight(prizeMoney, tier, place)
	local tierValue = TIER_VALUE[tier] or TIER_VALUE[tonumber(tier)] or 1

	return (tierValue * Variables.varDefault('tournament_entrants', 0) + prizeMoney * 0.5) / (place * place)
end

---@type PrizePoolCustomConfig
local CustomConfig = {
	adjustArgs = function(args)
		args.syncPlayers = true
		args.import = Logic.nilOr(Logic.readBoolOrNil(args.import), true)
	end,
	adjustLpdbData = function(record, slot, opponent)
		local tournament = Tournament.partialTournamentFromContext()
		record.weight = calculateWeight(
			record.prizemoney,
			tournament.liquipediaTier,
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
