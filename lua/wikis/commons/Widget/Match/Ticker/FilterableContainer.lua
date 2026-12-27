---
-- @Liquipedia
-- page=Module:Widget/Match/Ticker/FilterableContainer
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local FeatureFlag = Lua.import('Module:FeatureFlag')
local FilterButtonsUtil = Lua.import('Module:FilterButtons/Util')
local Operator = Lua.import('Module:Operator')
local String = Lua.import('Module:StringUtils')
local Table = Lua.import('Module:Table')

local CarouselButton = Lua.import('Module:Widget/Basic/Carousel/Button')
local Component = Lua.import('Module:Widget/Component')
local ContentSwitchPill = Lua.import('Module:Widget/ContentSwitch/Pill')
local FilterButtonsPopover = Lua.import('Module:Widget/FilterButtons/Popover')
local Html = Lua.import('Module:Widget/Html')
local Panel = Lua.import('Module:Widget/Panel')
local Switch = Lua.import('Module:Widget/Switch')
local WidgetUtil = Lua.import('Module:Widget/Util')
local FilterConfig = Lua.import('Module:FilterButtons/Config')

---@alias MatchTickerMatchQueryType 'upcoming'|'recent'

local defaultProps = {
	limit = 10,
	module = 'MatchTicker/Custom',
	fn = 'mainPage',
	filterGroupPrefix = 'filterbuttons',
}

---@class MatchTickerFilterableContainerProps
---@field module string?
---@field fn string?
---@field limit integer?
---@field displayGameIcons boolean?
---@field filterGroupPrefix string? has to match the `filterGroupPrefix` of the filter buttons controlling this ticker
---@field showFilterButtons boolean? renders a filter popover in the header controlling this ticker;
---requires a `filterGroupPrefix` that is not used by other filter buttons on the page
---@field showAllLink string? links to all matches at the end of the list
---@field pagenamePrefixes string? restricts the list to tournaments with a matching prefix

---@param props MatchTickerFilterableContainerProps
---@return VNode
local function MatchTickerContainer(props)
	local function filterName(filter)
		return props.filterGroupPrefix .. '-' .. filter
	end

	-- Default items are only filled in once loaded, which the filter buttons might not have done yet
	Array.forEach(FilterConfig.categories, FilterButtonsUtil.loadCategory)

	local filters = Array.map(FilterConfig.categories, Operator.property('name')) or {}
	local filterText = table.concat(Array.map(filters, filterName), ',')

	local defaultFilterParams = Table.map(FilterConfig.categories, function (_, category)
		return filterName(category.name), table.concat(category.defaultItems or {}, ',')
	end)

	local matchTickerArgs = {
		limit = props.limit,
		displayGameIcons = props.displayGameIcons,
		variant = 'carousel',
		showInfoForEmptyResults = true,
		filterGroupPrefix = props.filterGroupPrefix,
		showAllLink = props.showAllLink,
		pagenamePrefixes = props.pagenamePrefixes,
	}

	local devFlag = FeatureFlag.get('dev')

	---@param type MatchTickerMatchQueryType
	---@return string
	local function buildTemplateExpansionString(type)
		return String.interpolate(
			'#invoke:Lua|invoke|module=${module}|fn=${fn}${args}',
			{
				module = props.module,
				fn = props.fn,
				args = table.concat(Array.extractValues(Table.map(
					Table.merge(matchTickerArgs, {type=type, dev=devFlag}),
					function (key, value)
						return key, String.interpolate('|${key}=${value}', {key = key, value = tostring(value)})
					end
				)), '')
			}
		)
	end

	---@param type MatchTickerMatchQueryType
	---@return Renderable
	local function callTemplate(type)
		local ticker = Lua.import('Module:' .. props.module)
		return ticker[props.fn](
			Table.merge(
				{type=type},
				matchTickerArgs,
				defaultFilterParams
			)
		)
	end

	---@param tabIndex integer
	---@param type MatchTickerMatchQueryType
	---@param attributes table<string, string>?
	---@return VNode
	local function buildTabContent(tabIndex, type, attributes)
		return Html.Div{
			attributes = Table.merge({
				['data-toggle-area-content'] = tabIndex,
				['data-match-ticker-type'] = type,
			}, attributes),
			children = Html.Div{
				attributes = {
					['data-filter-expansion-template'] = buildTemplateExpansionString(type),
					['data-filter-groups'] = filterText,
				},
				children = callTemplate(type),
			},
		}
	end

	local switchPill = ContentSwitchPill{
		switchGroup = 'matchFiler',
		defaultActive = 1,
		variant = 'generic',
		size = 'extrasmall',
		storeValue = true,
		tabs = {
			{label = 'Upcoming', value = 'upcoming'},
			{label = 'Completed', value = 'completed'},
		},
	}
	local countdownSwitch = Html.Div{
		attributes = {['data-toggle-area-content'] = 1},
		children = Switch{
			label = 'Show countdown',
			switchGroup = 'countdown',
			storeValue = true,
			defaultActive = true,
		},
	}

	local hideResultsSwitch = Html.Div{
		attributes = {['data-toggle-area-content'] = 2},
		children = Switch{
			label = 'Hide results',
			switchGroup = 'hide-results',
			syncLevel = 'site',
			storeValue = true,
			defaultActive = true,
		},
	}

	return Panel{
		classes = {
			'match-ticker-filterable-container',
			'carousel',
			'toggle-area',
			'toggle-area-1',
		},
		panelAttributes = {
			['data-toggle-area'] = 1,
			-- Header controls stay visible and are only greyed out at either end of the list
			['data-carousel-controls'] = 'disable',
		},
		heading = {
			Html.Div{
				classes = {'match-ticker-filterable-container__header-start'},
				children = {
					Html.Span{
						classes = {'match-ticker-filterable-container__title'},
						children = 'Matches',
					},
					Html.Div{
						classes = {'match-ticker-filterable-container__navigation', 'mobile-hide'},
						children = {
							switchPill,
							countdownSwitch,
							hideResultsSwitch,
						}
					},
				},
			},
			Html.Div{
				classes = WidgetUtil.collect(
					'match-ticker-filterable-container__header-end',
					not props.showFilterButtons and 'mobile-hide' or nil
				),
				children = WidgetUtil.collect(
					props.showFilterButtons
						and FilterButtonsPopover{filterGroupPrefix = props.filterGroupPrefix}
						or nil,
					-- The matches are stacked instead of scrolled on small screens
					CarouselButton{direction = 'left', classes = {'mobile-hide'}},
					CarouselButton{direction = 'right', classes = {'mobile-hide'}}
				),
			},
		},
		children = {
			-- On small screens the tab pill and switches move out of the header into their own strip
			Html.Div{
				classes = {
					'match-ticker-filterable-container__navigation',
					'match-ticker-filterable-container__navigation--body',
					'mobile-only',
				},
				children = {
					switchPill,
					countdownSwitch,
					hideResultsSwitch,
				}
			},
			-- Only the upcoming matches are affected by the countdown switch
			buildTabContent(1, 'upcoming', {['data-switch-group-container'] = 'countdown'}),
			buildTabContent(2, 'recent'),
		},
	}
end

return Component.component(MatchTickerContainer, defaultProps)
