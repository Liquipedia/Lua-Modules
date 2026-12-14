---
-- @Liquipedia
-- page=Module:MatchSummary
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local FnUtil = Lua.import('Module:FnUtil')
local Logic = Lua.import('Module:Logic')

local Html = Lua.import('Module:Widget/Html')
local MatchSummary = Lua.import('Module:MatchSummary/Base')
local MatchSummaryWidgets = Lua.import('Module:Widget/Match/Summary/All')
local WidgetUtil = Lua.import('Module:Widget/Util')

local OpponentDisplay = Lua.import('Module:OpponentDisplay/Custom')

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

	return WidgetUtil.collect(
		Html.Div{
			css = {['grid-area'] = 'players', ['min-width'] = '0'},
			children = OpponentDisplay.BlockPlayers{
				opponent = {players = props.players[opponentIndex], type = 'solo', extradata = {}},
				overflow = 'ellipsis',
				showLink = true,
				flip = opponentIndex == 1,
			},
		},
		Html.Span{
			css = {['grid-area'] = 'score'},
			children = score,
		},
		CustomMatchSummary._subMatchPenaltyScore(props.game, opponentIndex)
	)
end

---Lays out submatch cells as a grid so the penalty column is reserved even when a game has no shoot-out,
---keeping scores aligned across rows
---@param props EafcMatchSummaryGameRowProps
---@param opponentIndex integer
---@return HtmlStyleProps?
function GameRowComponentProps.getGameOpponentViewCss(props, opponentIndex)
	if not props.players then
		return
	end
	return GameRowComponentProps._buildGameOpponentViewCss(opponentIndex == 1)
end

---@param isLeft boolean
---@return HtmlStyleProps
GameRowComponentProps._buildGameOpponentViewCss = FnUtil.memoize(function (isLeft)
	local gridColumns = {'4ch', 'auto', 'minmax(0, 1fr)'}
	local gridAreas = {'penalty', 'score', 'players'}
	return {
		display = 'grid',
		['grid-template-columns'] = table.concat(
			isLeft and Array.reverse(gridColumns) or gridColumns, ' '
		),
		['grid-template-areas'] = '\'' .. table.concat(
			isLeft and Array.reverse(gridAreas) or gridAreas, ' '
		) .. '\'',
	}
end)

---@param game MatchGroupUtilGame
---@param opponentIndex integer
---@return Renderable?
function CustomMatchSummary._subMatchPenaltyScore(game, opponentIndex)
	local scores = (game.extradata or {}).penaltyscores
	if not scores then
		return
	end

	return Html.Abbr{
		css = {['grid-area'] = 'penalty'},
		children = '(' .. (scores[opponentIndex] or 0) .. ')',
		title = 'Penalty shoot-out',
	}
end

return CustomMatchSummary
