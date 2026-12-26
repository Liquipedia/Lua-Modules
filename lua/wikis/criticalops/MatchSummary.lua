---
-- @Liquipedia
-- page=Module:MatchSummary
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')

local MatchGroupUtil = Lua.import('Module:MatchGroup/Util/Custom')
local MatchSummary = Lua.import('Module:MatchSummary/Base')
local MatchSummaryWidgets = Lua.import('Module:Widget/Match/Summary/All')

---@class CriticalOpsMatchSummaryGameRowComponentProps: MatchSummaryGameRowComponentProps
local GameRowComponentProps = {
	createGameOverview = MatchSummaryWidgets.GameRow.mapDisplay,
}

local CriticalOpsMatchSummaryGameRow = MatchSummaryWidgets.GameRow.createComponent(GameRowComponentProps)

---@class CriticalOpsMatchSummary: CustomMatchSummaryInterface
local CustomMatchSummary = {
	GameRow = CriticalOpsMatchSummaryGameRow,
}

---@param args table
---@return Renderable
function CustomMatchSummary.getByMatchId(args)
	return MatchSummary.defaultGetByMatchId(CustomMatchSummary, args, {width = '400px'})
end

CustomMatchSummary.gameFilter = MatchGroupUtil.gameIsFilled

---@param props MatchSummaryGameRowProps
---@param opponentIndex integer
---@return Renderable
function GameRowComponentProps.createGameOpponentView(props, opponentIndex)
	local game = props.game
	local extradata = game.extradata or {}
	local sides = extradata['t' .. opponentIndex .. 'sides'] or {}
	local halfs = extradata['t' .. opponentIndex .. 'halfs'] or {}
	-- Halves are aligned to team 1's sides
	local partialScores = Array.map(extradata.t1sides or {}, function(_, sideIndex)
		local side = sides[sideIndex]
		return {style = side and ('brkts-cs-score-color-' .. side) or nil, score = halfs[sideIndex]}
	end)

	return MatchSummaryWidgets.DetailedScore{
		score = MatchSummaryWidgets.GameRow.scoreDisplay(game, opponentIndex),
		partialScores = partialScores,
	}
end

return CustomMatchSummary
