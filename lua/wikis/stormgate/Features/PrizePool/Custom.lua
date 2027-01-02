---
-- @Liquipedia
-- page=Module:Features/PrizePool/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Logic = Lua.import('Module:Logic')
local Tournament = Lua.import('Module:Tournament')

local Controller = Lua.import('Module:Features/PrizePool/Controller')
local StarcraftCustom = Lua.import('Module:Features/PrizePool/Custom/Starcraft')

local TIER_TO_FACTOR = {
	8,
	4,
	2,
}
local DEFAULT_PRIZE_VALUE = 0.0001

---@param record placement
---@param slot PrizePoolSlotView
---@return number
local function calculateWeight(record, slot)
	local place = string.lower(record.placement or '')
	if Logic.isEmpty(place) or place == 'l' or place == 'dq' then
		return 0
	end

	local tournamentContext = Tournament.partialTournamentFromContext()

	local tierFactor = TIER_TO_FACTOR[tonumber(tournamentContext.liquipediaTier)] or 1

	local tierTypeFactor = tournamentContext.liquipediaTierType == 'Qualifier' and 0.001 or 1

	local prize = tonumber(record.individualprizemoney) or 0
	prize = prize ~= 0 and prize or DEFAULT_PRIZE_VALUE

	local placementFactor = slot.placeStart or 0
	if place == 'w' or place == 'd' then
		prize = 1
		placementFactor = 1
	end

	return tierFactor * (prize / placementFactor) * tierTypeFactor
end

---@type PrizePoolCustomConfig
local CustomConfig = {
	adjustArgs = StarcraftCustom.adjustPlacementArgs,
	configDefaults = StarcraftCustom.placementConfigDefaults(),
	adjustLpdbData = function(record, slot)
		record.weight = calculateWeight(record, slot)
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
		return Controller.runAward(frame, StarcraftCustom.awardConfig)
	end,
}
