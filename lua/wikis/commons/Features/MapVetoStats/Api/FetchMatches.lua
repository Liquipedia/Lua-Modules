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

--- Returns the matches of the given tournament(s), oldest first.
---@param args table
---@return table[]
function FetchMatches.run(args)
	local spec = TournamentStructure.readMatchGroupsSpec(args) or TournamentStructure.currentPageSpec()

	local matches = {}
	Lpdb.executeMassQuery('match2', {
		conditions = tostring(TournamentStructure.getMatch2Filter(spec)),
		query = 'extradata, match2opponents, match2games',
		order = 'date asc',
	}, function(match)
		table.insert(matches, match)
	end)

	return matches
end

return FetchMatches
