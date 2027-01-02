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

local Opponent = Lua.import('Module:Opponent')

local Controller = Lua.import('Module:Features/PrizePool/Controller')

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

	local tierValue = TIER_VALUE[tier] or TIER_VALUE[tonumber(tier) or ''] or 1

	return tierValue + tierValue * prizeMoney * (TYPE_MODIFIER[type] or 1) / place
end

---@type PrizePoolCustomConfig
local CustomConfig = {
	adjustArgs = function(args)
		args.allGroupsUseWdl = true
	end,
	adjustLpdbData = function(record, slot, opponent)
		local tournament = Tournament.partialTournamentFromContext()
		record.weight = calculateWeight(
			record.prizemoney,
			tournament.liquipediaTier,
			slot.placeStart,
			tournament.type
		)

		record.extradata.series = tournament.series or ''
		record.extradata.liquipediatiertype2 = Variables.varDefault('tournament_tiertype2', '')
		record.extradata.notabilitymod = Variables.varDefault('tournament_notability_mod', '1')

		local participantLower = mw.ustring.lower(record.participant)

		Variables.varDefine(participantLower .. '_prizepoints', record.extradata.prizepoints)
		Variables.varDefine(participantLower .. '_prizepoints2', record.extradata.prizepoints2)
		Variables.varDefine('enddate_'.. participantLower, record.date)

		if Opponent.isTbd(opponent.opponentData) then
			Variables.varDefine('minimum_secured', record.extradata.prizepoints)
		end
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
