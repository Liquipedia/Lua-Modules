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
local Panel = Lua.import('Module:Widget/Panel')
local TournamentsTicker = Lua.import('Module:Widget/Tournaments/Ticker')
local WidgetUtil = Lua.import('Module:Widget/Util')

local defaultProps = {
	heading = 'Tournaments',
}

---@class MainPageTournamentsTickerProps: TournamentsTickerWidgetProps
---@field heading Renderable?

---@param props MainPageTournamentsTickerProps
---@return VNode
local function MainPageTournamentsTicker(props)
	return Panel{
		classes = {'tournaments-ticker-panel'},
		boxId = MainPageLayoutUtil.BoxId.TOURNAMENTS_TICKER,
		padding = false,
		heading = WidgetUtil.collect(
			props.heading,
			props.filterGroupPrefix and FilterButtonsPopover{filterGroupPrefix = props.filterGroupPrefix} or nil
		),
		-- Clicks and key presses inside the popover must not collapse the panel
		headingAttributes = {['data-collapsible-exclude'] = 'a, button, [data-filter-popover]'},
		children = TournamentsTicker(props),
	}
end

return Component.component(MainPageTournamentsTicker, defaultProps)
