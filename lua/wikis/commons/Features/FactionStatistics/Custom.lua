---
-- @Liquipedia
-- page=Module:Features/FactionStatistics/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Controller = Lua.import('Module:Features/FactionStatistics/Controller')

return {
	mapsStats = Controller.mapsStats,
	playerStats = Controller.playerStats,
}
