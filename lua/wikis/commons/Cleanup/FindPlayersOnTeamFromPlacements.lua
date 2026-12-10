---
-- @Liquipedia
-- page=Module:Cleanup/FindPlayersOnTeamFromPlacements
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Arguments = Lua.import('Module:Arguments')
local Array = Lua.import('Module:Array')
local Info = Lua.import('Module:Info', {loadData = true})
local Logic = Lua.import('Module:Logic')
local Opponent = Lua.import('Module:Opponent/Custom')
local PlayerDisplay = Lua.import('Module:Player/Display/Custom')
local Table = Lua.import('Module:Table')

local Condition = Lua.import('Module:Condition')
local ConditionTree = Condition.Tree
local ConditionNode = Condition.Node
local Comparator = Condition.Comparator
local BooleanOperator = Condition.BooleanOperator
local ColumnName = Condition.ColumnName

local List = Lua.import('Module:Widget/List')

local DEFAULT_PLAYER_LIMIT = Info.config.defaultMaxPlayersPerPlacement or 10

local FindPlayersOnTeamFromPlacements = {}

---@param frame Frame
---@return Renderable
function FindPlayersOnTeamFromPlacements.get(frame)
	local args = Arguments.getArgs(frame)
	assert(args.team, 'No player(s) specified')
	local team = mw.ext.TeamLiquidIntegration.resolve_redirect(args.team)

	local conditions = ConditionTree(BooleanOperator.any):add(Array.mapRange(1, DEFAULT_PLAYER_LIMIT, function(index)
		return ConditionNode(ColumnName('opponentplayers_p' .. index .. 'team'), Comparator.eq, team)
	end))

	local data = mw.ext.LiquipediaDB.lpdb('placement', {
		conditions = tostring(conditions),
		query = 'opponentplayers, date',
		order = 'date desc',
		limit = 5000,
	})

	local players = {}
	Array.forEach(data, function(item)
		for prefix, player, index in Table.iter.pairsByPrefix(item.opponentplayers, 'p', {strict = true}) do
			if item.opponentplayers[prefix .. 'team'] == team then
				players[player] = players[player] or Table.merge(
					{date = item.date},
					Opponent.playerFromLpdbStruct(item.opponentplayers, index)
				)
			end
		end
	end)

	return List.Unordered{
		children = Array.map(Array.extractValues(players), function(player)
			return {
				PlayerDisplay.InlinePlayer{player = player},
				' - last result from: ',
				player.date,
			}
		end)
	}
end

return FindPlayersOnTeamFromPlacements
