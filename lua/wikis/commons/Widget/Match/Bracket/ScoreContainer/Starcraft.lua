---
-- @Liquipedia
-- page=Module:Widget/Match/Bracket/ScoreContainer/Starcraft
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local OpponentDisplay = Lua.import('Module:OpponentDisplay/Starcraft')

local BracketScoreDisplay = Lua.import('Module:Widget/Match/Bracket/Score')
local Component = Lua.import('Module:Widget/Component')
local Html = Lua.import('Module:Widget/Html')

---@param props {opponent: StarcraftStandardOpponent}
---@return VNode[]
local function StarcraftBracketScoreContainer(props)
	local opponent = props.opponent
	return Html.Div{
		classes = {'brkts-opponent-score-container'},
		children = {
			BracketScoreDisplay{
				isWinner = opponent.placement == 1 or opponent.advances,
				scoreText = OpponentDisplay.InlineScore(opponent),
			},
			(opponent.score2 or opponent.placement2) and BracketScoreDisplay{
				isWinner = opponent.placement2 == 1,
				scoreText = OpponentDisplay.InlineScore2(opponent),
			} or nil,
		}
	}
end

return Component.component(StarcraftBracketScoreContainer)
