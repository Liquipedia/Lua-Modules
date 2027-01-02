---
-- @Liquipedia
-- page=Module:Features/PrizePool/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local HighlightConditions = Lua.import('Module:HighlightConditions')
local Json = Lua.import('Module:Json')
local Logic = Lua.import('Module:Logic')
local Lpdb = Lua.import('Module:Lpdb')
local Namespace = Lua.import('Module:Namespace')
local Tier = Lua.import('Module:Tier/Utils')
local Tournament = Lua.import('Module:Tournament')
local Variables = Lua.import('Module:Variables')

local Opponent = Lua.import('Module:Opponent')

local Controller = Lua.import('Module:Features/PrizePool/Controller')

local TIER_VALUE = {10, 6, 4, 2}
local TYPE_MODIFIER = {offline = 1, ['offline/online'] = 0.75, ['online/offline'] = 0.75, default = 0.65}

---Calculates sorting weight based on a number of inputs
---@param prizeMoney number
---@param tier string?
---@param place integer
---@param type string
---@param isHighlighted boolean
---@return integer
local function calculateWeight(prizeMoney, tier, place, type, isHighlighted)
	if Logic.isEmpty(tier) then
		return 0
	end

	local tierValue = TIER_VALUE[Tier.toNumber(tier)] or 1

	return tierValue * math.max(prizeMoney, 0.1) * (isHighlighted and 2 or 1) *
		(TYPE_MODIFIER[type:lower()] or TYPE_MODIFIER.default) / (prizeMoney > 0 and place or 1)
end

---@param options table
local function disableStorageOutsideMain(options)
	if not Namespace.isMain() or Lpdb.isStorageDisabled() then
		options.storeLpdb = false
	end
end

---@type PrizePoolCustomConfig
local CustomConfig = {
	adjustArgs = function(args)
		Variables.varDefine('prizepool_resultName', args.resultName)

		if Logic.readBool(args.qualifier) then
			local extradata = Json.parseIfTable(Variables.varDefault('tournament_extradata')) or {}
			extradata.qualifier = '1' -- This is the new field, rest are just what Infobox League sets
			mw.ext.LiquipediaDB.lpdb_tournament('tournament_'.. (Tournament.partialTournamentFromContext().fullName or ''), {
				extradata = Json.stringify(extradata)
			})
		end
	end,
	-- Turn off automations
	configDefaults = {
		prizeSummary = false,
		autoExchange = false,
		exchangeInfo = false,
	},
	adjustConfig = disableStorageOutsideMain,
	adjustLpdbData = function(record, slot, opponent, prizePool)
		local tournament = Tournament.partialTournamentFromContext()

		record.publishertier = Variables.varDefault('tournament_valve_tier', '')
		if not Logic.readBool(slot.args.dq) then
			record.weight = calculateWeight(
				record.prizemoney,
				tournament.liquipediaTier,
				slot.placeStart,
				tournament.type or '',
				HighlightConditions.tournament(record, {onlyHighlightOnValue = 'Major Championship'})
			)
		end

		Variables.varDefine('prizepoints_' .. record.participant, record.extradata.prizepoints)
		Variables.varDefine('prizepoints2_' .. record.participant, record.extradata.prizepoints2)
		Variables.varDefine('enddate_' .. record.participant, record.date)
		Variables.varDefine('placement_' .. record.participant, record.placement)

		if (record.groupscore or ''):len() > 10 then
			record.extradata.groupscore = record.groupscore
			Variables.varDefine('groupscore_' .. record.participant, record.groupscore)
			record.groupscore = 'custom'
		end

		if opponent.additionalData.LASTVS and opponent.additionalData.LASTVS.type == Opponent.solo then
			record.extradata.lastvsflag = opponent.additionalData.LASTVS.players[1].flag
		end

		record.extradata.scorename = prizePool.args.resultName
		record.tournament = prizePool.args.tournamentName or record.tournament

		if slot.args.forceQualified ~= nil then
			record.qualified = Logic.readBool(slot.args.forceQualified) and 1 or 0
		end

		if record.opponenttype == Opponent.solo then
			record.extradata.participantteam = record.players.p1team
		end
	end,
}

---@type PrizePoolCustomConfig
local AwardCustomConfig = {
	adjustArgs = function(args)
		args.localcurrency = args.localcurrency or Variables.varDefault('tournament_currency')
	end,
	configDefaults = {
		autoExchange = false,
		exchangeInfo = false,
	},
	adjustConfig = disableStorageOutsideMain,
	adjustLpdbData = function(record, slot, opponent, prizePool)
		record.extradata.scorename = prizePool.args['custom-name']
		record.tournament = prizePool.args['tournament name'] or record.tournament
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
