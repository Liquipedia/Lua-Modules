---
-- @Liquipedia
-- page=Module:Features/PrizePool/Api/FetchStages
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local TournamentStructure = Lua.import('Module:TournamentStructure')

local Condition = Lua.import('Module:Condition')
local ConditionTree = Condition.Tree
local ConditionNode = Condition.Node
local Comparator = Condition.Comparator
local BooleanOperator = Condition.BooleanOperator
local ColumnName = Condition.ColumnName

--- Reads the group tables and brackets of a match groups spec.
local FetchStages = {}

--- The standings tables of the spec's pages, each with the index of its page group as `stageIndex`.
---@param spec MatchGroupsSpec
---@return standingstable[]
function FetchStages.standingsTables(spec)
	return Array.flatMap(spec.pageNames, function(pageNames, stageIndex)
		local standingsTables = mw.ext.LiquipediaDB.lpdb('standingstable', {
			query = 'namespace, pagename, standingsindex, title, extradata, matches, type, config',
			conditions = tostring(TournamentStructure.getPageNamesFilter('standingstable', pageNames)),
			limit = 5000,
		})
		return Array.map(standingsTables, function(standingsTable)
			standingsTable.stageIndex = stageIndex
			return standingsTable
		end)
	end)
end

--- The entries of the last round of a standings table; nil if it has no rounds.
---@param standingsTable standingstable
---@return standingsentry[]?
function FetchStages.standingsEntries(standingsTable)
	local roundIndex = (standingsTable.extradata or {}).roundcount
	if not roundIndex then
		return
	end

	return mw.ext.LiquipediaDB.lpdb('standingsentry', {
		conditions = tostring(ConditionTree(BooleanOperator.all):add{
			ConditionNode('standingsindex', Comparator.eq, standingsTable.standingsindex),
			ConditionNode('pagename', Comparator.eq, standingsTable.pagename),
			ConditionNode('roundindex', Comparator.eq, roundIndex),
		}),
		limit = 1000,
		query = 'scoreboard, currentstatus, extradata, opponenttype, '
			.. 'opponentname, opponenttemplate, opponentplayers, placement'
	})
end

---@param filter AbstractConditionNode
---@return match2[]
local function fetchBracketMatches(filter)
	local condition = ConditionTree(BooleanOperator.all):add{
		ConditionNode(ColumnName('type', 'match2bracketdata'), Comparator.eq, 'bracket'),
		filter
	}
	return mw.ext.LiquipediaDB.lpdb('match2', {
		conditions = tostring(condition),
		limit = 5000,
	})
end

--- The bracket matches of the spec: one list per match group id, then one list per page group
--- whose matches carry the index of the page group as `stageIndex`.
---@param spec MatchGroupsSpec
---@return match2[][] byMatchGroupId
---@return match2[][] byPageGroup
function FetchStages.bracketMatches(spec)
	local byMatchGroupId = Array.map(spec.matchGroupIds, function(matchGroupId)
		return fetchBracketMatches(TournamentStructure.getMatchGroupFilter(matchGroupId))
	end)

	local byPageGroup = Array.map(spec.pageNames, function(pageNames, stageIndex)
		return Array.map(
			fetchBracketMatches(TournamentStructure.getPageNamesFilter('bracket', pageNames)),
			function(match)
				match.stageIndex = stageIndex
				return match
			end
		)
	end)

	return byMatchGroupId, byPageGroup
end

return FetchStages
