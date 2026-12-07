---
-- @Liquipedia
-- page=Module:FilterButtons/Config
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local FilterButtonsUtil = Lua.import('Module:FilterButtons/Util')
local Game = Lua.import('Module:Game')
local Html = Lua.import('Module:Widget/Html')

local Config = {}

---@type FilterButtonCategory[]
Config.categories = {
	FilterButtonsUtil.tierCategory{
		defaultItems = {'1', '2', '3'},
		expandKey = "game",
	},
	{
		name = 'game',
		property = 'game',
		items = {'fc 27', 'fc 26', 'fc mobile', 'fc online'},
		expandable = true,
		transform = function(game)
			return Html.Fragment{
				children = {
					Game.icon{game = game, noSpan = true, noLink = true, size = '20x20px'},
					'&nbsp;',
					Game.text{game = game, noLink = true, useAbbreviation = true},
				}
			}
		end
	}
}

return Config
