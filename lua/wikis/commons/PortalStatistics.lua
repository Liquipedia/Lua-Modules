---
-- @Liquipedia
-- page=Module:PortalStatistics
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local FnUtil = Lua.import('Module:FnUtil')

-- Every #invoke only needs a single statistic, so the modules are only imported once their function is used.
return {
	gameEarningsChart = FnUtil.lazilyDefineFunction(function()
		return Lua.import('Module:PortalStatistics/GameEarningsChart').gameEarningsChart
	end),
	modeEarningsChart = FnUtil.lazilyDefineFunction(function()
		return Lua.import('Module:PortalStatistics/ModeEarningsChart').modeEarningsChart
	end),
	topEarningsChart = FnUtil.lazilyDefineFunction(function()
		return Lua.import('Module:PortalStatistics/TopEarningsChart').topEarningsChart
	end),
	coverageStatistics = FnUtil.lazilyDefineFunction(function()
		return Lua.import('Module:PortalStatistics/CoverageStatistics').coverageStatistics
	end),
	coverageMatchTable = FnUtil.lazilyDefineFunction(function()
		return Lua.import('Module:PortalStatistics/CoverageMatchTable').coverageMatchTable
	end),
	coverageTournamentTable = FnUtil.lazilyDefineFunction(function()
		return Lua.import('Module:PortalStatistics/CoverageTournamentTable').coverageTournamentTable
	end),
	prizepoolBreakdown = FnUtil.lazilyDefineFunction(function()
		return Lua.import('Module:PortalStatistics/PrizepoolBreakdown').prizepoolBreakdown
	end),
	pieChartBreakdown = FnUtil.lazilyDefineFunction(function()
		return Lua.import('Module:PortalStatistics/PieChartBreakdown').pieChartBreakdown
	end),
	earningsTable = FnUtil.lazilyDefineFunction(function()
		return Lua.import('Module:PortalStatistics/EarningsTable').earningsTable
	end),
	playerAgeTable = FnUtil.lazilyDefineFunction(function()
		return Lua.import('Module:PortalStatistics/PlayerAgeTable').playerAgeTable
	end),
}
