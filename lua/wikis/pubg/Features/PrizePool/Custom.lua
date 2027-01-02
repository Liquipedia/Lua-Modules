---
-- @Liquipedia
-- page=Module:Features/PrizePool/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Tournament = Lua.import('Module:Tournament')
local Variables = Lua.import('Module:Variables')
local Weight = Lua.import('Module:Weight')

local Controller = Lua.import('Module:Features/PrizePool/Controller')

---@param args table
local function setLocalCurrency(args)
	args.localcurrency = args.localcurrency or Variables.varDefault('tournament_currency')
end

---@type PrizePoolCustomConfig
local CustomConfig = {
	adjustArgs = setLocalCurrency,
	adjustLpdbData = function(record, slot)
		local tournament = Tournament.partialTournamentFromContext()

		record.weight = Weight.calc(
			record.prizemoney,
			tournament.liquipediaTier,
			slot.placeStart,
			tournament.type,
			tournament.liquipediaTierType
		)

		Variables.varDefine(mw.ustring.lower(record.participant) .. '_prizepoints', record.extradata.prizepoints)
		Variables.varDefine(mw.ustring.lower(record.participant) .. '_prizepoints2', record.extradata.prizepoints2)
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
