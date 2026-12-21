---
-- @Liquipedia
-- page=Module:MatchSummary
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Logic = Lua.import('Module:Logic')

local Html = Lua.import('Module:Widget/Html')
local Link = Lua.import('Module:Widget/Basic/Link')
local WidgetUtil = Lua.import('Module:Widget/Util')

local MatchSummary = Lua.import('Module:MatchSummary/Base')
local MatchSummaryWidgets = Lua.import('Module:Widget/Match/Summary/All')

---@class GeoguessrMatchSummaryGameRowComponentProps: MatchSummaryGameRowComponentProps
local GameRowComponentProps = {}

local GeoguessrMatchSummaryGameRow = MatchSummaryWidgets.GameRow.createComponent(GameRowComponentProps)

---@class GeoguessrMatchSummary: CustomMatchSummaryInterface
local CustomMatchSummary = {
	GameRow = GeoguessrMatchSummaryGameRow,
}

---@param args table
---@return Renderable
function CustomMatchSummary.getByMatchId(args)
	return MatchSummary.defaultGetByMatchId(CustomMatchSummary, args)
end

---The map of the game, `Game N` if there is no map.
---@param props MatchSummaryGameRowProps
---@return Renderable
function GameRowComponentProps.createGameOverview(props)
	if Logic.isEmpty(props.game.map) then
		return 'Game ' .. props.gameIndex
	end
	return MatchSummaryWidgets.GameRow.mapDisplay(props)
end

---The score, with the multiplier of the opponent (if any) in the top corner next to it: on the right of the score of
---the first opponent, on the left of the score of the second opponent.
---@param props MatchSummaryGameRowProps
---@param opponentIndex integer
---@return Renderable[]|Renderable
function GameRowComponentProps.createGameOpponentView(props, opponentIndex)
	local game = props.game
	local score = MatchSummaryWidgets.GameRow.scoreDisplay(game, opponentIndex)
	local multi = (game.extradata or {})['multi' .. opponentIndex]
	if not multi then
		return {score}
	end

	-- Custom made of `Module:Widget/Match/Summary/DetailedScore`
	local multiDisplay = Html.Span{
		classes = {'gold-text'},
		css = {['font-size'] = '85%', ['line-height'] = 1},
		children = Html.B{children = {multi, 'x'}}
	}

	return Html.Span{
		css = {display = 'inline-flex', gap = '4px'},
		children = opponentIndex == 1 and {score, multiDisplay} or {multiDisplay, score},
	}
end

---@param props MatchSummaryGameRowProps
---@return Renderable?
function GameRowComponentProps.createAdditionalComment(props)
	local extradata = props.game.extradata or {}
	local hasMode = Logic.isNotEmpty(extradata.mode)
	local hasRound = Logic.isNotEmpty(extradata.round)

	local children = WidgetUtil.collect(
		hasMode and {Html.B{children = 'Mode:'}, ' ', Link{link = extradata.mode}} or nil,
		hasMode and hasRound and ', ' or nil,
		hasRound and {
			Html.B{children = 'Round:'},
			' ',
			extradata.round,
			Logic.isNotEmpty(extradata.maxround) and ('/' .. extradata.maxround) or nil,
		} or nil
	)

	return Logic.isNotEmpty(children) and Html.Span{children = children} or nil
end

return CustomMatchSummary
