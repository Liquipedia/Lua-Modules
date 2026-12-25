---
-- @Liquipedia
-- page=Module:Features/MapVetoStats/Controller
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Arguments = Lua.import('Module:Arguments')
local Logic = Lua.import('Module:Logic')

local Html = Lua.import('Module:Widget/Html')

local FetchMatches = Lua.import('Module:Features/MapVetoStats/Api/FetchMatches')
local MapVetoStatsTable = Lua.import('Module:Features/MapVetoStats/Components/Table')
local ParseVeto = Lua.import('Module:Features/MapVetoStats/Lib/ParseVeto')
local Types = Lua.import('Module:Features/MapVetoStats/Types')

local Controller = {}

---@param frame Frame
---@return Renderable
function Controller.execute(frame)
	local args = Arguments.getArgs(frame)
	local opponents = ParseVeto.run(FetchMatches.run(args))

	if Logic.isEmpty(opponents) then
		return Html.I{children = Types.NO_RESULTS_MESSAGE}
	end

	return MapVetoStatsTable{opponents = opponents}
end

return Controller
