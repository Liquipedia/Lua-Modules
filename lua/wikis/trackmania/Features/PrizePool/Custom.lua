---
-- @Liquipedia
-- page=Module:Features/PrizePool/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Logic = Lua.import('Module:Logic')
local Tournament = Lua.import('Module:Tournament')
local Variables = Lua.import('Module:Variables')

local Controller = Lua.import('Module:Features/PrizePool/Controller')
local PrizePoolTypes = Lua.import('Module:Features/PrizePool/Types')

local PrizeType = PrizePoolTypes.PrizeType

local PRIZE_TITLE_WORLD_TOUR = 'WT'

local TIER_VALUE = {8, 4, 2}
local TYPE_MODIFIER = {Online = 0.65}

---@param prizeMoney number
---@param tier string?
---@param place integer
---@param type string?
---@return integer
local function calculateWeight(prizeMoney, tier, place, type)
	if Logic.isEmpty(tier) then
		return 0
	end

	local tierValue = TIER_VALUE[tonumber(tier)] or 1

	return tierValue * (prizeMoney * 1000 + 1000 - place) / place * (TYPE_MODIFIER[type] or 1)
end

---@type PrizePoolCustomConfig
local CustomConfig = {
	adjustArgs = function(args)
		args.syncPlayers = true
	end,
	adjustLpdbData = function(record, slot, opponent, prizePool)
		local tournament = Tournament.partialTournamentFromContext()

		record.weight = calculateWeight(
			record.prizemoney,
			tournament.liquipediaTier,
			slot.placeStart,
			tournament.type
		)

		local worldTourPoints = Array.filter(prizePool.prizes, function (prize)
			return prize.type == PrizeType.POINTS and prize.data.title == PRIZE_TITLE_WORLD_TOUR
		end)[1]

		if worldTourPoints then
			local points = opponent.reward(worldTourPoints.id)
			---for points it can never be boolean
			---@cast points -boolean
			record.extradata.prizepoints = points
			record.extradata.prizepointsTitle = 'wt_points'
		end

		Variables.varDefine(record.participant:lower() .. '_prizepoints', record.extradata.prizepoints)
		Variables.varDefine(record.participant:lower() .. '_prizepointsTitle', record.extradata.prizepointsTitle)
		Variables.varDefine(record.participant:lower() .. '_prizepoints2', record.extradata.prizepoints2)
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
