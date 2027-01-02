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

local TIER_TO_FACTOR = {
	10,
	6,
	4,
	2,
}
local TIERTYPE_TO_FACTOR = {
	['Qualifier'] = 0.5,
	['Show Match'] = 0.25,
	['Misc'] = 0.2,
}

---@param prizeMoney number
---@param tier string?
---@param place integer|string
---@param tournamentType string?
---@param tiertype string?
---@return integer
local function calculateWeight(prizeMoney, tier, place, tournamentType, tiertype)
	if Logic.isEmpty(place) or place == 'l' or place == 'dq' then
		return 0
	end

	local placementFactor = tonumber(place)
	local prizeMoneyToCalculate = prizeMoney or 0
	if place == 'w' or place == 'd' then
		prizeMoneyToCalculate = prizeMoneyToCalculate == 0 and 0.1 or 2
		placementFactor = 1
	end
	if prizeMoneyToCalculate == 0 then
		prizeMoneyToCalculate = 0.1
	end

	local tierFactor = TIER_TO_FACTOR[tonumber(tier)] or 1
	local tiertypeFactor = TIERTYPE_TO_FACTOR[tiertype] or 1
	local tournamentTypeFactor = tournamentType == 'Online' and 0.65 or 1

	return tierFactor * (prizeMoneyToCalculate / placementFactor) * tiertypeFactor * tournamentTypeFactor
end

---@type PrizePoolCustomConfig
local CustomConfig = {
	adjustArgs = function(args)
		args.localcurrency = args.localcurrency or Variables.varDefault('tournament_currency')
	end,
	adjustLpdbData = function(record, slot)
		local tournament = Tournament.partialTournamentFromContext()
		record.weight = calculateWeight(
			record.prizemoney,
			tournament.liquipediaTier,
			slot.placeStart,
			tournament.type,
			tournament.liquipediaTierType
		)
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
