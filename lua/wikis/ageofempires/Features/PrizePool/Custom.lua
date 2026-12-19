---
-- @Liquipedia
-- page=Module:Features/PrizePool/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Json = Lua.import('Module:Json')
local Logic = Lua.import('Module:Logic')
local Tournament = Lua.import('Module:Tournament')
local Variables = Lua.import('Module:Variables')

local Opponent = Lua.import('Module:Opponent/Custom')

local Controller = Lua.import('Module:Features/PrizePool/Controller')

local QUALIFIER = 'Qualifier'
local TIER_VALUE = {10, 6, 4, 2}

---@param prizeMoney number
---@param tier string?
---@param place integer
---@param type string?
---@param tiertype string?
---@return integer
local function calculateWeight(prizeMoney, tier, place, type, tiertype)
	if Logic.isEmpty(tier) then
		return 0
	end

	local tierValue = TIER_VALUE[tier] or TIER_VALUE[tonumber(tier) or ''] or 1
	if tiertype == QUALIFIER then
		tierValue = tierValue * 0.1
	end
	local onlineFactor = type == 'Online' and 0.65 or 1

	return tierValue * math.max(prizeMoney, 0.001) / place * onlineFactor
end

---@type PrizePoolCustomConfig
local CustomConfig = {
	adjustArgs = function(args)
		args.syncPlayers = true
		args.import = Logic.nilOr(Logic.readBoolOrNil(args.import), false)
	end,
	adjustLpdbData = function(record, slot, opponent)
		local tournament = Tournament.partialTournamentFromContext()

		record.weight = calculateWeight(
			record.prizemoney,
			tournament.liquipediaTier,
			slot.placeStart,
			tournament.type,
			tournament.liquipediaTierType
		)
		if opponent.opponentData.type == Opponent.solo then
			-- legacy extradata, to be removed once unused
			record.extradata.participantname = opponent.opponentData.players[1].displayName
			record.extradata.participantteam = opponent.opponentData.players[1].team

			if opponent.additionalData.LASTVS then
				record.extradata.lastvsflag = opponent.additionalData.LASTVS.players[1].flag
				record.extradata.lastvsname = opponent.additionalData.LASTVS.players[1].displayName
			end
		end

		record.extradata.patch = Variables.varDefault('tournament_patch')

		Variables.varDefine(record.objectName .. '_pointprize', record.extradata.prizepoints)
		Variables.varDefine(record.objectName .. '_pointprize2', record.extradata.prizepoints2)

		if tournament.liquipediaTierType == QUALIFIER and record.qualified == 1 then
			record.extradata.notabilitymod = '0'
		end

		-- Variable to communicate with TeamCards
		Variables.varDefine('enddate_' .. record.participant, record.date)
		Variables.varDefine(record.objectName .. '_extradata', Json.stringify(record.extradata))
	end,
}

---@type PrizePoolCustomConfig
local AwardCustomConfig = {
	adjustArgs = function(args)
		args.localcurrency = args.localcurrency or Variables.varDefault('tournament_currency')
	end,
	adjustLpdbData = function(record)
		record.extradata.patch = Variables.varDefault('tournament_patch')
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
