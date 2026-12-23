---
-- @Liquipedia
-- page=Module:Features/PrizePool/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Json = Lua.import('Module:Json')
local Logic = Lua.import('Module:Logic')
local Tournament = Lua.import('Module:Tournament')
local Variables = Lua.import('Module:Variables')

local Controller = Lua.import('Module:Features/PrizePool/Controller')
local PrizePoolTypes = Lua.import('Module:Features/PrizePool/Types')

local PrizeType = PrizePoolTypes.PrizeType

local TIER_VALUE = {32, 16, 8, 4, 2}
local TYPE_MODIFIER = {Online = 0.65}

---@param prizeMoney number
---@param tier string?
---@param place integer
---@param type string?
---@return integer
local function calculateWeight(prizeMoney, tier, place, type)
	if Logic.isEmpty(tier) then
		return 0
	end

	local tierValue = TIER_VALUE[tier] or TIER_VALUE[tonumber(tier) or ''] or 1

	return tierValue * math.max(prizeMoney, 1) * (TYPE_MODIFIER[type] or 1) / place
end

---@param data placement
---@param siPoints number|string?
local function addSiDatapoint(data, siPoints)
	local pageName = mw.title.getCurrentTitle().fullText
	mw.ext.LiquipediaDB.lpdb_datapoint('si_points_' .. pageName .. '_' .. data.placement .. '_' .. data.participant,
		Json.stringifySubTables{
			type = 'si_points',
			name = data.participant,
			date = data.date,
			information = siPoints,
			extradata = {
				placement = data.placement,
			},
		}
	)
end

---@type PrizePoolCustomConfig
local CustomConfig = {
	adjustArgs = function(args)
		args.allGroupsUseWdl = true
	end,
	adjustLpdbData = function(record, slot, opponent, prizePool)
		local tournament = Tournament.partialTournamentFromContext()

		record.weight = calculateWeight(
			record.prizemoney,
			tournament.liquipediaTier,
			slot.placeStart,
			tournament.type
		)

		local sixInvitePoints = Array.filter(prizePool.prizes, function (prize)
			return prize.type == PrizeType.POINTS and prize.data.title == 'SI'
		end)[1]

		if sixInvitePoints then
			local points = opponent.reward(sixInvitePoints.id)
			---for points it can never be boolean
			---@cast points -boolean
			addSiDatapoint(record, points)
		end

		Variables.varDefine(record.participant:lower() .. '_prizepoints', record.extradata.prizepoints)
		Variables.varDefine(record.participant:lower() .. '_prizepoints2', record.extradata.prizepoints2)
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
