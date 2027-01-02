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

---@type PrizePoolCustomConfig
local CustomConfig = {
	adjustLpdbData = function(record, slot)
		local tournament = Tournament.partialTournamentFromContext()
		record.weight = Weight.calc(
			record.prizemoney,
			tournament.liquipediaTier,
			slot.placeStart,
			tournament.type,
			tournament.liquipediaTierType
		)

		local participantLower = mw.ustring.lower(record.participant)

		Variables.varDefine(participantLower .. '_prizepoints', record.extradata.prizepoints)
		Variables.varDefine(participantLower .. '_prizepoints2', record.extradata.prizepoints2)
		record.extradata.location = Variables.varDefault('tournament_location_region', '')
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
