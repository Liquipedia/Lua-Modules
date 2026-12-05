---
-- @Liquipedia
-- page=Module:Features/InfoCard/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Controller = Lua.import('Module:Features/InfoCard/Controller')

local DATA_FIELDS = {}

return {
	run = function(frame) return Controller.run({dataFields = DATA_FIELDS}, frame) end,
}
