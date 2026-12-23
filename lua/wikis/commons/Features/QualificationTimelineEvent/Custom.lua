---
-- @Liquipedia
-- page=Module:Features/QualificationTimelineEvent/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Controller = Lua.import('Module:Features/QualificationTimelineEvent/Controller')

return {
	run = function(frame)
		return Controller.execute(frame)
	end
}
