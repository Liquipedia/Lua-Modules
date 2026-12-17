---
-- @Liquipedia
-- page=Module:MatchSummary
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Logic = Lua.import('Module:Logic')
local Operator = Lua.import('Module:Operator')

local MatchSummary = Lua.import('Module:MatchSummary/Base')
local MatchSummaryWidgets = Lua.import('Module:Widget/Match/Summary/All')
local WidgetUtil = Lua.import('Module:Widget/Util')

---@class WorldOfWarcraftMatchSummaryGameRowComponentProps: MatchSummaryGameRowComponentProps
local GameRowComponentProps = {}

local WorldOfWarcraftMatchSummaryGameRow = MatchSummaryWidgets.GameRow.createComponent(GameRowComponentProps)

---@class WorldOfWarcraftMatchSummary: CustomMatchSummaryInterface
local CustomMatchSummary = {
	GameRow = WorldOfWarcraftMatchSummaryGameRow,
}

---@param args table
---@return Renderable
function CustomMatchSummary.getByMatchId(args)
	return MatchSummary.defaultGetByMatchId(CustomMatchSummary, args, {width = '400px', teamStyle = 'bracket'})
end

---@param props MatchSummaryGameRowProps
---@return Renderable[]
function GameRowComponentProps.createGameOverview(props)
	local game = props.game
	local damp = (game.extradata or {}).damp
	return WidgetUtil.collect(
		Logic.nilIfEmpty(game.length),
		MatchSummaryWidgets.GameRow.mapDisplay(props),
		damp and '(' .. damp .. ')' or nil
	)
end

---@param props MatchSummaryGameRowProps
---@param opponentIndex integer
---@return Renderable
function GameRowComponentProps.createGameOpponentView(props, opponentIndex)
	local players = (props.game.opponents[opponentIndex] or {}).players or {}
	return MatchSummaryWidgets.Characters{
		characters = Array.map(players, Operator.property('character')),
		flipped = opponentIndex == 2,
	}
end

return CustomMatchSummary
