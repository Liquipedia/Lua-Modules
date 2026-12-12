---
-- @Liquipedia
-- page=Module:MatchSummary
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local MatchGroupUtil = Lua.import('Module:MatchGroup/Util/Custom')
local MatchSummary = Lua.import('Module:MatchSummary/Base')

local Button = Lua.import('Module:Widget/Basic/Button')
local IconFa = Lua.import('Module:Widget/Image/Icon/Fontawesome')
local MatchSummaryWidgets = Lua.import('Module:Widget/Match/Summary/All')

---@class EsportsMatchSummaryGameRowComponentProps: MatchSummaryGameRowComponentProps
local GameRowComponentProps = {}

local EsportsMatchSummaryGameRow = MatchSummaryWidgets.GameRow.createComponent(GameRowComponentProps)

---@class EsportsMatchSummary: CustomMatchSummaryInterface
local CustomMatchSummary = {
	GameRow = EsportsMatchSummaryGameRow,
}

---@param args table
---@return Renderable
function CustomMatchSummary.getByMatchId(args)
	return MatchSummary.defaultGetByMatchId(CustomMatchSummary, args)
end

---@param game MatchGroupUtilGame
---@return boolean
function GameRowComponentProps._isFinished(game)
	return MatchGroupUtil.computeMatchPhase(game) == 'finished'
end

---@param props MatchSummaryGameRowProps
---@return Renderable
function GameRowComponentProps.createGameOverview(props)
	local game = props.game
	if GameRowComponentProps._isFinished(game) then
		return 'Poll Result'
	elseif game.extradata.link == nil then
		return 'Voting opening soon!'
	end
	return Button{
		link = game.extradata.link,
		title = 'Click here to vote!',
		variant = 'secondary',
		size = 'sm',
		linktype = 'external',
		children = {
			'VOTE ',
			IconFa{
				additionalClasses = {'wiki-color-dark'},
				iconName = 'external-link'
			},
		}
	}
end

---@param props MatchSummaryGameRowProps
---@param opponentIndex integer
---@return string?
function GameRowComponentProps.createGameOpponentView(props, opponentIndex)
	local game = props.game
	if not GameRowComponentProps._isFinished(game) then
		return
	end
	return MatchSummaryWidgets.GameRow.scoreDisplay(game, opponentIndex) .. ' %'
end

return CustomMatchSummary
