---
-- @Liquipedia
-- page=Module:Features/PrizePool/Lib/Stages
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local TournamentStructure = Lua.import('Module:TournamentStructure')

local Stages = {}

--- Whether a record group is a group table (standings table) rather than a bracket.
---@param recordGroup table
---@return boolean
function Stages.isGroupTable(recordGroup)
	return TournamentStructure.isGroupTable(recordGroup)
end

return Stages
