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
		items = {'champions', 'sv', 'tcg', 'go', 'unite'},
		transform = function(game)
			return Game.icon({game = game, noSpan = true, noLink = true, size = '36x36px'})
		end
	}
}

return Config
