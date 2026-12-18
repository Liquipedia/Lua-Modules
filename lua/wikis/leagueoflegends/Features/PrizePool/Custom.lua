---
-- @Liquipedia
-- page=Module:Features/PrizePool/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local HighlightConditions = Lua.import('Module:HighlightConditions')
local Logic = Lua.import('Module:Logic')
local Tournament = Lua.import('Module:Tournament')
local Variables = Lua.import('Module:Variables')

local Controller = Lua.import('Module:Features/PrizePool/Controller')

local TIER_VALUE = {8, 4, 2}
local TIER_TYPE_MODIFIER = {Showmatch = 0, Misc = 0.25, Qualifier = 0.25, Monthly = 0.4, Weekly = 0.1}

---@param prizeMoney number
---@param tier string?
---@param place integer
---@param tierType string?
---@param isHighlighted boolean
---@return number
local function calculateWeight(prizeMoney, tier, place, tierType, isHighlighted)
	if Logic.isEmpty(tier) then
		return 0
	end

	local tierValue = TIER_VALUE[tier] or TIER_VALUE[tonumber(tier) or ''] or 1
	local prizeFactor = (1000000 + prizeMoney) / 1000000
	local tierTypeFactor = TIER_TYPE_MODIFIER[tierType] or 1
	local highlightedFactor = isHighlighted and 2 or 1

	return prizeFactor * tierValue * tierTypeFactor * highlightedFactor / place
end

---@type PrizePoolCustomConfig
local CustomConfig = {
	adjustArgs = function(args)
		args.allGroupsUseWdl = Logic.nilOr(Logic.readBoolOrNil(args.allGroupsUseWdl), true)
	end,
	adjustLpdbData = function(record, slot)
		local tournamentContext = Tournament.partialTournamentFromContext()

		record.publishertier = tournamentContext.publisherTier or ''
		record.weight = calculateWeight(
			record.prizemoney,
			tournamentContext.liquipediaTier,
			slot.placeStart,
			tournamentContext.liquipediaTierType,
			HighlightConditions.tournament(record)
		)

		local team = record.participant or ''
		local lpdbPrefix = Variables.varDefault('lpdb_prefix', '')

		Variables.varDefine('enddate_' .. lpdbPrefix .. team, record.date)
		Variables.varDefine('ranking' .. lpdbPrefix .. '_' .. (team:lower()) .. '_pointprize', record.extradata.prizepoints)
		Variables.varDefine('ranking' .. lpdbPrefix .. '_' .. (team:lower()) .. '_pointprize2',
			record.extradata.prizepoints2)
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
