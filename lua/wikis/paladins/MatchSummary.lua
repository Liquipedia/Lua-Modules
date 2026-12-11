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

---@class PaladinsMatchSummaryGameRowComponentProps: MatchSummaryGameRowComponentProps
local GameRowComponentProps = {
	createGameOverview = MatchSummaryWidgets.GameRow.mapDisplay,
}

local PaladinsMatchSummaryGameRow = MatchSummaryWidgets.GameRow.createComponent(GameRowComponentProps)

---@class PaladinsMatchSummary: CustomMatchSummaryInterface
local CustomMatchSummary = {
	GameRow = PaladinsMatchSummaryGameRow,
}

---@param args table
---@return Renderable
function CustomMatchSummary.getByMatchId(args)
	return MatchSummary.defaultGetByMatchId(CustomMatchSummary, args, {width = '420px', teamStyle = 'bracket'})
end

---@param game MatchGroupUtilGame
---@param opponentIndex integer
---@return string[]
function CustomMatchSummary._getCharacters(game, opponentIndex)
	return Array.map((game.opponents[opponentIndex] or {}).players or {}, Operator.property('character'))
end

---@param game MatchGroupUtilGame
---@return boolean
function CustomMatchSummary.gameFilter(game)
	if Logic.isNotEmpty(game.length) or Logic.isNotEmpty(game.winner) then
		return true
	end
	return Logic.isNotDeepEmpty({
		CustomMatchSummary._getCharacters(game, 1),
		CustomMatchSummary._getCharacters(game, 2),
	})
end

---@param props MatchSummaryGameRowProps
---@param opponentIndex integer
---@return Renderable[]
function GameRowComponentProps.createGameOpponentView(props, opponentIndex)
	local game = props.game
	return {
		MatchSummaryWidgets.Characters{
			characters = CustomMatchSummary._getCharacters(game, opponentIndex),
			flipped = opponentIndex == 2,
		},
		MatchSummaryWidgets.GameRow.scoreDisplay(game, opponentIndex),
	}
end

return CustomMatchSummary
