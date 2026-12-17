---
-- @Liquipedia
-- page=Module:MatchSummary
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Logic = Lua.import('Module:Logic')

local MatchSummary = Lua.import('Module:MatchSummary/Base')
local MatchSummaryWidgets = Lua.import('Module:Widget/Match/Summary/All')

local NONE = '-'

---@class OsuMatchSummaryGameRowComponentProps: MatchSummaryGameRowComponentProps
local GameRowComponentProps = {
	createGameOverview = MatchSummaryWidgets.GameRow.mapDisplay,
}

local OsuMatchSummaryGameRow = MatchSummaryWidgets.GameRow.createComponent(GameRowComponentProps)

---@class OsuMatchSummary: CustomMatchSummaryInterface
local CustomMatchSummary = {
	GameRow = OsuMatchSummaryGameRow,
}

---@param args table
---@return Renderable
function CustomMatchSummary.getByMatchId(args)
	return MatchSummary.defaultGetByMatchId(CustomMatchSummary, args, {
		mapVetoPreprocessOptions = {emptyMapDisplay = NONE},
	})
end

---@param game MatchGroupUtilGame
---@return boolean
function CustomMatchSummary.gameFilter(game)
	return game.map ~= nil
end

---@param props MatchSummaryGameRowProps
---@param opponentIndex integer
---@return string
function GameRowComponentProps.createGameOpponentView(props, opponentIndex)
	local score = MatchSummaryWidgets.GameRow.scoreDisplay(props.game, opponentIndex)
	if not Logic.isNumeric(score) then
		return score
	end
	return mw.getContentLanguage():formatNum(tonumber(score) --[[@as integer]])
end

return CustomMatchSummary
