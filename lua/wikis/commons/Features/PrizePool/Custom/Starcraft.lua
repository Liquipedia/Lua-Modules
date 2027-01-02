---
-- @Liquipedia
-- page=Module:Features/PrizePool/Custom/Starcraft
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Logic = Lua.import('Module:Logic')
local Namespace = Lua.import('Module:Namespace')
local Opponent = Lua.import('Module:Opponent/Custom')
local Variables = Lua.import('Module:Variables')

--- Prize pool customization the StarCraft wikis share.
local StarcraftCustom = {}

--- Argument defaults and fixed settings of placement prize pools.
---@param args table
function StarcraftCustom.adjustPlacementArgs(args)
	-- set some default values
	args.prizesummary = Logic.emptyOr(args.prizesummary, false)
	args.exchangeinfo = Logic.emptyOr(args.exchangeinfo, false)
	args.syncPlayers = Logic.emptyOr(args.syncPlayers, true)
	args.placementsExtendImportLimit = Logic.emptyOr(args.placementsExtendImportLimit, true)

	-- adjust import settings params
	args.allGroupsUseWdl = Logic.emptyOr(args.allGroupsUseWdl, true)

	-- fixed setting
	args.resolveRedirect = true
	args.groupScoreDelimiter = '-'
end

---@return table<string, any>
function StarcraftCustom.placementConfigDefaults()
	return {storeLpdb = Namespace.isMain()}
end

--- Adds the tournament mod, and the prize pool index to the object name of team records.
---@param record placement
function StarcraftCustom.adjustLpdbData(record)
	record.extradata.mod = Variables.varDefault('tournament_mod')

	if record.opponenttype == Opponent.team then
		local prizePoolIndex = tonumber(Variables.varDefault('prizepool_index')) or 0
		record.objectName = record.objectName .. '_' .. prizePoolIndex
	end
end

---@type PrizePoolCustomConfig
StarcraftCustom.awardConfig = {
	adjustArgs = function(args)
		-- set some default values
		args.prizesummary = Logic.emptyOr(args.prizesummary, false)
		args.exchangeinfo = Logic.emptyOr(args.exchangeinfo, false)
		args.storelpdb = Logic.emptyOr(args.storelpdb, Namespace.isMain())
		args.syncPlayers = Logic.emptyOr(args.syncPlayers, true)

		-- fixed setting
		args.resolveRedirect = true
	end,
	adjustLpdbData = StarcraftCustom.adjustLpdbData,
}

return StarcraftCustom
