---
-- @Liquipedia
-- page=Module:Features/PrizePool/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Logic = Lua.import('Module:Logic')
local Table = Lua.import('Module:Table')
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

	local tierValue = TIER_VALUE[tier] or TIER_VALUE[tonumber(tier)] or 1

	return tierValue * math.max(prizeMoney, 1) / place
end

---@param args table
local function setLocalCurrency(args)
	args.localcurrency = args.localcurrency or Variables.varDefault('tournament_currency')
end

---@type PrizePoolCustomConfig
local CustomConfig = {
	adjustArgs = setLocalCurrency,
	adjustLpdbData = function(record, slot)
		record.weight = calculateWeight(
			record.prizemoney,
			Tournament.partialTournamentFromContext().liquipediaTier,
			slot.placeStart
		)

		record.players = Table.copy(record.opponentplayers or {})

		local team = record.participant or ''
		local lpdbPrefix = Variables.varDefault('lpdb_prefix') or ''

		Variables.varDefine('enddate_' .. lpdbPrefix .. team, record.date)
		Variables.varDefine('ranking' .. lpdbPrefix .. '_' .. (team:lower()) .. '_pointprize', record.extradata.prizepoints)
		Variables.varDefine('ranking' .. lpdbPrefix .. '_' .. (team:lower()) .. '_pointprize2',
			record.extradata.prizepoints2)
	end,
}

---@type PrizePoolCustomConfig
local AwardCustomConfig = {
	adjustArgs = setLocalCurrency,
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
