---
-- @Liquipedia
-- page=Module:FilterButtons/Config
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Config = {}
local FilterButtonsUtil = Lua.import('Module:FilterButtons/Util')
local Game = Lua.import('Module:Game')
local Html = Lua.import('Module:Widget/Html')

---@type FilterButtonCategory[]
Config.categories = {
	FilterButtonsUtil.tierCategory(),
	{
		name = 'game',
		property = 'game',
		load = function(category)
			category.items = Game.listGames{ordered = true}
		end,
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
