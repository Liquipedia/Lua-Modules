---
-- @Liquipedia
-- page=Module:Features/PrizePool/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Abbreviation = Lua.import('Module:Abbreviation')
local Logic = Lua.import('Module:Logic')
local Tournament = Lua.import('Module:Tournament')
local Variables = Lua.import('Module:Variables')

local Controller = Lua.import('Module:Features/PrizePool/Controller')

local TIER_VALUE = {8, 4, 2}

---@param prizeMoney number
---@param tier string?
---@param place integer
---@return number
local function calculateWeight(prizeMoney, tier, place)
	if Logic.isEmpty(tier) then
		return 0
	end

	local tierValue = TIER_VALUE[tier] or TIER_VALUE[tonumber(tier)] or 1

	return tierValue * math.max(prizeMoney, 1) / place
end

---@type PrizePoolCustomConfig
local CustomConfig = {
	specialStatuses = {
		DNS = {
			active = function(args)
				return Logic.readBool(args.dns)
			end,
			display = function()
				return Abbreviation.make{text = 'DNS', title = 'Did not start'}
			end,
			lpdb = 'DNS',
		},
		DNPQ = {
			active = function(args)
				return Logic.readBool(args.dnpq)
			end,
			display = function()
				return Abbreviation.make{text = 'DNPQ', title = 'Did not pre-qualify'}
			end,
			lpdb = 'DNPQ',
		},
		DNQ = {
			active = function(args)
				return Logic.readBool(args.dnq)
			end,
			display = function()
				return Abbreviation.make{text = 'DNQ', title = 'Did not qualify'}
			end,
			lpdb = 'DNQ',
		},
		NC = {
			active = function(args)
				return Logic.readBool(args.nc)
			end,
			display = function()
				return Abbreviation.make{text = 'NC', title = 'Not classified'}
			end,
			lpdb = 'NC',
		},
	},
	adjustLpdbData = function(record, slot)
		record.weight = calculateWeight(
			record.prizemoney,
			Tournament.partialTournamentFromContext().liquipediaTier,
			slot.placeStart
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
