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
	['Europe'] = 'EU',
	['Turkey'] = 'EU',
	['Benelux'] = 'EU',
	['Iberia'] = 'EU',
	['Nordic Countries'] = 'EU',
	['CIS'] = 'EU',
	['North America'] = 'NA',
	['Central America'] = 'NA',
	['Oceania'] = 'OCE',
	['Latin America'] = 'SAM',
	['Latin America North'] = 'SAM',
	['Latin America South'] = 'SAM',
	['Brazil'] = 'SAM',
	['South America'] = 'SAM',
	['Middle East'] = 'MENA',
	['MENA'] = 'MENA',
	['North Africa'] = 'MENA',
	['Asia'] = 'APAC',
	['Asia-Pacific'] = 'APAC',
	['East Asia'] = 'APAC',
	['Japan'] = 'APAC',
	['China'] = 'APAC',
	['Indonesia'] = 'APAC',
	['India'] = 'APAC',
	['South Asia'] = 'APAC',
	['Africa'] = 'SSA',
	['Sub-Saharan Africa'] = 'SSA',
	['Other'] = 'Other',
	['World'] = 'Other',
	['Americas'] = 'Other',
}

local REGIONS_IN_SUPERREGION = Table.mapValues(Table.groupBy(REGION_TO_SUPERREGION, function(region, superRegion)
	return superRegion
end), function(superRegion)
	return Array.extractKeys(superRegion)
end)

---@type FilterButtonCategory[]
Config.categories = {
	FilterButtonsUtil.tierCategory{
		defaultItems = {'1', '2', '3'},
		expandKey = 'region',
	},
	{
		name = 'region',
		property = 'region',
		expandable = true,
		items = {'EU', 'NA', 'OCE', 'SAM', 'MENA', 'APAC', 'SSA', 'Other'},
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
