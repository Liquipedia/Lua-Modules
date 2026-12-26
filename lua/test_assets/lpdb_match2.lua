--- Triple Comment to Enable our LLS Plugin

--[[
Sample match2 records for the match ticker card snapshots, the prize pool import and the individual standings.
Records only include fields that are relevant to those tests.
]]
---@diagnostic disable: missing-fields

local TOURNAMENT = {
	tournament = 'Example Championship 2024',
	pagename = 'Example_Championship/2024',
	parent = 'Example_Championship/2024',
	liquipediatier = '1',
	liquipediatiertype = '',
	game = '',
}

local PAST_DATE = '2024-06-01 12:00:00'
local PAST_DATE_NEXT_HOUR = '2024-06-01 13:00:00'
local PAST_TIMESTAMP = 1717243200
local PAST_NEXT_HOUR_TIMESTAMP = PAST_TIMESTAMP + 3600
local FUTURE_DATE = '2099-06-01 12:00:00'
local FUTURE_DATE_NEXT_HOUR = '2099-06-01 13:00:00'
local FUTURE_TIMESTAMP = 4083998400
local FUTURE_TIMESTAMP_NEXT_HOUR = FUTURE_TIMESTAMP + 3600
-- FFA matches are usually played over multiple days, one game per day
local PAST_NEXT_DAY_DATE = '2024-06-02 12:00:00'
local PAST_NEXT_DAY_NEXT_HOUR_DATE = '2024-06-02 13:00:00'
local PAST_NEXT_DAY_TIMESTAMP = 1717329600
local PAST_NEXT_DAY_NEXT_HOUR_TIMESTAMP = PAST_NEXT_DAY_TIMESTAMP + 3600
local FUTURE_NEXT_DAY_DATE = '2099-06-02 12:00:00'
local FUTURE_NEXT_DAY_NEXT_HOUR_DATE = '2099-06-02 13:00:00'
local FUTURE_NEXT_DAY_TIMESTAMP = 4084084800
local FUTURE_NEXT_DAY_NEXT_HOUR_TIMESTAMP = FUTURE_NEXT_DAY_TIMESTAMP + 3600

---@param matchFields table
---@return match2
local function matchRecord(matchFields)
	local record = {}
	for key, value in pairs(TOURNAMENT) do
		record[key] = value
	end
	for key, value in pairs(matchFields) do
		record[key] = value
	end
	record.match2games = record.match2games or {}
	record.match2bracketdata = record.match2bracketdata or {}
	return record
end

---@param template string
---@param fields table?
---@return match2opponent
local function teamOpponent(template, fields)
	local opponent = {type = 'team', template = template, name = template, match2players = {}}
	for key, value in pairs(fields or {}) do
		opponent[key] = value
	end
	return opponent
end

---@param players {name: string, flag: string}[]
---@param fields table?
---@return match2opponent
local function playerOpponent(players, fields)
	local opponent = {type = #players == 1 and 'solo' or 'duo', match2players = {}}
	local names = {}
	for _, player in ipairs(players) do
		table.insert(names, player.name)
		table.insert(opponent.match2players, {name = player.name, displayname = player.name, flag = player.flag})
	end
	opponent.name = table.concat(names, ' / ')
	for key, value in pairs(fields or {}) do
		opponent[key] = value
	end
	return opponent
end

local BATTLE_ROYALE_TEAMS = {
	'team liquid', 'heroic', 'team secret', 'wolves esports',
	'streamerzone', 'natus vincere 2021', 'rogue 2021', 'mnm gaming 2021',
}
local BATTLE_ROYALE_PLACEMENTS = {4, 1, 7, 3, 8, 2, 6, 5}

---@param withPlacements boolean
---@return match2opponent[]
local function battleRoyaleOpponents(withPlacements)
	local opponents = {}
	for index, template in ipairs(BATTLE_ROYALE_TEAMS) do
		table.insert(opponents, teamOpponent(template, withPlacements and {
			placement = tostring(BATTLE_ROYALE_PLACEMENTS[index])
		} or nil))
	end
	return opponents
end

---@param fields {date: string, timestamp: integer, map: string, placements: integer[]?}
---@return match2game
local function battleRoyaleGame(fields)
	local opponents = {}
	local winner
	for index = 1, #BATTLE_ROYALE_TEAMS do
		local placement = fields.placements and fields.placements[index] or nil
		if placement == 1 then
			winner = tostring(index)
		end
		table.insert(opponents, {placement = placement})
	end
	return {
		date = fields.date,
		map = fields.map,
		winner = winner,
		opponents = opponents,
		extradata = {timestamp = fields.timestamp},
	}
end

local teamVsTeam = matchRecord{
	match2id = 'TICKERTEST_R01-M001',
	bestof = '3',
	date = PAST_DATE,
	dateexact = '1',
	finished = '1',
	winner = '1',
	mode = 'team',
	section = 'Playoffs',
	extradata = {timestamp = PAST_TIMESTAMP},
	match2opponents = {
		teamOpponent('team liquid', {score = '2', status = 'S'}),
		teamOpponent('heroic', {score = '1', status = 'S'}),
	},
}

local playerVsPlayer = matchRecord{
	match2id = 'TICKERTEST_R01-M002',
	bestof = '5',
	date = FUTURE_DATE,
	dateexact = '1',
	finished = '0',
	mode = 'solo',
	section = 'Playoffs',
	stream = {twitch_en_1 = 'esl_sc2'},
	extradata = {timestamp = FUTURE_TIMESTAMP},
	match2opponents = {
		playerOpponent({{name = 'Serral', flag = 'fi'}}),
		playerOpponent({{name = 'Clem', flag = 'fr'}}),
	},
}

local duoVsDuo = matchRecord{
	match2id = 'TICKERTEST_R01-M003',
	bestof = '3',
	date = PAST_DATE,
	dateexact = '1',
	finished = '1',
	winner = '2',
	mode = 'duo',
	section = 'Playoffs',
	extradata = {timestamp = PAST_TIMESTAMP},
	match2opponents = {
		playerOpponent({{name = 'Reynor', flag = 'it'}, {name = 'MaxPax', flag = 'dk'}}, {score = '0', status = 'S'}),
		playerOpponent({{name = 'Cure', flag = 'kr'}, {name = 'Dark', flag = 'kr'}}, {score = '2', status = 'S'}),
	},
}

-- Same day as playerVsPlayer, but without a stream
local upcomingTeamVsTeam = matchRecord{
	match2id = 'TICKERTEST_R01-M006',
	bestof = '3',
	date = FUTURE_DATE_NEXT_HOUR,
	dateexact = '1',
	finished = '0',
	mode = 'team',
	section = 'Playoffs',
	extradata = {timestamp = FUTURE_TIMESTAMP_NEXT_HOUR},
	match2opponents = {
		teamOpponent('team liquid'),
		teamOpponent('heroic'),
	},
}

local upcomingBattleRoyale = matchRecord{
	match2id = 'TICKERTEST_R01-M004',
	bestof = '0',
	date = FUTURE_DATE,
	dateexact = '1',
	finished = '0',
	mode = 'team',
	section = 'Grand Final',
	extradata = {timestamp = FUTURE_TIMESTAMP},
	match2opponents = battleRoyaleOpponents(false),
	match2games = {
		battleRoyaleGame{
			date = FUTURE_DATE,
			timestamp = FUTURE_TIMESTAMP,
			map = 'Erangel',
		},
		battleRoyaleGame{
			date = FUTURE_DATE_NEXT_HOUR,
			timestamp = FUTURE_TIMESTAMP_NEXT_HOUR,
			map = 'Rondo',
		},
		battleRoyaleGame{
			date = FUTURE_NEXT_DAY_DATE,
			timestamp = FUTURE_NEXT_DAY_TIMESTAMP,
			map = 'Miramar',
		},
		battleRoyaleGame{
			date = FUTURE_NEXT_DAY_NEXT_HOUR_DATE,
			timestamp = FUTURE_NEXT_DAY_NEXT_HOUR_TIMESTAMP,
			map = 'Vikendi',
		},
	},
}

local completedBattleRoyale = matchRecord{
	match2id = 'TICKERTEST_R01-M005',
	bestof = '0',
	date = PAST_DATE,
	dateexact = '1',
	finished = '1',
	mode = 'team',
	section = 'Grand Final',
	extradata = {timestamp = PAST_TIMESTAMP},
	match2opponents = battleRoyaleOpponents(true),
	match2games = {
		battleRoyaleGame{
			date = PAST_DATE,
			timestamp = PAST_TIMESTAMP,
			map = 'Erangel',
			placements = {2, 5, 1, 4, 3, 8, 7, 6},
		},
		battleRoyaleGame{
			date = PAST_DATE_NEXT_HOUR,
			timestamp = PAST_NEXT_HOUR_TIMESTAMP,
			map = 'Miramar',
			placements = {2, 5, 1, 4, 3, 8, 7, 6},
		},
		battleRoyaleGame{
			date = PAST_NEXT_DAY_DATE,
			timestamp = PAST_NEXT_DAY_TIMESTAMP,
			map = 'Vikendi',
			placements = {6, 1, 8, 3, 7, 2, 4, 5},
		},
		battleRoyaleGame{
			date = PAST_NEXT_DAY_NEXT_HOUR_DATE,
			timestamp = PAST_NEXT_DAY_NEXT_HOUR_TIMESTAMP,
			map = 'Rondo',
			placements = {6, 1, 8, 3, 7, 2, 4, 5},
		},
	},
}

---@param matchId string
---@param winner integer
---@param names string[]
---@param bracketData table?
---@return match2
local function soloBracketMatch(matchId, winner, names, bracketData)
	local function opponent(index)
		local won = winner == index
		return playerOpponent({{name = names[index]}}, {
			score = won and 2 or 0, status = 'S', placement = won and 1 or 2, extradata = {},
		})
	end
	return matchRecord{
		match2id = matchId,
		date = '2024-01-05 12:00:00',
		dateexact = '1',
		finished = '1',
		winner = tostring(winner),
		bestof = '3',
		mode = 'solo',
		extradata = {},
		match2bracketdata = bracketData or {type = 'bracket'},
		match2opponents = {opponent(1), opponent(2)},
	}
end

--- A four player single elimination bracket with a third place match.
local importBracket = {
	soloBracketMatch('IMPORTTEST_R01-M001', 1, {'Serral', 'Reynor'}),
	soloBracketMatch('IMPORTTEST_R01-M002', 2, {'Clem', 'Maru'}),
	soloBracketMatch('IMPORTTEST_R02-M001', 1, {'Serral', 'Maru'}, {
		type = 'bracket',
		header = 'Final',
		thirdplace = 'IMPORTTEST_RxMTP',
		lowerMatchIds = {'IMPORTTEST_R01-M001', 'IMPORTTEST_R01-M002'},
	}),
	soloBracketMatch('IMPORTTEST_RxMTP', 2, {'Reynor', 'Clem'}, {type = 'bracket', header = 'Third Place'}),
}

---@param matchId string
---@param players1 string[]
---@param players2 string[]
---@param score1 integer
---@param score2 integer
---@return match2
local function duoMatch(matchId, players1, players2, score1, score2)
	local function opponent(names, score, isWinner)
		local players = {}
		for _, name in ipairs(names) do
			table.insert(players, {name = name})
		end
		return playerOpponent(players, {score = tostring(score), status = 'S', placement = isWinner and 1 or 2})
	end
	return matchRecord{
		match2id = matchId,
		bestof = '5',
		date = PAST_DATE,
		dateexact = '1',
		finished = '1',
		winner = score1 > score2 and '1' or '2',
		mode = 'duo',
		extradata = {timestamp = PAST_TIMESTAMP},
		match2opponents = {opponent(players1, score1, score1 > score2), opponent(players2, score2, score2 > score1)},
	}
end

--- Five players in rotating duos, one match per round, the fifth player sits out.
local individualStandings = {
	duoMatch('STANDINGSTEST_R01-M001', {'Bravo', 'Echo'}, {'Charlie', 'Delta'}, 3, 1),
	duoMatch('STANDINGSTEST_R01-M002', {'Charlie', 'Alpha'}, {'Delta', 'Echo'}, 3, 2),
	duoMatch('STANDINGSTEST_R01-M003', {'Delta', 'Bravo'}, {'Echo', 'Alpha'}, 0, 3),
	duoMatch('STANDINGSTEST_R01-M004', {'Echo', 'Charlie'}, {'Alpha', 'Bravo'}, 1, 3),
	duoMatch('STANDINGSTEST_R01-M005', {'Alpha', 'Delta'}, {'Bravo', 'Charlie'}, 3, 0),
}

--- Ticker records are in display order.
---@type table<string, match2[]>
return {
	matchTicker = {teamVsTeam, playerVsPlayer, duoVsDuo, upcomingTeamVsTeam},
	matchTickerFfa = {upcomingBattleRoyale, completedBattleRoyale},
	prizePoolImport = importBracket,
	individualStandings = individualStandings,
	individualStandingsTbdPartner = {
		duoMatch('STANDINGSTEST_R02-M001', {'Alpha', 'TBD'}, {'Bravo', 'Charlie'}, 3, 0),
	},
}
