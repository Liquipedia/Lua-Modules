---
-- @Liquipedia
-- page=Module:Features/PlayerSetup/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Controller = Lua.import('Module:Features/PlayerSetup/Controller')

local CustomPlayerSetup = {}

---@param frame Frame
---@return VNode?
function CustomPlayerSetup.run(frame)
	return Controller.execute(frame)
end

return CustomPlayerSetup
