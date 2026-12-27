---
-- @Liquipedia
-- page=Module:Info
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

return {
	startYear = 2015,
	wikiName = 'overwatch',
	name = 'Overwatch',
	defaultGame = 'overwatch2',
	games = {
		overwatch = {
			abbreviation = 'OW',
			name = 'Overwatch',
			link = 'Overwatch',
			logo = {
				darkMode = 'Overwatch default darkmode.png',
				lightMode = 'Overwatch default lightmode.png',
			},
			defaultTeamLogo = {
				darkMode = 'Overwatch default darkmode.png',
				lightMode = 'Overwatch default lightmode.png',
			},
		},
		overwatch2 = {
			abbreviation = 'OW2',
			name = 'Overwatch 2',
			link = 'Overwatch 2',
			logo = {
				darkMode = 'Overwatch 2 default darkmode.png',
				lightMode = 'Overwatch 2 default lightmode.png',
			},
			defaultTeamLogo = {
				darkMode = 'Overwatch 2 default darkmode.png',
				lightMode = 'Overwatch 2 default lightmode.png',
			},
		},
	},
	config = {
		squads = {
			hasPosition = true,
			hasSpecialTeam = false,
			allowManual = true,
			useLegacySquadAuto = true,
		},
		match2 = {
			status = 2,
			matchWidth = 180,
		},
		defaultMaxPlayersPerPlacement = 12,
		infoboxPlayer = {
			automatedHistory = {
				mode = 'manualPrio',
				storeFromWikiCode = true,
			},
		},
		participants = {
			defaultPlayerNumber = 5,
		},
		standings = {
			alwaysShowStats = {
				swiss = {'matchscore', 'gamescore'},
				group = {'matchscore', 'gamescore'},
			},
		},
	},
}
