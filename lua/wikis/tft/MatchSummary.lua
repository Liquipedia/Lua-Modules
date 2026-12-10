---
-- @Liquipedia
-- page=Module:MatchSummary
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local MatchSummary = Lua.import('Module:MatchSummary/Base')
local MatchSummaryWidgets = Lua.import('Module:Widget/Match/Summary/All')

---@class TftMatchSummaryGameRowComponentProps: MatchSummaryGameRowComponentProps
local GameRowComponentProps = {}

local TftMatchSummaryGameRow = MatchSummaryWidgets.GameRow.createComponent(GameRowComponentProps)

---@class TftMatchSummary: CustomMatchSummaryInterface
local CustomMatchSummary = {
	GameRow = TftMatchSummaryGameRow,
}

---@param args table
---@return Renderable
function CustomMatchSummary.getByMatchId(args)
	return MatchSummary.defaultGetByMatchId(CustomMatchSummary, args)
end

---@param props MatchSummaryGameRowProps
---@return string
function GameRowComponentProps.createGameOverview(props)
	if not props.game.map then
		return 'Game ' .. props.gameIndex
	end
	return MatchSummaryWidgets.GameRow.mapDisplay(props)
end

---@param props MatchSummaryGameRowProps
---@param opponentIndex integer
---@return Renderable[]
function GameRowComponentProps.createGameOpponentView(props, opponentIndex)
	return {
		MatchSummaryWidgets.GameRow.scoreDisplay(props.game, opponentIndex)
	}
end

return CustomMatchSummary
