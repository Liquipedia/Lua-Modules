---
-- @Liquipedia
-- page=Module:ResultsTable/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Abbreviation = Lua.import('Module:Abbreviation')
local Class = Lua.import('Module:Class')
local String = Lua.import('Module:StringUtils')

local ResultsTable = Lua.import('Module:ResultsTable')
local AwardsTable = Lua.import('Module:ResultsTable/Award')

local CustomResultsTable = {}

-- Template entry point
---@param args table
---@return VNode
function CustomResultsTable.results(args)
	local resultsTable = ResultsTable(args)

	-- overwrite functions
	resultsTable.processVsData = CustomResultsTable.processVsData

	return resultsTable:create():build()
end

---@param args table
---@return VNode
function CustomResultsTable.awards(args)
	return AwardsTable(args):create():build()
end

---Adjusts the lastvs display for fortnite
---@param placement table
---@return string, string?
function CustomResultsTable:processVsData(placement)
	local lastVs = placement.lastvsdata

	if String.isNotEmpty(lastVs.groupscore) then
		return placement.groupscore, Abbreviation.make{text = 'Grp S.', title = 'Group Stage'}
	end

	-- return empty strings for non group scores since it is a BattleRoyale wiki
	return '', ''
end

return Class.export(CustomResultsTable, {exports = {'results', 'awards'}})
