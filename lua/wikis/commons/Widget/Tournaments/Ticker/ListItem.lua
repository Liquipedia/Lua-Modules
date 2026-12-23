---
-- @Liquipedia
-- page=Module:Widget/Tournaments/Ticker/ListItem
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Currency = Lua.import('Module:Currency')
local Game = Lua.import('Module:Game')
local LeagueIcon = Lua.import('Module:LeagueIcon')

local Component = Lua.import('Module:Widget/Component')
local WidgetUtil = Lua.import('Module:Widget/Util')
local Html = Lua.import('Module:Widget/Html')
local DateRange = Lua.import('Module:Widget/Misc/DateRange')
local Link = Lua.import('Module:Widget/Basic/Link')
local TierPill = Lua.import('Module:Widget/Tournament/TierPill')

---@class TournamentsTickerListItemProps
---@field tournament StandardTournament
---@field displayGameIcon boolean?
---@field showPrizePool boolean?

---@param props TournamentsTickerListItemProps
---@return VNode?
local function TournamentsTickerListItem(props)
	local tournament = props.tournament
	if not tournament then
		return
	end

	local prizepool = tonumber(tournament.prizepool) or 0

	return Html.Div{
		classes = {'tournaments-list-item'},
		children = WidgetUtil.collect(
			Html.Span{
				classes = {'tournaments-list-item__icon'},
				children = LeagueIcon.display{
					icon = tournament.icon,
					iconDark = tournament.iconDark,
					series = tournament.series,
					link = tournament.pageName,
					options = {noTemplate = true},
				},
			},
			props.displayGameIcon and Game.icon{
				game = tournament.game,
				noLink = true,
				spanClass = 'tournaments-list-item__game',
			} or nil,
			Html.Span{
				classes = {'tournaments-list-item__tier'},
				children = TierPill{tournament = tournament},
			},
			Html.Span{
				classes = {'tournaments-list-item__name'},
				children = Link{
					link = tournament.pageName,
					children = tournament.displayName,
				},
			},
			(props.showPrizePool and prizepool > 0) and Html.Span{
				classes = {'tournaments-list-item__prizepool'},
				children = Currency.display('USD', prizepool, {
					formatValue = true,
					formatPrecision = 0,
					displayCurrencyCode = false,
				}),
			} or nil,
			Html.Span{
				classes = {'tournaments-list-item__date'},
				children = DateRange{
					startDate = tournament.startDate,
					endDate = tournament.endDate,
				},
			}
		),
	}
end

return Component.component(TournamentsTickerListItem, {showPrizePool = true})
