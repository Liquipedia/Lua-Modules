---
-- @Liquipedia
-- page=Module:FilterButtons/Config
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local FilterButtonsUtil = Lua.import('Module:FilterButtons/Util')
local Tier = Lua.import('Module:Tier/Utils')

local GENERAL_TIER_TYPE = FilterButtonsUtil.GENERAL_TIER_TYPE

local Config = {}

Config.categories = {
	{
		name = 'liquipediatier',
		property = 'liquipediaTier',
		load = function(category)
			category.items = {}
			for _, tier in Tier.iterate('tiers') do
				table.insert(category.items, tier.value)
			end
		end,
		defaultItems = {'curated'},
		transform = function(tier)
			return Tier.toName(tier)
		end,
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
