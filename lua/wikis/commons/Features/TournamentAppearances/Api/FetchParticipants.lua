---
-- @Liquipedia
-- page=Module:Features/TournamentAppearances/Api/FetchParticipants
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Condition = Lua.import('Module:Condition')
local Lpdb = Lua.import('Module:Lpdb')

local ConditionTree = Condition.Tree
local ConditionNode = Condition.Node
local Comparator = Condition.Comparator
local BooleanOperator = Condition.BooleanOperator
local ColumnName = Condition.ColumnName
local ConditionUtil = Condition.Util

local FetchParticipants = {}

---@param props {pageNames: string[], config: TournamentAppearancesConfig,
---parseFromPlacement: fun(placement: placement)}
function FetchParticipants.run(props)
	Lpdb.executeMassQuery('placement', {
		conditions = FetchParticipants._buildConditions(props.pageNames, props.config),
		limit = 1000,
		order = 'date asc',
		query = 'opponentplayers, opponenttype, opponentname, parent, date, placement, opponenttemplate',
	}, props.parseFromPlacement)
end

---@param pageNames string[]
---@param config TournamentAppearancesConfig
---@return string
function FetchParticipants._buildConditions(pageNames, config)
	local conditions = ConditionTree(BooleanOperator.all):add{
		ConditionUtil.noneOf(ColumnName('opponentplayers'), {'', '[]'}),
		ConditionUtil.noneOf(ColumnName('opponentname'), {'TBD', 'Definitions', ''}),
		ConditionNode(ColumnName('mode'), Comparator.neq, 'award_individual'),
		ConditionUtil.anyOf(ColumnName('parent'), pageNames)
	}

	if config.restrictToFirstPrizePool then
		conditions:add(ConditionNode(ColumnName('prizepoolindex'), Comparator.eq, 1))
	end

	return tostring(conditions)
end

return FetchParticipants
