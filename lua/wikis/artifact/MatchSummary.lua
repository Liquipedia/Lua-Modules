---
-- @Liquipedia
-- page=Module:MatchSummary
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Logic = Lua.import('Module:Logic')

local MatchSummary = Lua.import('Module:MatchSummary/Base')

local IconImage = Lua.import('Module:Widget/Image/Icon/Image')
local MatchSummaryWidgets = Lua.import('Module:Widget/Match/Summary/All')
local WidgetUtil = Lua.import('Module:Widget/Util')

---@class ArtifactMatchSummaryGameRowComponentProps: MatchSummaryGameRowComponentProps
local GameRowComponentProps = {}

local ArtifactMatchSummaryGameRow = MatchSummaryWidgets.GameRow.createComponent(GameRowComponentProps)

---@class ArtifactMatchSummary: CustomMatchSummaryInterface
local CustomMatchSummary = {
	GameRow = ArtifactMatchSummaryGameRow,
}

---@param args table
---@return Renderable
function CustomMatchSummary.getByMatchId(args)
	return MatchSummary.defaultGetByMatchId(CustomMatchSummary, args, {width = '420px', teamStyle = 'bracket'})
end

---@param game MatchGroupUtilGame
---@param opponentIndex integer
---@return table
function CustomMatchSummary._getPlayer(game, opponentIndex)
	return ((game.opponents[opponentIndex] or {}).players or {})[1] or {}
end

---@param game MatchGroupUtilGame
---@return boolean
function CustomMatchSummary.gameFilter(game)
	local characterData = {
		CustomMatchSummary._getPlayer(game, 1).characters,
		CustomMatchSummary._getPlayer(game, 2).characters,
	}
	local deckData = {
		CustomMatchSummary._getPlayer(game, 1).deck,
		CustomMatchSummary._getPlayer(game, 2).deck,
	}
	return Logic.isNotEmpty(game.winner) or Logic.isNotEmpty(characterData) or Logic.isNotEmpty(deckData)
end

---@param props MatchSummaryGameRowProps
---@return string
function GameRowComponentProps.createGameOverview(props)
	return 'Game ' .. props.gameIndex
end

---@param props MatchSummaryGameRowProps
---@param opponentIndex integer
---@return Renderable[]
function GameRowComponentProps.createGameOpponentView(props, opponentIndex)
	local game = props.game
	local player = CustomMatchSummary._getPlayer(game, opponentIndex)
	return WidgetUtil.collect(
		MatchSummaryWidgets.Characters{characters = player.characters, flipped = opponentIndex == 2},
		player.deck and IconImage{
			imageLight = 'Deck_icon.svg',
			link = 'Special:ArtifactDeck/' .. player.deck,
		} or nil,
		MatchSummaryWidgets.GameRow.scoreDisplay(game, opponentIndex)
	)
end

return CustomMatchSummary
