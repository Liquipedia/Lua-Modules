---
-- @Liquipedia
-- page=Module:Widget/Tournaments/Ticker/Legacy
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

-- Frozen copy of the previous tournaments ticker for wikis not yet moved to Module:Widget/Tournaments/Ticker.
-- To be deleted once all wikis use the new ticker.

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local I18n = Lua.import('Module:I18n')
local Logic = Lua.import('Module:Logic')
local Tier = Lua.import('Module:Tier/Utils')
local TickerData = Lua.import('Module:TournamentsTicker/Data')
local FilterConfig = Lua.import('Module:FilterButtons/Config')

local Component = Lua.import('Module:Widget/Component')
local Html = Lua.import('Module:Widget/Html')
local WidgetUtil = Lua.import('Module:Widget/Util')
local DateRange = Lua.import('Module:Widget/Misc/DateRange')
local Link = Lua.import('Module:Widget/Basic/Link')
local Title = Lua.import('Module:Widget/Tournament/Title')

local COLOR_CLASSES = {
	[1] = 'tier1',
	[2] = 'tier2',
	[3] = 'tier3',
	[4] = 'tier4',
	[5] = 'tier5',
	['qualifier'] = 'qualifier',
	['monthly'] = 'monthly',
	['weekly'] = 'weekly',
	['biweekly'] = 'weekly',
	['daily'] = 'weekly',
	['showmatch'] = 'showmatch',
	['misc'] = 'misc',
	[-1] = 'misc',
	['default'] = 'misc',
}

---@param tournament StandardTournament
---@return VNode
local function tierPill(tournament)
	local tierShort, tierTypeShort = Tier.toShortName(tournament.liquipediaTier, tournament.liquipediaTierType)
	local tierIdentifier = Tier.toIdentifier(tournament.liquipediaTier)

	local colorClass
	if tierTypeShort then
		colorClass = COLOR_CLASSES[Tier.toIdentifier(tournament.liquipediaTierType)]
	else
		colorClass = COLOR_CLASSES[tierIdentifier]
	end
	colorClass = colorClass or COLOR_CLASSES.default

	return Html.Div{
		classes = {'tournament-badge', 'badge--' .. colorClass},
		children = WidgetUtil.collect(
			tierTypeShort and Html.Div{
				classes = {'tournament-badge__chip', 'chip--' .. (COLOR_CLASSES[tierIdentifier] or '')},
				children = tierShort,
			} or nil,
			Html.Div{
				classes = {'tournament-badge__text'},
				children = tierTypeShort or Tier.toName(tournament.liquipediaTier),
			}
		),
	}
end

---@param tournament StandardTournament
---@param displayGameIcon boolean
---@return VNode
local function label(tournament, displayGameIcon)
	return Html.Div{
		css = {
			display = 'flex',
			gap = '5px',
			['margin-top'] = '0.3em',
			['margin-left'] = '10px',
		},
		children = {
			tierPill(tournament),
			Html.Span{
				classes = {'tournaments-list-name'},
				css = {
					['padding-left'] = displayGameIcon and '50px' or '25px',
				},
				children = Title{
					tournament = tournament,
					displayGameIcon = displayGameIcon,
				},
			},
			Html.Small{
				classes = {'tournaments-list-dates'},
				css = {
					['flex-shrink'] = '0',
				},
				children = Link{
					children = DateRange{startDate = tournament.startDate, endDate = tournament.endDate},
					link = tournament.pageName,
				},
			},
		},
	}
end

---@param tournament StandardTournament
---@param filterGroupPrefix string
---@param child Renderable
---@return Renderable
local function createFilterWrapper(tournament, filterGroupPrefix, child)
	return Array.reduce(FilterConfig.categories, function(prev, filterCategory)
		local itemIsValid = filterCategory.itemIsValid or function(item) return true end
		local itemToPropertyValues = filterCategory.itemToPropertyValues or function(item) return item end
		local value = tournament[filterCategory.property]
		local filterValue = itemIsValid(value) and value or filterCategory.defaultItem
		return Html.Div{
			attributes = {
				['data-filter-group'] = filterGroupPrefix .. '-' .. filterCategory.name,
				['data-filter-category'] = itemToPropertyValues(filterValue),
				['data-curated'] = tournament.featured and '' or nil,
			},
			children = prev,
		}
	end, child)
end

---@param title string
---@param tournaments StandardTournament[]
---@param displayGameIcon boolean
---@param filterGroupPrefix string
---@return VNode
local function sublist(title, tournaments, displayGameIcon, filterGroupPrefix)
	return Html.Div{
		attributes = {
			['data-filter-hideable-group'] = '',
			['data-filter-effect'] = 'fade',
		},
		children = {
			Html.Span{
				classes = {'tournaments-list-heading'},
				children = title,
			},
			Html.Ul{
				classes = {'tournaments-list-type-list'},
				children = Array.map(tournaments, function(tournament)
					return Html.Li{children = createFilterWrapper(tournament, filterGroupPrefix, label(tournament, displayGameIcon))}
				end),
			},
		},
	}
end

---@class TournamentsTickerLegacyProps: TournamentsTickerDataProps
---@field displayGameIcons boolean?
---@field filterGroupPrefix string? has to match the `filterGroupPrefix` of the filter buttons controlling this ticker

local defaultProps = {
	upcomingDays = 5,
	completedDays = 5,
}

---@param props TournamentsTickerLegacyProps
---@return VNode
local function TournamentsTickerLegacy(props)
	local data = TickerData.get(props)
	local displayGameIcons = Logic.readBool(props.displayGameIcons)
	local filterGroupPrefix = props.filterGroupPrefix or 'filterbuttons'

	return Html.Div{
		children = {
			Html.Div{
				classes = {'tournaments-list'},
				attributes = {
					['data-filter-hideable-group'] = '',
					['data-filter-effect'] = 'fade',
				},
				children = {
					sublist('Upcoming', data.upcoming, displayGameIcons, filterGroupPrefix),
					sublist('Ongoing', data.ongoing, displayGameIcons, filterGroupPrefix),
					sublist('Completed', data.completed, displayGameIcons, filterGroupPrefix),
					Html.Div{
						attributes = {
							['data-filter-hideable-group-fallback'] = '',
						},
						children = {
							Html.Div{
								css = {
									['margin'] = '1.5rem 0',
									['font-style'] = 'italic',
									['text-align'] = 'center',
								},
								children = I18n.translate('tournament-ticker-no-tournaments'),
							},
						},
					},
				},
			},
		},
	}
end

return Component.component(TournamentsTickerLegacy, defaultProps)
