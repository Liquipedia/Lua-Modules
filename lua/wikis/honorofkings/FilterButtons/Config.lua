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

local VERSION_TO_GAME = {
	['aovas'] = 'Honor of Kings',
	['hok'] = 'Honor of Kings',
	['hokic'] = 'Honor of Kings',
	['Honor of Kings'] = 'Honor of Kings',
	['Honor of Kings (KIC Version)'] = 'Honor of Kings',
	['Honor of Kings (Asian Games Version)'] = 'Honor of Kings',
	['aov'] = 'Arena of Valor',
	['Arena of Valor'] = 'Arena of Valor',
}

local VERSIONS_IN_GAME = Table.mapValues(Table.groupBy(VERSION_TO_GAME, function(version, baseGame)
	return baseGame
end), function(group)
	return Array.extractKeys(group)
end)

---@type FilterButtonCategory[]
Config.categories = {
	FilterButtonsUtil.tierCategory{
		defaultItems = { '1', '2', '3' },
		expandKey = 'game',
	},
	{
		name = 'game',
		property = 'game',
		expandable = true,
		items = { 'Honor of Kings', 'Arena of Valor'},
		itemToPropertyValues = function(game)
			-- Input is a specific version
			if VERSION_TO_GAME[game] then
				return table.concat(VERSIONS_IN_GAME[VERSION_TO_GAME[game]], ',')
			end
			-- Input is already a base game
			if VERSIONS_IN_GAME[game] then
				return table.concat(VERSIONS_IN_GAME[game], ',')
			end
			-- Unknown input
			return ''
		end,
		itemIsValid = function(game)
			return VERSION_TO_GAME[game] ~= nil
		end,
		transform = function(game)
			local baseGame = VERSION_TO_GAME[game] or game
			local icon = Lua.import('Module:Game').icon({ game = baseGame, noSpan = true, noLink = true, size = '20x20px' })
			return icon .. '&nbsp;' .. baseGame
		end
	},
}

return Config
