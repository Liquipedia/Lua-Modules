---
-- @Liquipedia
-- page=Module:TournamentStructure
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local FnUtil = Lua.import('Module:FnUtil')
local Json = Lua.import('Module:Json')
local MatchGroupUtil = Lua.import('Module:MatchGroup/Util/Custom')
local Namespace = Lua.import('Module:Namespace')
local Page = Lua.import('Module:Page')
local String = Lua.import('Module:StringUtils')
local Table = Lua.import('Module:Table')
local TypeUtil = Lua.import('Module:TypeUtil')

local Condition = Lua.import('Module:Condition')
local ConditionTree = Condition.Tree
local ConditionNode = Condition.Node
local Comparator = Condition.Comparator
local BooleanOperator = Condition.BooleanOperator
local ColumnName = Condition.ColumnName

local FULL_PAGENAME = mw.title.getCurrentTitle().prefixedText

local TournamentStructure = {types = {}}

---@alias MatchGroupsSpec {matchGroupIds: string[], pageNames: string[][]}
TournamentStructure.types.MatchGroupsSpec = TypeUtil.struct{
	matchGroupIds = TypeUtil.array('string'),
	pageNames = TypeUtil.array(TypeUtil.array('string')),
}

--- Extracts a match group spec from an arguments table. The match group spec is formed using tournamentX=
--- and matchGroupIdX= params, and is used by LPDB fetch functions to know which match groups to fetch.
--- Namespace and tournament stage are suppored for pages names. Namespace is supported for match group IDs.
--- Example of template arguments:
--- |tournament1=PiG Sty Festival
--- |tournament2=StayAtHome Story Cup/4#Group Stage 2
--- |tournament3=User:(16thSq) Kuro/Master Swan Open/64
--- |matchGroupId1=Z1lDMZPiGA
--- |matchGroupId2=Liquipedia_wnbxUh4Vm1
---@param args table
---@return MatchGroupsSpec?
function TournamentStructure.readMatchGroupsSpec(args)
	local matchGroupIds = {args.id}
	table.insert(matchGroupIds, args.matchGroupId)
	for _, id in Table.iter.pairsByPrefix(args, 'matchGroupId') do
		table.insert(matchGroupIds, id)
	end

	local listsOfPageNames = {}
	for _, pageNamesInput in Table.iter.pairsByPrefix(args, 'tournament', {requireIndex = false}) do
		table.insert(listsOfPageNames, Json.parseIfTable(pageNamesInput) or {pageNamesInput})
	end

	local function resolve(rawPageName)
		local namespaceName, basePageName, stageName = Page.splitPageName(rawPageName)

		-- args.ns is deprecated
		if not namespaceName and args.ns then
			namespaceName = Namespace.nameFromId(args.ns)
		end

		local pageName = String.isNotEmpty(basePageName)
			and Page.createPageName(namespaceName, basePageName)
			or FULL_PAGENAME
		local redirectedPage = mw.title.new(TournamentStructure._resolveRedirect(pageName))
		redirectedPage.fragment = stageName or ''
		assert(redirectedPage, 'Invalid page name "' .. pageName .. '"')
		return redirectedPage.fullText
	end

	if #matchGroupIds ~= 0 or #listsOfPageNames ~= 0 then
		return {
			matchGroupIds = matchGroupIds,
			pageNames = Array.map(listsOfPageNames, function(pageNames)
				return Array.map(pageNames, resolve)
			end),
		}
	else
		return nil
	end
end

---@return MatchGroupsSpec
function TournamentStructure.currentPageSpec()
	return {
		matchGroupIds = {},
		pageNames = {{FULL_PAGENAME}},
	}
end

TournamentStructure._resolveRedirect = FnUtil.memoize(function(pageName)
	return mw.ext.TeamLiquidIntegration.resolve_redirect(pageName)
end)

--- Builds a filter (condition string) for a given matchGroupId
---@param matchGroupId string
---@return ConditionTree
function TournamentStructure.getMatchGroupFilter(matchGroupId)
	local namespaceName = matchGroupId:match('^(%w+)_')
	return ConditionTree(BooleanOperator.all):add{
		ConditionNode(ColumnName('match2bracketid'), Comparator.eq, matchGroupId),
		namespaceName and ConditionNode(
			ColumnName('namespace'), Comparator.eq, Namespace.idFromName(namespaceName)
		) or nil
	}
end

--- Builds a filter (condition string) for a given matchGroupType and pageName
---@param matchGroupType string
---@param pageNames string[]
---@return ConditionTree
function TournamentStructure.getPageNamesFilter(matchGroupType, pageNames)
	local pageClauses = Array.map(pageNames, FnUtil.curry(TournamentStructure.getPageNameFilter, matchGroupType))
	return ConditionTree(BooleanOperator.any):add(pageClauses)
end

---@private
---@param matchGroupType string
---@return ColumnName?
TournamentStructure._getColumnName = FnUtil.memoize(function (matchGroupType)
	if matchGroupType == 'bracket' then
		return ColumnName('sectionheader', 'match2bracketdata')
	elseif matchGroupType == 'standingstable' then
		return ColumnName('stagename', 'extradata')
	end
end)

--- Builds a filter (condition string) for a given matchGroupType and pageName
---@param matchGroupType string
---@param pageName string
---@return ConditionTree
function TournamentStructure.getPageNameFilter(matchGroupType, pageName)
	local namespaceName, basePageName, stageName = Page.splitPageName(pageName)
	local condition = ConditionTree(BooleanOperator.all)
	if namespaceName then
		condition:add(ConditionNode(
			ColumnName('namespace'), Comparator.eq, Namespace.idFromName(namespaceName)
		))
	end
	condition:add(ConditionNode(ColumnName('pagename'), Comparator.eq, basePageName:gsub('%s', '_')))
	if stageName then
		condition:add(ConditionNode(
			TournamentStructure._getColumnName(matchGroupType),
			Comparator.eq,
			stageName
		))
	end
	return condition
end

--- Converts a match group spec to a standing record filter. Returns a filter string for use in LPDB queries.
---@param spec MatchGroupsSpec
---@return ConditionTree
function TournamentStructure.getGroupTableFilter(spec)
	local whereClauses = Array.map(spec.pageNames, function(pageName)
		return TournamentStructure.getPageNamesFilter('standingstable', pageName)
	end)

	return ConditionTree(BooleanOperator.any):add(whereClauses)
end

--- Converts a match group spec to a match2 record filter. Returns a filter string for use in LPDB queries.
---@param spec MatchGroupsSpec
---@return ConditionTree
function TournamentStructure.getMatch2Filter(spec)
	local whereClauses = Array.extend(
		Array.map(spec.matchGroupIds, TournamentStructure.getMatchGroupFilter),
		Array.map(spec.pageNames, function(pageName)
				return TournamentStructure.getPageNamesFilter('bracket', pageName)
			end)
	)
	return ConditionTree(BooleanOperator.any):add(whereClauses)
end

--- Queries and returns a list of matches using the provided match group spec.
---@param spec MatchGroupsSpec
---@return MatchGroupUtilMatch[]
function TournamentStructure.fetchMatches(spec)
	return Array.map(
		mw.ext.LiquipediaDB.lpdb('match2', {
			conditions = tostring(TournamentStructure.getMatch2Filter(spec)),
			limit = 5000,
		}),
		MatchGroupUtil.matchFromRecord
	)
end

return TournamentStructure
