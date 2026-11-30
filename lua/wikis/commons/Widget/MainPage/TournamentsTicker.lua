---
-- @Liquipedia
-- page=Module:Widget/MainPage/TournamentsTicker
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local MainPageLayoutUtil = Lua.import('Module:MainPageLayout/Util')

local Component = Lua.import('Module:Widget/Component')
local FilterButtonsPopover = Lua.import('Module:Widget/FilterButtons/Popover')
local Html = Lua.import('Module:Widget/Html')
local Panel = Lua.import('Module:Widget/Panel')
local TournamentsTicker = Lua.import('Module:Widget/Tournaments/Ticker')
local WidgetUtil = Lua.import('Module:Widget/Util')

local defaultProps = {
	heading = 'Tournaments',
	boxId = MainPageLayoutUtil.BoxId.TOURNAMENTS_TICKER,
}

---@class MainPageTournamentsTickerProps: TournamentsTickerWidgetProps
---@field heading Renderable?
---@field boxId integer?
---@field filterGroupPrefix string? if set, renders its own filter popover with this prefix

---@param props MainPageTournamentsTickerProps
---@return VNode
local function MainPageTournamentsTicker(props)
	local filterGroupPrefix = props.filterGroupPrefix

	return Panel{
		classes = {'tournaments-ticker-panel'},
		boxId = props.boxId,
		padding = false,
		heading = WidgetUtil.collect(
			Html.Span{
				classes = {'tournaments-ticker-panel__title'},
				children = props.heading,
			},
			filterGroupPrefix and FilterButtonsPopover{filterGroupPrefix = filterGroupPrefix} or nil
		),
		-- Clicks and key presses inside the popover must not collapse the panel
		headingAttributes = {['data-collapsible-exclude'] = 'a, button, [data-filter-popover]'},
		children = TournamentsTicker(props),
	}
end

return Component.component(MainPageTournamentsTicker, defaultProps)
