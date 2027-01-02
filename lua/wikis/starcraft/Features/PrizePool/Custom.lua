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
local TIER_TO_BASE_WEIGHT = {
	2000,
	200,
	20
}

---@param record placement
---@param slot PrizePoolSlotView
---@return number
local function calculateWeight(record, slot)
	local tournamentContext = Tournament.partialTournamentFromContext()

	local offlineFactor = tournamentContext.type == 'Offline' and 1.5 or 1

	local placementFactor = (slot.placeStart + slot.placeEnd) / 2

	local isQualifierOrShowMatch = tournamentContext.liquipediaTierType == 'Qualifier'
		or tournamentContext.liquipediaTierType == 'Showmatch'

	local tierFactor = isQualifierOrShowMatch and 0.5
		or TIER_TO_FACTOR[tonumber(tournamentContext.liquipediaTier)]
		or 1

	local baseWeight = isQualifierOrShowMatch and 0
		or TIER_TO_BASE_WEIGHT[tonumber(tournamentContext.liquipediaTier)]
		or 10

	return offlineFactor * tierFactor * (record.individualprizemoney + baseWeight / placementFactor) / placementFactor
end

---@type PrizePoolCustomConfig
local CustomConfig = {
	adjustArgs = function(args)
		StarcraftCustom.adjustPlacementArgs(args)
		args.import = Logic.emptyOr(args.import, true)
	end,
	configDefaults = StarcraftCustom.placementConfigDefaults(),
	adjustLpdbData = function(record, slot)
		record.weight = calculateWeight(record, slot)
		StarcraftCustom.adjustLpdbData(record)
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
