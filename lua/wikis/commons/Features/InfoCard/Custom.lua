---
-- @Liquipedia
-- page=Module:Features/InfoCard/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Arguments = Lua.import('Module:Arguments')

local Controller = Lua.import('Module:Features/InfoCard/Controller')

local DATA_FIELDS = {}

return {
	---@param frame Frame
	---@return VNode
	run = function(frame) return Controller.run({dataFields = DATA_FIELDS}, Arguments.getArgs(frame)) end,
}
