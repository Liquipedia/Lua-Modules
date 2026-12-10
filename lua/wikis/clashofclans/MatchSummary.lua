---
-- @Liquipedia
-- page=Module:MatchSummary
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Abbreviation = Lua.import('Module:Abbreviation')
local Array = Lua.import('Module:Array')
local Operator = Lua.import('Module:Operator')
local Table = Lua.import('Module:Table')

local MatchSummary = Lua.import('Module:MatchSummary/Base')

local Html = Lua.import('Module:Widget/Html')
local MatchSummaryWidgets = Lua.import('Module:Widget/Match/Summary/All')
local WidgetUtil = Lua.import('Module:Widget/Util')

---@class ClashofClansMatchSummaryGameRowComponentProps: MatchSummaryGameRowComponentProps
local GameRowComponentProps = {}

local ClashofClansMatchSummaryGameRow = MatchSummaryWidgets.GameRow.createComponent(GameRowComponentProps)

---@class ClashofClansMatchSummary: CustomMatchSummaryInterface
local CustomMatchSummary = {
	GameRow = ClashofClansMatchSummaryGameRow,
}

---@param args table
---@return Renderable
function CustomMatchSummary.getByMatchId(args)
	return MatchSummary.defaultGetByMatchId(CustomMatchSummary, args, {width = '400px'})
end

---@param game MatchGroupUtilGame
---@return boolean
function CustomMatchSummary.gameFilter(game)
	return Table.isNotEmpty(Array.map(game.opponents, Operator.property('score')))
end

---@param props MatchSummaryGameRowProps
---@return Renderable
function GameRowComponentProps.createGameOverview(props)
	local gameName = 'Game ' .. props.gameIndex
	if props.game.status == 'notplayed' then
		return Html.S{children = gameName}
	end
	return gameName
end

---@param props MatchSummaryGameRowProps
---@param opponentIndex integer
---@return Renderable[]
function GameRowComponentProps.createGameOpponentView(props, opponentIndex)
	local game = props.game
	local extradata = game.extradata or {}
	local percentage = (extradata.percentages or {})[opponentIndex]
	local time = (extradata.times or {})[opponentIndex]
	return WidgetUtil.collect(
		Html.Div{
			css = {width = '16px'},
			children = MatchSummaryWidgets.GameRow.scoreDisplay(game, opponentIndex),
		},
		percentage and Html.Div{
			css = {['font-size'] = '80%', width = '48px'},
			children = Abbreviation.make{text = '(' .. percentage .. '%)', title = 'Average Damage Percentage'},
		} or nil,
		time and Html.Div{
			css = {['font-size'] = '80%', width = '40px'},
			children = Abbreviation.make{text = '(' .. os.date('%M:%S', time) .. ')', title = 'Total Time'},
		} or nil
	)
end

return CustomMatchSummary
