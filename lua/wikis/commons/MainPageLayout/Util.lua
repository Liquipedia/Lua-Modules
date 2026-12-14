---
-- @Liquipedia
-- page=Module:MainPageLayout/Util
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local DateExt = Lua.import('Module:Date/Ext')

local MainPageLayoutUtil = {}

---@enum MainPageBoxId
MainPageLayoutUtil.BoxId = {
	USEFUL_ARTICLES = 1503,
	WANT_TO_HELP = 1504,
	MOBILE_APP = 1505,
	MATCH_TICKER = 1507,
	TOURNAMENTS_TICKER = 1508,
	TRANSFERS = 1509,
	THIS_DAY = 1510,
	HEADLINES = 1511,
	SPECIAL_EVENTS = 1516,
	RANKINGS = 1520,
}

-- for a match ticker filtered independently of the tournaments ticker
MainPageLayoutUtil.MATCH_TICKER_FILTER_GROUP_PREFIX = 'matchticker'
-- for a tournaments ticker with its own filter popover
MainPageLayoutUtil.TOURNAMENTS_TICKER_FILTER_GROUP_PREFIX = 'tournamentsticker'

---@return string
function MainPageLayoutUtil.getYearlyTransferPage()
	return 'Player Transfers/' .. DateExt.getYearOf()
end

---@return string
function MainPageLayoutUtil.getQuarterlyTransferPage()
	return MainPageLayoutUtil.getYearlyTransferPage() .. '/' ..
		DateExt.quarterOf{ ordinalSuffix = true } .. ' Quarter'
end

return MainPageLayoutUtil
