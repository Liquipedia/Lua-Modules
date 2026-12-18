---
-- @Liquipedia
-- page=Module:Features/PlayerSetup/Controller
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Arguments = Lua.import('Module:Arguments')
local Logic = Lua.import('Module:Logic')

local ParseInput = Lua.import('Module:Features/PlayerSetup/Lib/ParseInput')
local Store = Lua.import('Module:Features/PlayerSetup/Api/Store')

local PlayerSetupTable = Lua.import('Module:Features/PlayerSetup/Components/Table')

local Controller = {}

---@param frame Frame
---@return VNode?
function Controller.execute(frame)
	local args = Arguments.getArgs(frame)
	local data = ParseInput.parse(args)
	local columns = ParseInput.getVisibleColumns(data)

	if Logic.isEmpty(columns) then
		return nil
	end

	Store.save(data)

	return PlayerSetupTable{
		columns = columns,
		ref = data.ref,
		isInsideSource = data.isInsideSource,
		formattedDate = data.formattedDate,
		warning = ParseInput.getWarning(data),
	}
end

return Controller
