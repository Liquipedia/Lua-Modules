---
-- @Liquipedia
-- page=Module:FilterButtons/Config
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local FilterButtonsUtil = Lua.import('Module:FilterButtons/Util')

local GENERAL_TIER_TYPE = FilterButtonsUtil.GENERAL_TIER_TYPE

local Config = {}

Config.categories = {
	FilterButtonsUtil.tierCategory{
		defaultItems = {'curated'},
		hasFeatured = true,
		featuredByDefault = true,
		expandKey = "liquipediatiertype",
	},
	FilterButtonsUtil.tierTypeCategory{
		load = function(category)
			category.items = {GENERAL_TIER_TYPE, 'Online Stage', 'Monthly', 'Weekly', 'Qualifier', 'Showmatch'}
		end,
		defaultItems = {GENERAL_TIER_TYPE, 'Online Stage'},
	},
}

return Config
