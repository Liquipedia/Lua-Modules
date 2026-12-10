---
-- @Liquipedia
-- page=Module:MatchSummary
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Logic = Lua.import('Module:Logic')

local MatchSummary = Lua.import('Module:MatchSummary/Base')
local MatchSummaryWidgets = Lua.import('Module:Widget/Match/Summary/All')

local MAX_NUM_BANS = 5
local NUM_CHAMPIONS_PICK = 5

---@class WildRiftMatchSummaryGameRowComponentProps: MatchSummaryGameRowComponentProps
local GameRowComponentProps = {
	createGameOverview = MatchSummaryWidgets.GameRow.lengthDisplay,
}

local WildRiftMatchSummaryGameRow = MatchSummaryWidgets.GameRow.createComponent(GameRowComponentProps)

---@class WildRiftCustomMatchSummary: CustomMatchSummaryInterface
local CustomMatchSummary = {
	GameRow = WildRiftMatchSummaryGameRow,
}

---@param args table
---@return Renderable
function CustomMatchSummary.getByMatchId(args)
	return MatchSummary.defaultGetByMatchId(CustomMatchSummary, args, {width = '420px', maxBans = MAX_NUM_BANS})
end

---@param extradata table
---@param opponentIndex integer
---@return string[]
function CustomMatchSummary._buildCharacterList(extradata, opponentIndex)
	-- TODO: Change to use participant data
	return MatchSummary.buildCharacterList(extradata, 'team' .. opponentIndex .. 'champion', NUM_CHAMPIONS_PICK)
end

---@param game MatchGroupUtilGame
---@return boolean
function CustomMatchSummary.gameFilter(game)
	if Logic.isNotEmpty(game.length) or Logic.isNotEmpty(game.winner) then
		return true
	end
	local extradata = game.extradata or {}
	return Logic.isNotDeepEmpty({
		CustomMatchSummary._buildCharacterList(extradata, 1),
		CustomMatchSummary._buildCharacterList(extradata, 2),
	})
end

---@param props MatchSummaryGameRowProps
---@param opponentIndex integer
---@return VNode
function GameRowComponentProps.createGameOpponentView(props, opponentIndex)
	local game = props.game
	local extradata = game.extradata or {}

	return MatchSummaryWidgets.Characters{
		flipped = opponentIndex == 2,
		characters = CustomMatchSummary._buildCharacterList(extradata, opponentIndex),
		bg = 'brkts-popup-side-color brkts-popup-side-color--' .. (extradata['team' .. opponentIndex .. 'side'] or ''),
		date = game.date,
	}
end

return CustomMatchSummary
