---
-- @Liquipedia
-- page=Module:FilterButtons/Util
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local FnUtil = Lua.import('Module:FnUtil')
local Logic = Lua.import('Module:Logic')
local String = Lua.import('Module:StringUtils')
local Table = Lua.import('Module:Table')
local Tier = Lua.import('Module:Tier/Custom')

local FilterButtonsUtil = {}

-- Tier type filter value for tournaments and matches without a tier type, named after Module:Tier/Utils' default
FilterButtonsUtil.GENERAL_TIER_TYPE = 'General'

---A filter category on tiers
---@param overrides table? fields replacing the defaults, such as `defaultItems`
---@return FilterButtonCategory
function FilterButtonsUtil.tierCategory(overrides)
	return Table.mergeInto({
		name = 'liquipediatier',
		property = 'liquipediaTier',
		load = function(category)
			category.items = {}
			for _, tier in Tier.iterate('tiers') do
				table.insert(category.items, tier.value)
			end
		end,
		transform = function(tier)
			return Tier.toName(tier)
		end,
	}, overrides)
end

---A filter category on tier types, led by `General` for tournaments and matches without a tier type
---@param overrides table? fields replacing the defaults, such as a `load` with a fixed list of tier types
---@return FilterButtonCategory
function FilterButtonsUtil.tierTypeCategory(overrides)
	return Table.mergeInto({
		name = 'liquipediatiertype',
		property = 'liquipediaTierType',
		expandable = true,
		load = function(category)
			category.items = {FilterButtonsUtil.GENERAL_TIER_TYPE}
			for _, tierType in Tier.iterate('tierTypes') do
				table.insert(category.items, tierType.value)
			end
		end,
		defaultItem = FilterButtonsUtil.GENERAL_TIER_TYPE,
		itemIsValid = String.isNotEmpty,
		transform = function(tierType)
			if tierType == FilterButtonsUtil.GENERAL_TIER_TYPE then
				return tierType
			end
			return select(2, Tier.toName(1, tierType))
		end,
	}, overrides)
end

---Fills in the items and default items of a filter category
---@param category FilterButtonCategory
function FilterButtonsUtil.loadCategory(category)
	-- categories are shared module data mutated below; load once even if rendered multiple times
	if category.loaded then
		return
	end

	if category.load then
		category.load(category)
	end

	if category.order then
		Array.orderInPlaceBy(category.items, category.order)
	end

	local itemToPropertyValues = category.itemToPropertyValues or FnUtil.identity
	category.defaultItems = Array.map(
		Logic.emptyOr(category.defaultItems, category.items) --[[ @as string[] ]],
		itemToPropertyValues
	)
	category.loaded = true
end

return FilterButtonsUtil
