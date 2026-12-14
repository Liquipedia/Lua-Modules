---
-- @Liquipedia
-- page=Module:MatchSummary
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Abbreviation = Lua.import('Module:Abbreviation')
local Array = Lua.import('Module:Array')
local Logic = Lua.import('Module:Logic')

local Html = Lua.import('Module:Widget/Html')
local MatchSummary = Lua.import('Module:MatchSummary/Base')
local MatchSummaryWidgets = Lua.import('Module:Widget/Match/Summary/All')
local WidgetUtil = Lua.import('Module:Widget/Util')

local OpponentDisplay = Lua.import('Module:OpponentDisplay/Custom')

local NO_CHECK = '[[File:NoCheck.png|link=]]'

---@class EafcMatchSummaryGameRowComponentProps: MatchSummaryGameRowComponentProps
local GameRowComponentProps = {}

---@class EafcMatchSummaryGameRowProps: MatchSummaryGameRowProps
---@field players standardPlayer[][]?

---@type Component<EafcMatchSummaryGameRowProps>
local EafcMatchSummaryGameRow = MatchSummaryWidgets.GameRow.createComponent(GameRowComponentProps)

---@class EafcCustomMatchSummary: CustomMatchSummaryInterface
local CustomMatchSummary = {
	GameRow = EafcMatchSummaryGameRow,
}

---@param args table
---@return Renderable
function CustomMatchSummary.getByMatchId(args)
	return MatchSummary.defaultGetByMatchId(CustomMatchSummary, args)
end

---@param match MatchGroupUtilMatch
---@param game MatchGroupUtilGame
---@param gameIndex integer
---@return EafcMatchSummaryGameRowProps
function CustomMatchSummary.buildGameRowProps(match, game, gameIndex)
	local hasSubMatches = Logic.readBool((match.extradata or {}).hassubmatches)
	return {
		game = game,
		gameIndex = gameIndex,
		players = hasSubMatches and CustomMatchSummary._extractPlayersFromGame(match.opponents, game) or nil,
	}
end

---@param opponents standardOpponent[]
---@param game MatchGroupUtilGame
---@return standardPlayer[][]
function CustomMatchSummary._extractPlayersFromGame(opponents, game)
	return Array.map(game.opponents, function(opponent, opponentIndex)
		return Array.map(opponent.players, function(player, playerIndex)
			if not player.played then return end
			local matchPlayer = opponents[opponentIndex].players[playerIndex]
			return matchPlayer or {
				displayName = player.displayname,
				pageName = player.name,
			}
		end)
	end)
end

---@param props EafcMatchSummaryGameRowProps
---@return Renderable
function GameRowComponentProps.createGameOverview(props)
	if props.players then
		return 'vs'
	end
	return MatchSummaryWidgets.GameRow.mapDisplay(props)
end

---@param props EafcMatchSummaryGameRowProps
---@param opponentIndex integer
---@return Renderable|Renderable[]
function GameRowComponentProps.createGameOpponentView(props, opponentIndex)
	local score = MatchSummaryWidgets.GameRow.scoreDisplay(props.game, opponentIndex)
	if not props.players then
		return score
	end

	-- The row's CSS mirrors the second opponent's cell, so both sides list children from the outer edge inwards
	return WidgetUtil.collect(
		Html.Div{
			css = {flex = '1', ['min-width'] = '0'},
			children = OpponentDisplay.BlockPlayers{
				opponent = {players = props.players[opponentIndex], type = 'solo', extradata = {}},
				overflow = 'ellipsis',
				showLink = true,
				flip = opponentIndex == 1,
			},
		},
		score,
		CustomMatchSummary._subMatchPenaltyScore(props.game, opponentIndex)
	)
end

---@param game MatchGroupUtilGame
---@param opponentIndex integer
---@return string?
function CustomMatchSummary._subMatchPenaltyScore(game, opponentIndex)
	local scores = (game.extradata or {}).penaltyscores

	-- Placeholder keeps scores aligned with rows that have a penalty shoot-out
	if not scores then return NO_CHECK end

	return Abbreviation.make{
		text = '(' .. (scores[opponentIndex] or 0) .. ')',
		title = 'Penalty shoot-out',
	}
end

return CustomMatchSummary
