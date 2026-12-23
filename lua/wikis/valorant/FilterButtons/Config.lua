---
-- @Liquipedia
-- page=Module:FilterButtons/Config
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local FilterButtonsUtil = Lua.import('Module:FilterButtons/Util')
local Table = Lua.import('Module:Table')

local Config = {}

local REGION_TO_SUPERREGION = {
	['Europe'] = 'EMEA',
	['Turkey'] = 'EMEA',
	['Middle East'] = 'EMEA',
	['MENA'] = 'EMEA',
	['Arab States'] = 'EMEA',
	['CIS'] = 'EMEA',
	['Levant'] = 'EMEA',
	['Africa'] = 'EMEA',
	['North Africa'] = 'EMEA',
	['Korea'] = 'Pacific',
	['China'] = 'CN',
	['North America'] = 'Americas',
	['Latin America North'] = 'Americas',
	['Latin America South'] = 'Americas',
	['Brazil'] = 'Americas',
	['Asia-Pacific'] = 'Pacific',
	['Taiwan'] = 'Pacific',
	['Hong Kong'] = 'Pacific',
	['Thailand'] = 'Pacific',
	['Oceania'] = 'Pacific',
	['Japan'] = 'Pacific',
	['Vietnam'] = 'Pacific',
	['East Asia'] = 'Pacific',
	['South Asia'] = 'Pacific',
	['Southeast Asia'] = 'Pacific',
	['Asia'] = 'Pacific',
	['India'] = 'Pacific',
	['Indonesia'] = 'Pacific',
	['Other'] = 'Other',
}

local REGIONS_IN_SUPERREGION = Table.mapValues(Table.groupBy(REGION_TO_SUPERREGION, function(region, superRegion)
	return superRegion
end), function(superRegion)
	return Array.extractKeys(superRegion)
end)

---@type FilterButtonCategory[]
Config.categories = {
	FilterButtonsUtil.tierCategory{
		defaultItems = { '1', '2', '3' },
		expandKey = 'region',
	},
	{
		name = 'region',
		property = 'region',
		expandable = true,
		items = { 'Americas', 'CN', 'EMEA', 'Pacific', 'Other', },
		defaultItem = 'Other',
		itemToPropertyValues = function(region)
			-- Input is a region
			if REGION_TO_SUPERREGION[region] then
				return table.concat(REGIONS_IN_SUPERREGION[REGION_TO_SUPERREGION[region]], ',')
			end
			-- Input is a superRegion
			if REGIONS_IN_SUPERREGION[region] then
				return table.concat(REGIONS_IN_SUPERREGION[region], ',')
			end
			-- Unknown input
			return ''
		end,
		itemIsValid = function(region)
			return REGION_TO_SUPERREGION[region] ~= nil
		end,
		transform = function(region)
			return REGION_TO_SUPERREGION[region] or region
		end,
	},
}

return Config
