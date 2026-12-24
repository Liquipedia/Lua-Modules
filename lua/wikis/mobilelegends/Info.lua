---
-- @Liquipedia
-- page=Module:Info
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

return {
	startYear = 2015,
	wikiName = 'mobilelegends',
	name = 'Mobile Legends',
	defaultGame = 'mobilelegends',
	games = {
		mobilelegends = {
			abbreviation = 'ML',
			name = 'Mobile Legends',
			link = 'Mobile Legends',
			logo = {
				darkMode = 'Mobile Legends 2025 allmode.png',
				lightMode = 'Mobile Legends 2025 allmode.png',
			},
			defaultTeamLogo = {
				darkMode = 'Mobile Legends 2025 allmode.png',
				lightMode = 'Mobile Legends 2025 allmode.png',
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
		transfers = {
			showTeamName = true,
		},
		thisDay = {
			tiers = {1, 2},
			excludeTierTypes = {'Qualifier'},
			showPatches = true,
		},
		infoboxPlayer = {
			autoTeam = true,
			automatedHistory = {
				mode = 'merge',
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
