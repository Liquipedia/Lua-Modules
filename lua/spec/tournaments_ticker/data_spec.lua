--- Triple Comment to Enable our LLS Plugin
describe('tournaments ticker data', function()
	local Array = require('Module:Array')
	local Tournament = require('Module:Tournament')
	local TickerData = require('Module:TournamentsTicker/Data')

	---@param pageName string
	---@param phase TournamentPhase
	---@param startDate integer
	---@param endDate integer
	---@return table
	local function makeTournament(pageName, phase, startDate, endDate)
		return {
			pageName = pageName,
			phase = phase,
			startDate = {timestamp = startDate},
			endDate = {timestamp = endDate},
		}
	end

	---@param tournaments StandardTournament[]
	---@return string[]
	local function pageNames(tournaments)
		return Array.map(tournaments, function(tournament) return tournament.pageName end)
	end

	before_each(function()
		stub(Tournament, 'getAllTournaments', function()
			return {
				makeTournament('OngoingLateStart', 'ONGOING', 300, 700),
				makeTournament('OngoingEarly', 'ONGOING', 100, 800),
				makeTournament('OngoingEarlyShort', 'ONGOING', 100, 500),
				makeTournament('UpcomingLate', 'UPCOMING', 2000, 2500),
				makeTournament('UpcomingEarly', 'UPCOMING', 1000, 1200),
				makeTournament('CompletedOld', 'FINISHED', 10, 50),
				makeTournament('CompletedRecent', 'FINISHED', 20, 90),
				makeTournament('CompletedRecentLongest', 'FINISHED', 5, 90),
			}
		end)
	end)

	after_each(function()
		---@diagnostic disable-next-line: undefined-field
		Tournament.getAllTournaments:revert()
	end)

	it('sorts ongoing tournaments by end date ascending', function()
		assert.are_same(
			{'OngoingEarlyShort', 'OngoingLateStart', 'OngoingEarly'},
			pageNames(TickerData.get{}.ongoing)
		)
	end)

	it('sorts upcoming tournaments by start date ascending', function()
		assert.are_same(
			{'UpcomingEarly', 'UpcomingLate'},
			pageNames(TickerData.get{}.upcoming)
		)
	end)

	it('sorts completed tournaments by end date descending', function()
		assert.are_same(
			{'CompletedRecent', 'CompletedRecentLongest', 'CompletedOld'},
			pageNames(TickerData.get{}.completed)
		)
	end)
end)
