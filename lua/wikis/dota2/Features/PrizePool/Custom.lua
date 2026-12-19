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

local Controller = Lua.import('Module:Features/PrizePool/Controller')

local TIER_VALUE = {8, 4, 2}

---@param prizeMoney number
---@param tier string?
---@param place integer
---@return integer
local function calculateWeight(prizeMoney, tier, place)
	if Logic.isEmpty(tier) then
		return 0
	end

	local tierValue = TIER_VALUE[tier] or TIER_VALUE[tonumber(tier) or ''] or 1

	return tierValue * math.max(prizeMoney, 0.001) / place
end

---@type PrizePoolCustomConfig
local CustomConfig = {
	adjustLpdbData = function(record, slot)
		record.weight = calculateWeight(
			record.prizemoney,
			Tournament.partialTournamentFromContext().liquipediaTier,
			slot.placeStart
		)

		record.extradata.lis = Variables.varDefault('tournament_lis', '')
		record.extradata.series2 = Variables.varDefault('tournament_series2', '')

		local redirectedTeam = mw.ext.TeamLiquidIntegration.resolve_redirect(record.participant)
		local lpdbPrefix = Variables.varDefault('lpdb_prefix')
		lpdbPrefix = lpdbPrefix and (lpdbPrefix .. '_') or ''

		Variables.varDefine(redirectedTeam .. '_' .. lpdbPrefix .. 'date', record.date)
		Variables.varDefine(lpdbPrefix .. (redirectedTeam:lower()) .. '_prizepoints', record.extradata.prizepoints)
		Variables.varDefine(lpdbPrefix .. (redirectedTeam:lower()) .. '_prizepoints2', record.extradata.prizepoints2)
	end,
}

---@type PrizePoolCustomConfig
local AwardCustomConfig = {
	adjustArgs = function(args)
		args.localcurrency = args.localcurrency or Variables.varDefault('tournament_currency')
	end,
	adjustLpdbData = function(record)
		record.extradata.series2 = Variables.varDefault('tournament_series2', '')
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
		return Controller.runAward(frame, AwardCustomConfig)
	end,
}
