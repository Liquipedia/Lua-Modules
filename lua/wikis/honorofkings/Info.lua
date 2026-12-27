---
-- @Liquipedia
-- page=Module:Info
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

return {
	startYear = 2015,
	wikiName = 'honorofkings',
	name = 'Honor of Kings',
	defaultGame = 'hok',

	games = {
		aov = {
			abbreviation = 'AoV',
			name = 'Arena of Valor',
			link = 'Arena of Valor',
			logo = {
				darkMode = 'Arena of Valor 2022 darkmode.png',
				lightMode = 'Arena of Valor 2022 lightmode.png',
			},
			defaultTeamLogo = {
				darkMode = 'Arena of Valor 2022 darkmode.png',
				lightMode = 'Arena of Valor 2022 lightmode.png',
			},
		},
		aovas = {
			abbreviation = 'AoV/HoK ASIAD',
			name = 'Honor of Kings (Asian Games Version)',
			link = 'Honor of Kings (Asian Games Version)',
			logo = {
				darkMode = 'Honor of Kings Icon.png',
				lightMode = 'Honor of Kings Icon.png',
			},
			defaultTeamLogo = {
				darkMode = 'Honor of Kings 2018-12-24 Logo.png',
				lightMode = 'Honor of Kings 2018-12-24 Logo.png',
			},
		},
		hok = {
			abbreviation = 'HoK',
			name = 'Honor of Kings',
			link = 'Honor of Kings',
			logo = {
				darkMode = 'Honor of Kings 2026 allmode.png',
				lightMode = 'Honor of Kings 2026 allmode.png',
			},
			defaultTeamLogo = {
				darkMode = 'Honor of Kings 2026 allmode.png',
				lightMode = 'Honor of Kings 2026 allmode.png',
			},
		},
		hokic = {
			abbreviation = 'HoK KIC',
			name = 'Honor of Kings (KIC Version)',
			link = 'Honor of Kings (KIC Version)',
			logo = {
				darkMode = 'Honor of Kings Icon.png',
				lightMode = 'Honor of Kings Icon.png',
			},
			defaultTeamLogo = {
				darkMode = 'Honor of Kings 2018-12-24 Logo.png',
				lightMode = 'Honor of Kings 2018-12-24 Logo.png',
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
			matchWidthMobile = 110,
			matchWidth = 190,
		},
		defaultMaxPlayersPerPlacement = 12,
		transfers = {
			showTeamName = true,
		},
		infoboxPlayer = {
			autoTeam = true,
			automatedHistory = {
				mode = 'manual',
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
