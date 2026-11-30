---
-- @Liquipedia
-- page=Module:MainPageLayout/data
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Condition = Lua.import('Module:Condition')
local MainPageLayoutUtil = Lua.import('Module:MainPageLayout/Util')
local FilterButtonsWidget = Lua.import('Module:Widget/FilterButtons')
local TournamentsTicker = Lua.import('Module:Widget/Tournaments/Ticker/List')

local Html = Lua.import('Module:Widget/Html')
local Div = Html.Div
local MatchTicker = Lua.import('Module:Widget/MainPage/MatchTicker')
local ThisDayWidgets = Lua.import('Module:Widget/MainPage/ThisDay')
local TransfersList = Lua.import('Module:Widget/MainPage/TransfersList')
local WantToHelp = Lua.import('Module:Widget/MainPage/WantToHelp')

local BooleanOperator = Condition.BooleanOperator
local Comparator = Condition.Comparator


local CONTENT = {
	usefulArticles = {
		heading = 'Useful Articles',
		body = '{{Liquipedia:Useful Articles}}',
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
		body = TransfersList{
			transferPage = MainPageLayoutUtil.getYearlyTransferPage()
		},
		boxid = MainPageLayoutUtil.BoxId.TRANSFERS,
	},
	thisDay = {
		heading = ThisDayWidgets.Title(),
		body = ThisDayWidgets.Content(),
		padding = true,
		boxid = MainPageLayoutUtil.BoxId.THIS_DAY,
	},
	specialEvents = {
		noPanel = true,
		body = '{{Liquipedia:Special Event}}',
		boxid = MainPageLayoutUtil.BoxId.SPECIAL_EVENTS,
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
			upcomingDays = 60,
			completedDays = 60,
			variant = 'collapsible',
		},
		padding = false,
		boxid = MainPageLayoutUtil.BoxId.TOURNAMENTS_TICKER,
	},
}

return {
	banner = {
		lightmode = 'Clash Royale allmode.png',
		darkmode = 'Clash Royale allmode.png',
	},
	metadesc = 'The Clash Royale wiki covering everything from players, teams and transfers, ' ..
		'to tournaments and results, strategies and cards.',
	title = 'Clash Royale',
	navigation = {
		{
			file = 'SuperCardCompDraft RunicMountain Banner.png',
			title = 'Players',
			link = 'Portal:Players',
			count = {
				method = 'LPDB',
				table = 'player',
			},
		},
		{
			file = 'HolidayFeast CozyClashmas Banner.png',
			title = 'Teams',
			link = 'Portal:Teams',
			count = {
				method = 'LPDB',
				table = 'team',
			},
		},
		{
			file = 'Touchdown LumberLove Banner.png',
			title = 'Tournaments',
			link = 'Portal:Tournaments',
			count = {
				method = 'LPDB',
				table = 'tournament',
			},
		},
		{
			file = 'Clash_Royale_Classic_2018_Card_Illustration_allmode.jpg',
			title = 'Transfers',
			link = 'Portal:Transfers',
			count = {
				method = 'LPDB',
				table = 'transfer',
			},
		},
		{
			file = 'Clash_Royale_Evergreen_Illustration_allmode.png',
			title = 'Cards ',
			link = 'Portal:Cards',
			count = {
				method = 'LPDB',
				table = 'datapoint',
				conditions = Condition.Tree(BooleanOperator.all):add{
					Condition.Node(Condition.ColumnName('type'), Comparator.eq, 'card'),
					Condition.Util.anyOf(
						Condition.ColumnName('type', 'extradata'),
						{'Troop', 'Tower Troop', 'Spell', 'Building'}
					)
				}
			},
		},
		{
			file = 'Clash_Royale_Illustration_Card_Evolution.png',
			title = 'Evolved Cards',
			link = 'Portal:Evolved Cards',
			count = {
				method = 'LPDB',
				table = 'datapoint',
				conditions = Condition.Tree(BooleanOperator.all):add{
					Condition.Node(Condition.ColumnName('type'), Comparator.eq, 'card'),
					Condition.Util.anyOf(
						Condition.ColumnName('type', 'extradata'),
						{'Evolved Troop', 'Evolved Tower Troop', 'Evolved Spell', 'Evolved Building'}
					)
				}
			},
		},
		{
			file = 'Clash_Royale_Illustration_Heroes_3D_KeyArt.png',
			title = 'Hero Cards',
			link = 'Portal:Hero Cards',
			count = {
				method = 'LPDB',
				table = 'datapoint',
				conditions = Condition.Tree(BooleanOperator.all):add{
					Condition.Node(Condition.ColumnName('type'), Comparator.eq, 'card'),
					Condition.Util.anyOf(
						Condition.ColumnName('type', 'extradata'),
						{'Hero Troop', 'Hero Spell'}
					)
				}
			},
		},
		{
			file = 'RuneGiant RunicMountain Banner.png',
			title = 'Statistics',
			link = 'Portal:Statistics',
		},
	},
	layouts = {
		main = {
			{ -- Top
				size = 12,
				children = {
					{
						mobileOrder = 2,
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
						content = CONTENT.specialEvents,
					},
					{
						mobileOrder = 5,
						content = CONTENT.transfers,
					},
					{
						mobileOrder = 8,
						content = CONTENT.wantToHelp,
					},
				}
			},
			{ -- Right
				sizes = {xxl = 6, xxxl = 6},
				children = {
					{
						mobileOrder = 3,
						content = CONTENT.tournamentsFilter,
					},
					{
						mobileOrder = 4,
						content = CONTENT.tournaments,
					},
					{
						mobileOrder = 7,
						content = CONTENT.thisDay,
					},
					{
						mobileOrder = 6,
						content = CONTENT.usefulArticles,
					},
				},
			},
		},
	},
}
