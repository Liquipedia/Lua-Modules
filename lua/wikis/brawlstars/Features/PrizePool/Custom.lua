---
-- @Liquipedia
-- page=Module:Features/PrizePool/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Logic = Lua.import('Module:Logic')
local Namespace = Lua.import('Module:Namespace')
local Table = Lua.import('Module:Table')
local Tournament = Lua.import('Module:Tournament')
local Variables = Lua.import('Module:Variables')

local Opponent = Lua.import('Module:Opponent/Custom')

local Controller = Lua.import('Module:Features/PrizePool/Controller')

-- Brawlstars is still in the process of tier conversion
-- hence "Monthly" is needed here until that is done
local TIER_VALUE = {16, 8, 4, 2, Monthly = 2}

local TYPE_MODIFIER = {offline = 1, ['offline/online'] = 0.75, ['online/offline'] = 0.75, default = 0.65}

---Calculates sorting weight based on a number of inputs
---@param prizeMoney number
---@param tier string?
---@param place integer
---@param type string?
---@return integer
local function calculateWeight(prizeMoney, tier, place, type)
	if Logic.isEmpty(tier) then
		return 0
	end

	local tierValue = TIER_VALUE[tier] or TIER_VALUE[tonumber(tier)] or 1

	return tierValue * math.max(prizeMoney, 0.1) * (TYPE_MODIFIER[(type or ''):lower()] or TYPE_MODIFIER.default) / place
end

---@type PrizePoolCustomConfig
local CustomConfig = {
	adjustArgs = function(args)
		args.allGroupsUseWdl = true
		args.groupScoreDelimiter = '-'
	end,
	adjustConfig = function(options)
		if not Namespace.isMain() then
			options.storeLpdb = false
		end
	end,
	adjustLpdbData = function(record, slot, opponent)
		local tournament = Tournament.partialTournamentFromContext()

		record.weight = calculateWeight(
			record.prizemoney,
			tournament.liquipediaTier,
			slot.placeStart,
			tournament.type
		)

		Variables.varDefine(mw.ustring.lower(record.participant) .. '_prizepoints', record.extradata.prizepoints)
		Variables.varDefine(mw.ustring.lower(record.participant) .. '_prizepoints2', record.extradata.prizepoints2)

		if not Opponent.isTbd(opponent.opponentData) then
			Variables.varDefine('qualified_' .. record.opponentname, record.qualified)
		end

		-- legacy stuff still used by other modules
		record.extradata = Table.merge(record.extradata or {}, {
			qualified = record.qualified,
			series = tournament.series,
		})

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
