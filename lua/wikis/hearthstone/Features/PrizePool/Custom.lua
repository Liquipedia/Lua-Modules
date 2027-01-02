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
local TIER_TYPE_MODIFIER = {Showmatch = 0.01, Monthly = 0.4, Weekly = 0.2, Daily = 0.1}

---@param prizeMoney number
---@param tier string?
---@param place integer
---@param tierType string?
---@return number
local function calculateWeight(prizeMoney, tier, place, tierType)
	if Logic.isEmpty(tier) then
		return 0
	end

	local tierValue = TIER_VALUE[tonumber(tier)] or 1

	return tierValue * math.max(prizeMoney, 1) * (TIER_TYPE_MODIFIER[tierType] or 1) / place
end

---@type PrizePoolCustomConfig
local CustomConfig = {
	adjustArgs = function(args)
		args.allGroupsUseWdl = true
	end,
	adjustLpdbData = function(record, slot)
		local tournament = Tournament.partialTournamentFromContext()
		record.weight = calculateWeight(
			record.prizemoney,
			tournament.liquipediaTier,
			slot.placeStart,
			tournament.liquipediaTierType
		)

		local team = record.participant or ''
		local lpdbPrefix = Variables.varDefault('lpdb_prefix') or ''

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
