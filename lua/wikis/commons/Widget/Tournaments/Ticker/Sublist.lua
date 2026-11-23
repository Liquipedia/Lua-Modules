---
-- @Liquipedia
-- page=Module:Widget/Tournaments/Ticker/Sublist
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local I18n = Lua.import('Module:I18n')

local Component = Lua.import('Module:Widget/Component')
local Html = Lua.import('Module:Widget/Html')
local ListItem = Lua.import('Module:Widget/Tournaments/Ticker/ListItem')
local FilterConfig = Lua.import('Module:FilterButtons/Config')

local defaultProps = {
	filterGroupPrefix = 'filterbuttons',
}

---@class TournamentsTickerSublistProps
---@field tournaments StandardTournament[]
---@field displayGameIcons boolean?
---@field filterGroupPrefix string? has to match the `filterGroupPrefix` of the filter buttons controlling this list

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

---@param props TournamentsTickerSublistProps
---@return VNode
local function TournamentsTickerSublist(props)
	return Html.Div{
		classes = {'tournaments-ticker__group'},
		attributes = {
			['data-filter-hideable-group'] = '',
			['data-filter-effect'] = 'fade',
		},
		children = {
			Html.Ul{
				classes = {'tournaments-ticker__list'},
				children = Array.map(props.tournaments, function(tournament)
					return Html.Li{children = createFilterWrapper(tournament, props.filterGroupPrefix, ListItem{
						tournament = tournament,
						displayGameIcon = props.displayGameIcons,
					})}
				end),
			},
			Html.Div{
				classes = {'tournaments-ticker__empty'},
				attributes = {
					['data-filter-hideable-group-fallback'] = '',
					['data-filter-effect'] = 'fade',
				},
				children = I18n.translate('tournament-ticker-no-tournaments'),
			},
		},
	}
end

return Component.component(TournamentsTickerSublist, defaultProps)
