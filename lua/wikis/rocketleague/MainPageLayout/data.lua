---
-- @Liquipedia
-- page=Module:MainPageLayout/data
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local MainPageLayoutUtil = Lua.import('Module:MainPageLayout/Util')
local FilterButtonsWidget = Lua.import('Module:Widget/FilterButtons')
local RatingsDisplay = Lua.import('Module:Ratings/Display')
local TournamentsTicker = Lua.import('Module:Widget/Tournaments/Ticker/Legacy')

local Html = Lua.import('Module:Widget/Html')
local Div = Html.Div
local MatchTicker = Lua.import('Module:Widget/MainPage/MatchTicker')
local ThisDayWidgets = Lua.import('Module:Widget/MainPage/ThisDay')
local TransfersList = Lua.import('Module:Widget/MainPage/TransfersList')
local WantToHelp = Lua.import('Module:Widget/MainPage/WantToHelp')

local CONTENT = {
	theGame = {
		heading = 'The Game',
		body = '{{Liquipedia:The Game}}',
		padding = true,
		boxid = MainPageLayoutUtil.BoxId.USEFUL_ARTICLES,
	},
	wantToHelp = {
		heading = 'Want To Help?',
		body = WantToHelp{},
		padding = true,
		boxid = MainPageLayoutUtil.BoxId.WANT_TO_HELP,
	},
	transfers = {
		heading = 'Transfers',
		body = TransfersList{rumours = true},
		boxid = MainPageLayoutUtil.BoxId.TRANSFERS,
	},
	thisDay = {
		heading = ThisDayWidgets.Title(),
		body = ThisDayWidgets.Content(),
		padding = true,
		boxid = MainPageLayoutUtil.BoxId.THIS_DAY,
	},
	rlcsEvents = {
		noPanel = true,
		body = '{{Liquipedia:RLCS Events}}',
	},
	specialEvent = {
		noPanel = true,
		body = '{{Liquipedia:Special Event}}',
	},
	rating = {
		heading = 'Liquipedia Rating',
		boxid = 1520,
		body = Html.Fragment{
			children = {
				RatingsDisplay.graph{id = 'rating'},
				Div{
					css = { ['text-align'] = 'center' },
					children = Html.I{children = '[[Portal:Rating#The Rating|See the full ranking]]' }
				}
			}
		}
	},
	matches = {
		noPanel = true,
		body = MatchTicker{filterGroupPrefix = MainPageLayoutUtil.MATCH_TICKER_FILTER_GROUP_PREFIX},
		boxid = MainPageLayoutUtil.BoxId.MATCH_TICKER,
	},
	tournamentsFilter = {
		noPanel = true,
		body = Div{
			css = {['margin-bottom'] = '0.5rem'},
			children = FilterButtonsWidget()
		},
	},
	tournaments = {
		heading = 'Tournaments',
		body = TournamentsTicker{
			--- 1 week as threshold by default
			upcomingDays = 7,
			completedDays = 7,
			--- Special thresholds for higher tier events
			modifierTier1 = 14,
			modifierTier2 = 7,
			modifierTier3 = 3
		},
		padding = true,
		boxid = MainPageLayoutUtil.BoxId.TOURNAMENTS_TICKER,
	},
}

return {
	banner = {
		lightmode = 'Rocket League default lightmode.png',
		darkmode = 'Rocket League default darkmode.png',
	},
	metadesc = 'Comprehensive Rocket League wiki with articles covering everything from cars and maps, ' ..
		'to tournaments, to competitive players and teams.',
	title = 'Rocket League',
	navigation = {
		{
			file = 'RLCS 2026 World Championship Aleksander Jachimiak Zach.jpg',
			title = 'Players',
			link = 'Portal:Players',
			count = {
				method = 'LPDB',
				table = 'player',
			},
		},
		{
			file = 'RLCS World Championship 2026 Aleks Jachimiak Team Falcons Prize Giving.jpg',
			title = 'Teams',
			link = 'Portal:Teams',
			count = {
				method = 'LPDB',
				table = 'team',
			},
		},
		{
			file = 'RLCS World Championship 2026 Aleks Jachimiak Grand Final Introduction.jpg',
			title = 'Tournaments',
			link = 'Portal:Tournaments',
			count = {
				method = 'LPDB',
				table = 'tournament',
			},
		},
		{
			file = 'RLCS World Championship 2026 Aleks Jachimiak Analyst Desk Top View.jpg',
			title = 'Statistics',
			link = 'Portal:Statistics',
		},
		{
			file = 'Vatira Esports World Cup 2026 Rocket League.jpg',
			title = 'Transfers',
			link = 'Portal:Transfers',
			count = {
				method = 'LPDB',
				table = 'transfer',
			},
		},
		{
			file = 'Flakes casual photo.jpg',
			title = 'Help',
			link = 'Help:Contents',
		},
	},
	layouts = {
		main = {
			{ -- Top
				size = 12,
				children = {
					{
						mobileOrder = 3,
						noPanel = true,
						content = CONTENT.matches,
					},
				},
			},
			{ -- Left
				sizes = {xxl = 6, xxxl = 6},
				children = {
					{
						mobileOrder = 1,
						content = CONTENT.rlcsEvents,
					},
					{
						mobileOrder = 2,
						content = CONTENT.specialEvent,
					},
					{
						mobileOrder = 6,
						content = CONTENT.transfers,
					},
					{
						mobileOrder = 9,
						content = CONTENT.wantToHelp,
					},
				}
			},
			{ -- Right
				sizes = {xxl = 6, xxxl = 6},
				children = {
					{
						mobileOrder = 4,
						content = CONTENT.tournamentsFilter,
					},
					{
						mobileOrder = 5,
						content = CONTENT.tournaments,
					},
					{
						mobileOrder = 7,
						content = CONTENT.rating,
					},
					{
						mobileOrder = 8,
						content = CONTENT.thisDay,
					},
				},
			},
			{
				children = {
					{
						mobileOrder = 10,
						content = CONTENT.theGame,
					}
				},
			},
		},
	},
}
