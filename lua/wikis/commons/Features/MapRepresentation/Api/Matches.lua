---
-- @Liquipedia
-- page=Module:Features/MapRepresentation/Api/Matches
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Operator = Lua.import('Module:Operator')
local TournamentStructure = Lua.import('Module:TournamentStructure')

local Matches = {}

---@param spec MatchGroupsSpec
---@return MatchGroupUtilGame[]
function Matches.fetchGames(spec)
	return Array.flatMap(TournamentStructure.fetchMatches(spec), Operator.property('games'))
end

return Matches
