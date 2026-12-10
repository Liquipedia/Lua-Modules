---
-- @Liquipedia
-- page=Module:MatchSummary
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Operator = Lua.import('Module:Operator')

local MatchSummary = Lua.import('Module:MatchSummary/Base')
local MatchSummaryWidgets = Lua.import('Module:Widget/Match/Summary/All')

---@class OmegaStrikersMatchSummaryGameRowComponentProps: MatchSummaryGameRowComponentProps
local GameRowComponentProps = {
	createGameOverview = MatchSummaryWidgets.GameRow.mapDisplay,
}

local OmegaStrikersMatchSummaryGameRow = MatchSummaryWidgets.GameRow.createComponent(GameRowComponentProps)

---@class OmegaStrikersMatchSummary: CustomMatchSummaryInterface
local CustomMatchSummary = {
	GameRow = OmegaStrikersMatchSummaryGameRow,
}

---@param args table
---@return Renderable
function CustomMatchSummary.getByMatchId(args)
	return MatchSummary.defaultGetByMatchId(CustomMatchSummary, args, {width = '400px', teamStyle = 'bracket'})
end

---@param game MatchGroupUtilGame
---@return boolean
function CustomMatchSummary.gameFilter(game)
	return game.map ~= nil
end

---@param games MatchGroupUtilGame[]
---@return table[]
function CustomMatchSummary.buildCharacterBanData(games)
	return Array.map(games, function(game)
		local bans = (game.extradata or {}).bans or {}
		return {bans.team1 or {}, bans.team2 or {}}
	end)
end

---@param props MatchSummaryGameRowProps
---@param opponentIndex integer
---@return Renderable[]
function GameRowComponentProps.createGameOpponentView(props, opponentIndex)
	local game = props.game
	return {
		MatchSummaryWidgets.Characters{
			flipped = opponentIndex == 2,
			characters = Array.map((game.opponents[opponentIndex] or {}).players or {}, Operator.property('striker')),
			bg = 'brkts-popup-side-color brkts-popup-side-color--' .. (opponentIndex == 1 and 'blue' or 'red'),
		},
		MatchSummaryWidgets.GameRow.scoreDisplay(game, opponentIndex),
	}
end

return CustomMatchSummary
