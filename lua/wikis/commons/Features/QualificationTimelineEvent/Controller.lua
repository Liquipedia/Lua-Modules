---
-- @Liquipedia
-- page=Module:Features/QualificationTimelineEvent/Controller
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Arguments = Lua.import('Module:Arguments')

local FetchMatch = Lua.import('Module:Features/QualificationTimelineEvent/Api/FetchMatch')
local ParseInput = Lua.import('Module:Features/QualificationTimelineEvent/Lib/ParseInput')

local QualificationTimelineEvent = Lua.import('Module:Features/QualificationTimelineEvent/Components/Event')

local Controller = {}

---@param frame Frame
---@return Renderable
function Controller.execute(frame)
	local input = ParseInput.read(Arguments.getArgs(frame))

	return QualificationTimelineEvent{
		match = FetchMatch.run(input.bracketId, input.matchId),
		results = input.results,
		explanation = input.explanation,
	}
end

return Controller
