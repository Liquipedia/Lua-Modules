---
-- @Liquipedia
-- page=Module:Widget/Tournaments/Ticker
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Logic = Lua.import('Module:Logic')

local Component = Lua.import('Module:Widget/Component')
local Container = Lua.import('Module:Widget/Tournaments/Ticker/Container')
local PhaseCollapsible = Lua.import('Module:Widget/Tournaments/Ticker/PhaseCollapsible')
local Sublist = Lua.import('Module:Widget/Tournaments/Ticker/Sublist')
local TickerData = Lua.import('Module:TournamentsTicker/Data')

---@class TournamentsTickerWidgetProps: TournamentsTickerDataProps
---@field displayGameIcons boolean?
---@field filterGroupPrefix string? has to match the `filterGroupPrefix` of the filter buttons controlling this ticker

local defaultProps = {
	upcomingDays = 5,
	completedDays = 5,
}

---@type {key: 'ongoing'|'upcoming'|'completed', label: string, collapsed: boolean?}[]
local PHASES = {
	{key = 'ongoing', label = 'Ongoing'},
	{key = 'upcoming', label = 'Upcoming'},
	{key = 'completed', label = 'Completed', collapsed = true},
}

---@param props TournamentsTickerWidgetProps
---@return VNode
local function TournamentsTicker(props)
	local data = TickerData.get(props)
	local displayGameIcons = Logic.readBool(props.displayGameIcons)

	return Container{
		children = Array.map(PHASES, function(phase)
			return PhaseCollapsible{
				label = phase.label,
				storageKey = 'tournaments-ticker-' .. phase.key,
				collapsed = phase.collapsed,
				children = Sublist{
					tournaments = data[phase.key],
					displayGameIcons = displayGameIcons,
					filterGroupPrefix = props.filterGroupPrefix,
				},
			}
		end),
	}
end

return Component.component(TournamentsTicker, defaultProps)
