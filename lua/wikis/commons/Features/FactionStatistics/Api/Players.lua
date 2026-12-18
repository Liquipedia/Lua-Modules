---
-- @Liquipedia
-- page=Module:Features/FactionStatistics/Api/Players
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local DateExt = Lua.import('Module:Date/Ext')
local Game = Lua.import('Module:Game')
local Logic = Lua.import('Module:Logic')
local Lpdb = Lua.import('Module:Lpdb')
local Tier = Lua.import('Module:Tier/Utils')

local Condition = Lua.import('Module:Condition')
local ConditionTree = Condition.Tree
local ConditionNode = Condition.Node
local Comparator = Condition.Comparator
local BooleanOperator = Condition.BooleanOperator
local ColumnName = Condition.ColumnName
local ConditionUtil = Condition.Util

local Types = Lua.import('Module:Features/FactionStatistics/Types')

local Api = {}

---@param args table
---@param player string
---@param versus string?
---@return string
function Api.getMatchConditions(args, player, versus)
	local tiers = Array.map(Array.parseCommaSeparatedString(args.tiers), Tier.toIdentifier)
	tiers = Logic.emptyOr(tiers, Types.DEFAULT_TIERS) --[[@as integer[] ]]

	local tierTypes = Array.parseCommaSeparatedString(args.tierTypes or '!Qualifier')
	tierTypes = Array.map(tierTypes, function(tierType)
		return tierType == Types.DEFAULT_TIER_TYPE and '' or tierType
	end)

	local conditions = ConditionTree(BooleanOperator.all):add{
		ConditionNode(ColumnName('finished'), Comparator.eq, 1), -- only finished matches
		ConditionNode(ColumnName('winner'), Comparator.neq, ''), -- expect a winner
		ConditionNode(ColumnName('status'), Comparator.neq, 'notplayed'), -- i.e. ignore not played matches
		ConditionNode(ColumnName('date'), Comparator.neq, DateExt.defaultDate), --i.e. wrongly set up
		ConditionUtil.anyOf(ColumnName('liquipediatier'), tiers),
		ConditionUtil.anyOf(ColumnName('liquipediatiertype'), tierTypes),
	}

	local startDate = DateExt.readTimestamp(args.sdate)
	if startDate then
		conditions:add(ConditionNode(ColumnName('date'), Comparator.ge, startDate))
	end

	local endDate = DateExt.readTimestamp(args.edate)
	if endDate then
		conditions:add(ConditionNode(ColumnName('date'), Comparator.le, endDate))
	end

	if versus then
		conditions:add{
			ConditionNode(ColumnName('opponent'), Comparator.eq, player),
			ConditionNode(ColumnName('opponent'), Comparator.eq, versus),
		}
	elseif Logic.readBool(args.onlySolo) then
		conditions:add(ConditionNode(ColumnName('opponent'), Comparator.eq, player))
	else
		conditions:add(ConditionNode(ColumnName('player'), Comparator.eq, player))
	end

	local game = Game.toIdentifier{game = args.game, useDefault = false}
	if game then
		conditions:add(ConditionNode(ColumnName('game'), Comparator.eq, game))
	end

	return tostring(conditions)
end

---@param props {conditions: string, process: fun(record: match2)}
function Api.getMatchData(props)
	Lpdb.executeMassQuery('match2', {
		conditions = props.conditions,
		query = 'match2id, bestof, match2opponents, winner, type',
	}, props.process)
end

---@param matchIds string[]
---@param player string
---@param versus string?
---@return string
function Api.getMapConditions(matchIds, player, versus)
	---@param opponent string
	---@return ConditionTree
	local toOpponentCondition = function(opponent)
		return ConditionTree(BooleanOperator.any):add{
			ConditionNode(ColumnName('opponent1', 'extradata'), Comparator.eq, opponent),
			ConditionNode(ColumnName('opponent2', 'extradata'), Comparator.eq, opponent),
		}
	end

	local conditions = ConditionTree(BooleanOperator.all):add{
		ConditionNode(ColumnName('winner'), Comparator.neq, ''), -- expect a winner
		ConditionNode(ColumnName('status'), Comparator.neq, 'notplayed'), -- i.e. ignore not played maps
		ConditionNode(ColumnName('date'), Comparator.neq, DateExt.defaultDate), --i.e. wrongly set up
		toOpponentCondition(player),
		ConditionUtil.anyOf(ColumnName('match2id'), matchIds),
		versus and toOpponentCondition(versus) or nil,
	}

	return tostring(conditions)
end

---@param props {conditions: string, process: fun(record: match2game)}
function Api.getMapData(props)
	Lpdb.executeMassQuery('match2game', {
		conditions = props.conditions,
		query = 'map, extradata, opponents, winner',
	}, props.process)
end

return Api
