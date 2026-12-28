---
-- @Liquipedia
-- page=Module:Features/MapVetoStats/Api/FetchMatches
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Lpdb = Lua.import('Module:Lpdb')
local TournamentStructure = Lua.import('Module:TournamentStructure')

local FetchMatches = {}

--- Calls onMatch on each match of the given tournament(s), oldest first.
---@param spec MatchGroupsSpec
---@param onMatch fun(match: table)
function FetchMatches.run(spec, onMatch)
	Lpdb.executeMassQuery('match2', {
		conditions = tostring(TournamentStructure.getMatch2Filter(spec)),
		query = 'extradata, match2opponents, match2games',
		order = 'date asc',
	}, function(match)
		onMatch(match)
	end)
end

return FetchMatches
