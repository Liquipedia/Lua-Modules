---
-- @Liquipedia
-- page=Module:MatchSummary
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Logic = Lua.import('Module:Logic')
local Table = Lua.import('Module:Table')

local MatchSummary = Lua.import('Module:MatchSummary/Base')
local MatchSummaryWidgets = Lua.import('Module:Widget/Match/Summary/All')

---@class Standoff2MatchSummary: CustomMatchSummaryInterface
local CustomMatchSummary = {}

---@class Standoff2MatchSummaryGameRowComponentProps: MatchSummaryGameRowComponentProps
local GameRowComponentProps = {
	createGameOverview = MatchSummaryWidgets.GameRow.mapDisplay,
}

local Standoff2MatchSummaryGameRow = MatchSummaryWidgets.GameRow.createComponent(GameRowComponentProps)

---@param args table
---@return Renderable
function CustomMatchSummary.getByMatchId(args)
	return MatchSummary.defaultGetByMatchId(CustomMatchSummary, args)
end

---@param match MatchGroupUtilMatch
---@return VNode[]
function CustomMatchSummary.createBody(match)
	return {
		MatchSummaryWidgets.GamesContainer{
			children = Array.map(match.games, function (game, gameIndex)
				if Logic.isEmpty(game.map) then
					return
				end
				return Standoff2MatchSummaryGameRow{game = game, gameIndex = gameIndex}
			end)
		},
		MatchSummaryWidgets.Mvp(match.extradata.mvp),
		MatchSummaryWidgets.MapVeto(
			MatchSummary.preProcessMapVeto(match.extradata.mapveto, {useLpdb = true})
		)
	}
end

---@private
---@param game MatchGroupUtilGame
---@param opponentIndex integer
---@return table[]
function GameRowComponentProps._makePartialScores(game, opponentIndex)
	local extradata = game.extradata or {}
	local halves = extradata['t' .. opponentIndex .. 'halfs']

	---@type table
	local firstSides = Table.mapValues(
		extradata.t1firstside or {},
		function (side)
			if opponentIndex == 1 then
				return side
			end
			return GameRowComponentProps._getOppositeSide(side:lower())
		end
	)

	local firstSide = (firstSides.rt or '')
	local firstSideOt = (firstSides.ot or '')
	local oppositeSide = GameRowComponentProps._getOppositeSide(firstSide)
	local oppositeSideOt = GameRowComponentProps._getOppositeSide(firstSideOt)

	return {
		{style = 'brkts-cs-score-color-' .. firstSide, score = halves[firstSide]},
		{style = 'brkts-cs-score-color-' .. oppositeSide, score = halves[oppositeSide]},
		{style = 'brkts-cs-score-color-' .. firstSide, score = halves['ot' .. firstSideOt]},
		{style = 'brkts-cs-score-color-' .. oppositeSide, score = halves['ot' .. oppositeSideOt]},
	}
end

---@param props MatchSummaryGameRowProps
---@param opponentIndex integer
---@return VNode[]
function GameRowComponentProps.createGameOpponentView(props, opponentIndex)
	local game = props.game
	return {
		MatchSummaryWidgets.DetailedScore{
			score = MatchSummaryWidgets.GameRow.scoreDisplay(game, opponentIndex),
			partialScores = GameRowComponentProps._makePartialScores(game, opponentIndex)
		}
	}
end

---@param side string?
---@return string
function GameRowComponentProps._getOppositeSide(side)
	if Logic.isEmpty(side) then
		return ''
	elseif side == 't' then
		return 'ct'
	end
	return 't'
end

return CustomMatchSummary
