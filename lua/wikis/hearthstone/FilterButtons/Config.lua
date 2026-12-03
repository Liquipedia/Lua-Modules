---
-- @Liquipedia
-- page=Module:FilterButtons/Config
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local FilterButtonsUtil = Lua.import('Module:FilterButtons/Util')
local Config = {}

---@type FilterButtonCategory[]
Config.categories = {
	FilterButtonsUtil.tierCategory{
		defaultItems = {'1', '2', '3', '4'},
		expandKey = "liquipediatiertype",
	},
	FilterButtonsUtil.tierTypeCategory(),
}

return Config
