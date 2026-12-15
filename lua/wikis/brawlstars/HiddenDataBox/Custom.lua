---
-- @Liquipedia
-- page=Module:HiddenDataBox/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Class = Lua.import('Module:Class')
local Variables = Lua.import('Module:Variables')

local BasicHiddenDataBox = Lua.import('Module:HiddenDataBox')
local CustomHiddenDataBox = {}

---@param args table
---@return VNode
function CustomHiddenDataBox.run(args)
	BasicHiddenDataBox.addCustomVariables = CustomHiddenDataBox.addCustomVariables
	return BasicHiddenDataBox.run(args)
end

---@param args table
---@param queryResult table
function CustomHiddenDataBox.addCustomVariables(args, queryResult)

	local endDate = Variables.varDefault('tournament_enddate')
	local startDate = Variables.varDefault('tournament_startdate')
	if startDate == endDate then
		Variables.varDefine('date', endDate)
	else
		Variables.varDefine('edate', endDate)
		Variables.varDefine('sdate', startDate)
	end
end

return Class.export(CustomHiddenDataBox, {exports = {'run'}})
