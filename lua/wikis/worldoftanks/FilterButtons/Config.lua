---
-- @Liquipedia
-- page=Module:FilterButtons/Config
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local FilterButtonsUtil = Lua.import('Module:FilterButtons/Util')
local Game = Lua.import('Module:Game')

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
		expandable = true,
		load = function(category)
			category.items = Game.listGames({ordered = true})
		end,
		transform = function(game)
			return Game.icon({game = game, noSpan = true, noLink = true, size = '20x20px'}) ..
				'&nbsp;' .. Game.name({game = game})
		end
	}
}

return Config
