---
-- @Liquipedia
-- page=Module:Features/MapRepresentation/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Controller = Lua.import('Module:Features/MapRepresentation/Controller')

local CustomMapRepresentation = {}

---@param frame Frame
---@return VNode?
function CustomMapRepresentation.run(frame)
	return Controller.execute(frame)
end

return CustomMapRepresentation
