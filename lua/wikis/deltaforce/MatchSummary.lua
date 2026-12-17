---
-- @Liquipedia
-- page=Module:MatchSummary
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local MatchSummary = Lua.import('Module:MatchSummary/Base')

local Html = Lua.import('Module:Widget/Html')
local Image = Lua.import('Module:Widget/Image/Icon/Image')
local MatchSummaryWidgets = Lua.import('Module:Widget/Match/Summary/All')
local WidgetUtil = Lua.import('Module:Widget/Util')

local SIDE_ICONS = {
	ATK = {
		light = 'DF Attacker icon lightmode.png',
		dark = 'DF Attacker icon darkmode.png',
	},
	DEF = {
		light = 'DF Defender icon lightmode.png',
		dark = 'DF Defender icon darkmode.png',
	},
}

---@class DeltaForceMatchSummaryGameRowComponentProps: MatchSummaryGameRowComponentProps
local GameRowComponentProps = {
	createGameOverview = MatchSummaryWidgets.GameRow.mapDisplay,
}

local DeltaForceMatchSummaryGameRow = MatchSummaryWidgets.GameRow.createComponent(GameRowComponentProps)

---@class DeltaForceMatchSummary: CustomMatchSummaryInterface
local CustomMatchSummary = {
	GameRow = DeltaForceMatchSummaryGameRow,
}

---@param args table
---@return Renderable
function CustomMatchSummary.getByMatchId(args)
	return MatchSummary.defaultGetByMatchId(CustomMatchSummary, args)
end

---@param props MatchSummaryGameRowProps
---@param opponentIndex integer
---@return Renderable[]
function GameRowComponentProps.createGameOpponentView(props, opponentIndex)
	return WidgetUtil.collect(
		MatchSummaryWidgets.GameRow.scoreDisplay(props.game, opponentIndex),
		GameRowComponentProps._sideIndicator(props.game, opponentIndex)
	)
end

---@private
---@param game MatchGroupUtilGame
---@param opponentIndex integer
---@return Renderable[]?
function GameRowComponentProps._sideIndicator(game, opponentIndex)
	local side = game.extradata['t' .. opponentIndex .. 'side']
	local iconData = SIDE_ICONS[side]
	if not iconData then return end
	return {
		Html.Span{
			classes = {'brkts-popup-spaced'},
			children = Image{
				imageLight = iconData.light,
				imageDark = iconData.dark,
				size = '16px',
			}
		},
		Html.Span{
			css = {
				['font-size'] = '8px',
				['font-weight'] = 'bold',
				margin = '0 -2px',
				['white-space'] = 'nowrap',
			},
			children = side,
		}
	}
end

return CustomMatchSummary
