---
-- @Liquipedia
-- page=Module:Features/PrizePool/Api/FetchStages
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local TournamentStructure = Lua.import('Module:TournamentStructure')

local FetchStages = {}

--- The group tables and brackets of the spec, grouped by tournament stage.
---@param spec MatchGroupsSpec
---@return table
function FetchStages.fetch(spec)
	return TournamentStructure.fetchStages(spec)
end

return FetchStages
