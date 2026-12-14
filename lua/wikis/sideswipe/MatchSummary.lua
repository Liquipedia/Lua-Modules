---
-- @Liquipedia
-- page=Module:MatchSummary
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Logic = Lua.import('Module:Logic')

local MatchGroupUtil = Lua.import('Module:MatchGroup/Util/Custom')
local MatchSummary = Lua.import('Module:MatchSummary/Base')
local MatchSummaryWidgets = Lua.import('Module:Widget/Match/Summary/All')
local WidgetUtil = Lua.import('Module:Widget/Util')

---@class SideswipeMatchSummaryGameRowComponentProps: MatchSummaryGameRowComponentProps
local GameRowComponentProps = {}

local SideswipeMatchSummaryGameRow = MatchSummaryWidgets.GameRow.createComponent(GameRowComponentProps)

---@class SideswipeMatchSummary: CustomMatchSummaryInterface
local CustomMatchSummary = {
	GameRow = SideswipeMatchSummaryGameRow,
}

---@param args table
---@return Renderable
function CustomMatchSummary.getByMatchId(args)
	return MatchSummary.defaultGetByMatchId(CustomMatchSummary, args)
end

CustomMatchSummary.gameFilter = MatchGroupUtil.gameIsFilled

---@param props MatchSummaryGameRowProps
---@return Renderable[]
function GameRowComponentProps.createGameOverview(props)
	local extradata = props.game.extradata or {}
	return WidgetUtil.collect(
		MatchSummaryWidgets.GameRow.mapDisplay(props),
		Logic.readBool(extradata.ot) and ' - OT' or nil,
		Logic.isNotEmpty(extradata.otlength) and '(' .. extradata.otlength .. ')' or nil
	)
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
