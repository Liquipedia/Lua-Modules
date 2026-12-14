---
-- @Liquipedia
-- page=Module:MatchSummary
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local MatchGroupUtil = Lua.import('Module:MatchGroup/Util/Custom')
local MatchSummary = Lua.import('Module:MatchSummary/Base')
local MatchSummaryWidgets = Lua.import('Module:Widget/Match/Summary/All')

---@class HaloMatchSummaryGameRowComponentProps: MatchSummaryGameRowComponentProps
local GameRowComponentProps = {
	createGameOverview = MatchSummaryWidgets.GameRow.mapAndModeDisplay,
}

local HaloMatchSummaryGameRow = MatchSummaryWidgets.GameRow.createComponent(GameRowComponentProps)

---@class HaloMatchSummary: CustomMatchSummaryInterface
local CustomMatchSummary = {
	GameRow = HaloMatchSummaryGameRow,
}

---@param args table
---@return Renderable
function CustomMatchSummary.getByMatchId(args)
	return MatchSummary.defaultGetByMatchId(CustomMatchSummary, args)
end

CustomMatchSummary.gameFilter = MatchGroupUtil.gameIsFilled

---@param props MatchSummaryGameRowProps
---@param opponentIndex integer
---@return string
function GameRowComponentProps.createGameOpponentView(props, opponentIndex)
	local game = props.game
	local score = MatchSummaryWidgets.GameRow.scoreDisplay(game, opponentIndex)
	local points = game.extradata['points' .. opponentIndex]
	if not points then
		return score
	end
	if opponentIndex == 2 then
		return '(' .. points .. ') ' .. score
	end
	return score .. ' (' .. points .. ')'
end

return CustomMatchSummary
