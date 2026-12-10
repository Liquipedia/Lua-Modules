---
-- @Liquipedia
-- page=Module:MatchSummary
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local DisplayHelper = Lua.import('Module:MatchGroup/Display/Helper')
local Operator = Lua.import('Module:Operator')
local WeaponIcon = Lua.import('Module:WeaponIcon')

local MatchSummary = Lua.import('Module:MatchSummary/Base')

local Html = Lua.import('Module:Widget/Html')
local MatchSummaryWidgets = Lua.import('Module:Widget/Match/Summary/All')

---@class SplatoonMatchSummaryGameRowComponentProps: MatchSummaryGameRowComponentProps
local GameRowComponentProps = {
	createGameOverview = MatchSummaryWidgets.GameRow.mapAndModeDisplay,
}

local SplatoonMatchSummaryGameRow = MatchSummaryWidgets.GameRow.createComponent(GameRowComponentProps)

---@class SplatoonMatchSummary: CustomMatchSummaryInterface
local CustomMatchSummary = {
	GameRow = SplatoonMatchSummaryGameRow,
}

---@param args table
---@return Renderable
function CustomMatchSummary.getByMatchId(args)
	return MatchSummary.defaultGetByMatchId(CustomMatchSummary, args, {width = '500px', teamStyle = 'bracket'})
end

---@param game MatchGroupUtilGame
---@return boolean
function CustomMatchSummary.gameFilter(game)
	return game.map ~= nil
end

---@param props MatchSummaryGameRowProps
---@param opponentIndex integer
---@return Renderable[]
function GameRowComponentProps.createGameOpponentView(props, opponentIndex)
	local game = props.game
	local opponent = game.opponents[opponentIndex] or {}

	---@type string|integer
	local score = opponent.score
	if score and game.mode == 'turf war' then
		score = score .. '%'
	end

	return {
		GameRowComponentProps._createWeaponsDisplay{
			data = Array.map(opponent.players or {}, Operator.property('weapon')),
			flip = opponentIndex == 2,
			game = game.game
		},
		Html.Div{
			css = {['min-width'] = '24px', ['text-align'] = 'center'},
			children = DisplayHelper.MapScore({score = score}, game.status),
		}
	}
end

---@private
---@param props {data: string[], flip: boolean, game: string}
---@return VNode
function GameRowComponentProps._createWeaponsDisplay(props)
	local weaponIcons = Array.map(props.data, function(weapon)
		return Html.Div{
			classes = {'brkts-champion-icon'},
			children = WeaponIcon.Icon{
				weapon = weapon,
				game = props.game,
				class = 'brkts-champion-icon',
			}
		}
	end)

	if props.flip then
		weaponIcons = Array.reverse(weaponIcons)
	end

	return Html.Div{
		classes = {'brkts-popup-body-element-thumbs', props.flip and 'brkts-popup-body-element-thumbs-right' or nil},
		children = weaponIcons
	}
end

return CustomMatchSummary
