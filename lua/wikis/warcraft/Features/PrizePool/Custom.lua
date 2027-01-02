---
-- @Liquipedia
-- page=Module:Features/PrizePool/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local DateExt = Lua.import('Module:Date/Ext')
local Logic = Lua.import('Module:Logic')
local Namespace = Lua.import('Module:Namespace')
local Table = Lua.import('Module:Table')
local Tournament = Lua.import('Module:Tournament')
local Weight = Lua.import('Module:Weight')

local Controller = Lua.import('Module:Features/PrizePool/Controller')

local AUTOMATION_START_DATE = '2023-10-16'

---@type PrizePoolCustomConfig
local CustomConfig = {
	adjustArgs = function(args)
		-- adjust import settings params
		args.allGroupsUseWdl = Logic.emptyOr(args.allGroupsUseWdl, true)
		args.groupScoreDelimiter = '-'
		-- match2 implemented as of 2023-10-15
		args.import = Logic.nilOr(args.import, DateExt.getContextualDateOrNow() >= AUTOMATION_START_DATE)
	end,
	configDefaults = {
		prizeSummary = false,
		exchangeInfo = false,
		storeLpdb = Namespace.isMain(),
		syncPlayers = true,
		resolveRedirect = true,
	},
	adjustLpdbData = function(record)
		local tournament = Tournament.partialTournamentFromContext()

		record.players = Table.copy(record.opponentplayers or {})

		record.weight = Weight.calc(
			record.individualprizemoney,
			tournament.liquipediaTier,
			record.placement,
			tournament.liquipediaTierType,
			record.type
		)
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
