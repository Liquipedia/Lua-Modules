--- Triple Comment to Enable our LLS Plugin
describe('individual standings from duo matches', function()
	local StandingsTable = require('Module:Standings/Table')
	local Array = require('Module:Array')

	-- One duo match per round, the fifth player sits out
	local MATCHES = {
		{{'Bravo', 'Echo'}, {'Charlie', 'Delta'}, 3, 1},
		{{'Charlie', 'Alpha'}, {'Delta', 'Echo'}, 3, 2},
		{{'Delta', 'Bravo'}, {'Echo', 'Alpha'}, 0, 3},
		{{'Echo', 'Charlie'}, {'Alpha', 'Bravo'}, 1, 3},
		{{'Alpha', 'Delta'}, {'Bravo', 'Charlie'}, 3, 0},
	}
	local PLAYERS = {'Alpha', 'Bravo', 'Charlie', 'Delta', 'Echo'}
	local EXPECTED = {
		{'Alpha', 12, 4, 0, '+9'},
		{'Echo', 6, 2, 2, '+2'},
		{'Bravo', 6, 2, 2, '-2'},
		{'Delta', 3, 1, 3, '-3'},
		{'Charlie', 3, 1, 3, '-6'},
	}

	local function matchRecord(match, round)
		local function opponent(players, score, isWinner)
			return {
				type = 'duo', name = table.concat(players, ' / '), score = score, status = 'S',
				placement = isWinner and 1 or 2, extradata = {},
				match2players = Array.map(players, function(player)
					return {name = player, displayname = player, extradata = {}}
				end),
			}
		end
		local firstWon = match[3] > match[4]
		return {
			match2id = 'abc_R01-M00' .. round, date = '2024-01-05', dateexact = '1', finished = '1',
			winner = firstWon and '1' or '2', bestof = '5', extradata = {}, match2bracketdata = {}, match2games = {},
			match2opponents = {opponent(match[1], match[3], firstWon), opponent(match[2], match[4], not firstWon)},
		}
	end

	-- The matches the lpdb stub returns, a test can replace them
	local storedMatches

	before_each(function()
		storedMatches = MATCHES
		stub(mw.ext.LiquipediaDB, 'lpdb', function(tableName)
			return tableName == 'match2' and Array.map(storedMatches, matchRecord) or {}
		end)
	end)

	after_each(function()
		---@diagnostic disable-next-line: undefined-field
		mw.ext.LiquipediaDB.lpdb:revert()
	end)

	local function finalStandings(args)
		args.tiebreakers = '["points", "gamediff"]'
		local standings = StandingsTable.parse(args, 'group')
		local entries = Array.filter(standings.entries, function(entry)
			return entry.roundindex == standings.roundcount
		end)
		return Array.map(Array.sortBy(entries, function(entry) return entry.slotindex end), function(entry)
			return {
				entry.opponent.players[1].displayName, entry.points, entry.match.w, entry.match.l,
				entry.extradata.additionalStatsValues['full.gamediff'].display,
			}
		end)
	end

	local function importArgs()
		local args = {individual = 'true'}
		for round = 1, #MATCHES do
			args['round' .. round] = {matches = 'abc_R01-M00' .. round}
		end
		return args
	end

	it('counts the matches for each listed player', function()
		local args = importArgs()
		Array.forEach(PLAYERS, function(player) table.insert(args, {type = 'solo', player}) end)
		assert.are_same(EXPECTED, finalStandings(args))
	end)

	it('imports the players when none are listed', function()
		assert.are_same(EXPECTED, finalStandings(importArgs()))
	end)

	it('imports only the listed players without importopponents', function()
		local args = importArgs()
		args.importopponents = 'false'
		table.insert(args, {type = 'solo', 'Alpha'})
		assert.are_same({EXPECTED[1]}, finalStandings(args))
	end)

	it('keeps the duos together by default', function()
		local args = importArgs()
		args.individual = nil
		local standings = StandingsTable.parse(args, 'group')
		assert.is_true(Array.all(standings.entries, function(entry) return entry.opponent.type == 'duo' end))
	end)

	describe('parsed match', function()
		local StandingsParseLpdb = require('Module:Standings/Parse/Lpdb')
		local Table = require('Module:Table')

		local function import(match, options)
			storedMatches = {match}
			return StandingsParseLpdb.importFromMatches(
				{{roundNumber = 1, matches = {'abc_R01-M001'}}},
				function(opponent) return opponent.score end,
				{{opponent = {type = 'solo', players = {{pageName = 'Alpha', displayName = 'Alpha'}}, extradata = {}}}},
				Table.merge(options, {individual = true})
			)
		end

		local function names(opponents)
			return Array.map(opponents, function(opponentData) return opponentData.opponent.name end)
		end

		it('names the opponents after the player and keeps the match opponent index', function()
			local opponents = import(MATCHES[3], {importOpponents = true})
			assert.are_same({'Delta', 'Bravo', 'Echo', 'Alpha'}, names(opponents))
			assert.are_same({1, 1, 2, 2}, Array.map(opponents, function(opponentData)
				return opponentData.rounds[1].matchOpponentIndex
			end))
		end)

		it('counts the match for the partner of a tbd player', function()
			assert.are_same(
				{'Alpha', 'Bravo', 'Charlie'},
				names(import({{'Alpha', 'TBD'}, {'Bravo', 'Charlie'}, 3, 0}, {importOpponents = true}))
			)
		end)

		it('requires every player to be listed in exclusive mode', function()
			assert.are_same({}, import(MATCHES[2], {exclusive = true}))
		end)

		it('never counts a match without opponents to count, even in exclusive mode', function()
			assert.are_same({false, false}, {StandingsParseLpdb.checkRelevance({}, true)})
		end)

		it('only supports overtime for Bo1 matches', function()
			assert.error(function() import(MATCHES[2], {importOpponents = true, overtime = true}) end)
		end)
	end)
end)
