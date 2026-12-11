---
-- @Liquipedia
-- page=Module:Features/MapRepresentation/Controller
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Arguments = Lua.import('Module:Arguments')
local TournamentStructure = Lua.import('Module:TournamentStructure')

local MapRepresentationTable = Lua.import('Module:Features/MapRepresentation/Components/Table')
local Maps = Lua.import('Module:Features/MapRepresentation/Lib/Maps')
local Matches = Lua.import('Module:Features/MapRepresentation/Api/Matches')

local Controller = {}

---@param frame Frame
---@return VNode?
function Controller.execute(frame)
	local args = Arguments.getArgs(frame)
	local spec = TournamentStructure.readMatchGroupsSpec(args) or TournamentStructure.currentPageSpec()

	local games = Matches.fetchGames(spec)
	local maps, total = Maps.countMaps(games)
	if #maps == 0 then
		return nil
	end

	return MapRepresentationTable{maps = maps, total = total}
end

return Controller
