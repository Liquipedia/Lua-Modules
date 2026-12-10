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

local MAX_NUM_BANS = 5
local NUM_CHAMPIONS_PICK = 5

---@class PokemonMatchSummaryGameRowComponentProps: MatchSummaryGameRowComponentProps
local GameRowComponentProps = {}

local PokemonMatchSummaryGameRow = MatchSummaryWidgets.GameRow.createComponent(GameRowComponentProps)

---@class PokemonMatchSummary: CustomMatchSummaryInterface
local CustomMatchSummary = {
	GameRow = PokemonMatchSummaryGameRow,
}

---@param args table
---@return Renderable
function CustomMatchSummary.getByMatchId(args)
	local options = {width = '420px', teamStyle = 'bracket', maxBans = MAX_NUM_BANS}
	return MatchSummary.defaultGetByMatchId(CustomMatchSummary, args, options)
end

---@param extradata table
---@param opponentIndex integer
---@return string[]?
function CustomMatchSummary._buildCharacterList(extradata, opponentIndex)
	-- TODO: Change to use participant data
	return MatchSummary.buildCharacterList(extradata, 'team' .. opponentIndex .. 'champion', NUM_CHAMPIONS_PICK)
end

---@param game MatchGroupUtilGame
---@return boolean
function CustomMatchSummary.gameFilter(game)
	if Logic.isNotEmpty(Array.map(game.opponents, Operator.property('score'))) or Logic.isNotEmpty(game.winner) then
		return true
	end
	local extradata = game.extradata or {}
	return Logic.isNotDeepEmpty({
		CustomMatchSummary._buildCharacterList(extradata, 1),
		CustomMatchSummary._buildCharacterList(extradata, 2),
	})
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
	local extradata = game.extradata or {}
	return {
		MatchSummaryWidgets.Characters{
			flipped = opponentIndex == 2,
			characters = CustomMatchSummary._buildCharacterList(extradata, opponentIndex),
			bg = 'brkts-popup-side-color brkts-popup-side-color--' .. (extradata['team' .. opponentIndex .. 'side'] or ''),
			date = game.date,
		},
		MatchSummaryWidgets.GameRow.scoreDisplay(game, opponentIndex),
	}
end

return CustomMatchSummary
