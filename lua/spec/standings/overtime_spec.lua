--- Triple Comment to Enable our LLS Plugin
describe('Standings overtime', function()
	local Info = require('Module:Info')
	local StandingsOvertime = require('Module:Standings/Overtime')
	local StandingsParseWiki = require('Module:Standings/Parse/Wiki')
	local StandingTableLegacySwiss = require('Module:Standings/Table/Legacy/Swiss')

	local originalStandingsConfig

	---@param regulationRounds integer?
	local function setRegulationRounds(regulationRounds)
		Info.config.standings = regulationRounds and {overtime = {regulationRounds = regulationRounds}} or {}
	end

	---@param scores integer[]
	---@param props {winner: integer?, status: string?}?
	local function makeGame(scores, props)
		props = props or {}
		return {
			scores = scores,
			winner = props.winner or (scores[1] > scores[2] and 1 or 2),
			status = props.status or '',
		}
	end

	---@param games table[]
	---@param finished boolean?
	local function makeMatch(games, finished)
		local lastGame = games[#games]
		return {
			finished = finished ~= false,
			bestof = 1,
			games = games,
			opponents = {
				{score = lastGame and lastGame.winner == 1 and 1 or 0, status = 'S', placement = 1},
				{score = lastGame and lastGame.winner == 2 and 1 or 0, status = 'S', placement = 2},
			},
		}
	end

	before_each(function()
		originalStandingsConfig = Info.config.standings
	end)

	after_each(function()
		Info.config.standings = originalStandingsConfig
	end)

	describe('regulationRounds', function()
		it('reads the wiki config', function()
			setRegulationRounds(12)
			assert.are_equal(12, StandingsOvertime.regulationRounds())
		end)

		it('prefers the override', function()
			setRegulationRounds(24)
			assert.are_equal(10, StandingsOvertime.regulationRounds(10))
			setRegulationRounds(nil)
			assert.are_equal(10, StandingsOvertime.regulationRounds(10))
		end)

		it('is nil without a config', function()
			setRegulationRounds(nil)
			assert.is_nil(StandingsOvertime.regulationRounds())
		end)
	end)

	describe('isOvertimeGame', function()
		it('is overtime when more rounds than regulation were played', function()
			assert.is_true(StandingsOvertime.isOvertimeGame(makeGame{7, 6}, 12))
			assert.is_true(StandingsOvertime.isOvertimeGame(makeGame{9, 6}, 12))
		end)

		it('is not overtime when only the regulation rounds were played', function()
			assert.is_false(StandingsOvertime.isOvertimeGame(makeGame{7, 5}, 12))
			assert.is_false(StandingsOvertime.isOvertimeGame(makeGame{7, 2}, 12))
		end)

		it('is not overtime for unplayed games', function()
			assert.is_false(StandingsOvertime.isOvertimeGame(makeGame({7, 6}, {status = 'notplayed'}), 12))
			-- games without a winner have not been played yet
			local noWinner = {scores = {7, 6}, winner = '', status = ''} --[[@as any]]
			assert.is_false(StandingsOvertime.isOvertimeGame(noWinner, 12))
			local noScores = {scores = {}, winner = nil, status = ''} --[[@as any]]
			assert.is_false(StandingsOvertime.isOvertimeGame(noScores, 12))
		end)

		it('is never overtime without regulation rounds', function()
			assert.is_false(StandingsOvertime.isOvertimeGame(makeGame{7, 6}))
		end)
	end)

	describe('isOvertimeMatch', function()
		it('is overtime when the game is', function()
			setRegulationRounds(12)
			assert.is_true(StandingsOvertime.isOvertimeMatch(makeMatch{makeGame{7, 6}}))
			assert.is_false(StandingsOvertime.isOvertimeMatch(makeMatch{makeGame{7, 5}}))
		end)

		it('is not overtime without games', function()
			setRegulationRounds(12)
			assert.is_false(StandingsOvertime.isOvertimeMatch(makeMatch{}))
		end)

		it('does not depend on the match score', function()
			setRegulationRounds(12)
			-- A Bo1 has a match score of 1-0 in maps, no matter how many rounds were played
			local match = makeMatch{makeGame{7, 6}}
			assert.are_equal(1, match.opponents[1].score + match.opponents[2].score)
			assert.is_true(StandingsOvertime.isOvertimeMatch(match))
		end)

		it('is never overtime without a configured number of regulation rounds', function()
			setRegulationRounds(nil)
			assert.is_false(StandingsOvertime.isOvertimeMatch(makeMatch{makeGame{7, 6}}))
		end)

		it('prefers the regulation rounds resolved on the match', function()
			setRegulationRounds(12)
			local match = makeMatch{makeGame{7, 3}}
			match.regulationRounds = 8
			assert.is_true(StandingsOvertime.isOvertimeMatch(match))
		end)
	end)

	describe('parseRegulationRounds', function()
		it('reads a positive integer', function()
			assert.are_equal(10, StandingsParseWiki.parseRegulationRounds{regulationrounds = '10'})
			assert.is_nil(StandingsParseWiki.parseRegulationRounds{})
		end)

		it('errors on invalid input', function()
			assert.error(function() StandingsParseWiki.parseRegulationRounds{regulationrounds = '0'} end)
			assert.error(function() StandingsParseWiki.parseRegulationRounds{regulationrounds = '-2'} end)
			assert.error(function() StandingsParseWiki.parseRegulationRounds{regulationrounds = '10.5'} end)
			assert.error(function() StandingsParseWiki.parseRegulationRounds{regulationrounds = 'ten'} end)
		end)
	end)

	describe('parseOvertime', function()
		it('reads the overtime flag', function()
			setRegulationRounds(12)
			assert.is_true(StandingsParseWiki.parseOvertime{overtime = 'true'})
			assert.is_false(StandingsParseWiki.parseOvertime{overtime = 'false'})
			assert.is_false(StandingsParseWiki.parseOvertime{})
		end)

		it('errors when enabled without regulation rounds being configured', function()
			setRegulationRounds(nil)
			assert.error(function() StandingsParseWiki.parseOvertime{overtime = 'true'} end)
			assert.is_false(StandingsParseWiki.parseOvertime{})
		end)

		it('does not require regulation rounds with overtimeflag', function()
			setRegulationRounds(nil)
			assert.is_true(StandingsParseWiki.parseOvertime{overtime = 'true', overtimeflag = 'true'})
			assert.error(function() StandingsParseWiki.parseOvertime{overtime = 'true', overtimeflag = 'false'} end)
		end)

		it('is overtime for matches flagged as overtime', function()
			setRegulationRounds(nil)
			local match = makeMatch{makeGame{4, 3}}
			match.extradata = {overtime = true}
			assert.is_true(StandingsOvertime.isOvertimeMatch(match))
			assert.is_true(StandingsOvertime.isOvertimeMatch{games = {}, extradata = {overtime = true}})
		end)

		it('allows the regulationrounds input instead of a wiki config', function()
			setRegulationRounds(nil)
			assert.is_true(StandingsParseWiki.parseOvertime{overtime = 'true', regulationrounds = '10'})
		end)
	end)

	describe('points', function()
		it('defaults to 3/2/1/0 with overtime', function()
			assert.are_same({w = 3, d = 1.5, l = 0, otw = 2, otl = 1}, StandingsParseWiki.parsePoints(nil, true))
		end)

		it('reads overtime points', function()
			assert.are_same(
				{w = 3, d = 1.5, l = 0, otw = 2.5, otl = 0},
				StandingsParseWiki.parsePoints('otwin=2.5, otloss=0', true)
			)
		end)

		it('rejects overtime points without overtime', function()
			assert.error(function() StandingsParseWiki.parsePoints('otwin=2') end)
			assert.error(function() StandingsParseWiki.parsePoints('otloss=1') end)
		end)
	end)

	describe('swiss scoring', function()
		local function score(scoreFunction, match, opponentIndex)
			return scoreFunction(match.opponents[opponentIndex], match)
		end

		it('gives 3/2/1/0 points with overtime', function()
			setRegulationRounds(12)
			local scoreFunction = StandingsParseWiki.makeScoringFunction('swiss', {}, true)
			local regulation = makeMatch{makeGame{7, 3}}
			local overtime = makeMatch{makeGame{7, 6}}
			assert.are_equal(3, score(scoreFunction, regulation, 1))
			assert.are_equal(0, score(scoreFunction, regulation, 2))
			assert.are_equal(2, score(scoreFunction, overtime, 1))
			assert.are_equal(1, score(scoreFunction, overtime, 2))
		end)

		it('gives no points for unfinished matches with overtime', function()
			setRegulationRounds(12)
			local scoreFunction = StandingsParseWiki.makeScoringFunction('swiss', {}, true)
			local live = makeMatch({makeGame{7, 6}}, false)
			assert.is_falsy(score(scoreFunction, live, 1))
			assert.is_falsy(score(scoreFunction, live, 2))
		end)

		it('gives half a regulation win for a draw with overtime', function()
			setRegulationRounds(12)
			local scoreFunction = StandingsParseWiki.makeScoringFunction('swiss', {}, true)
			local draw = makeMatch{makeGame({6, 6}, {winner = 0})}
			draw.winner = 0
			draw.opponents[2].placement = 1
			assert.are_equal(1.5, score(scoreFunction, draw, 1))
			assert.are_equal(1.5, score(scoreFunction, draw, 2))
		end)

		it('gives custom points for overtime results', function()
			setRegulationRounds(12)
			local scoreFunction = StandingsParseWiki.makeScoringFunction('swiss', {
				points = 'win=4, loss=-1, otwin=3, otloss=0.5',
			}, true)
			local regulation = makeMatch{makeGame{7, 3}}
			local overtime = makeMatch{makeGame{7, 6}}
			assert.are_equal(4, score(scoreFunction, regulation, 1))
			assert.are_equal(-1, score(scoreFunction, regulation, 2))
			assert.are_equal(3, score(scoreFunction, overtime, 1))
			assert.are_equal(0.5, score(scoreFunction, overtime, 2))
		end)

		it('gives overtime points over score points', function()
			setRegulationRounds(12)
			local scoreFunction = StandingsParseWiki.makeScoringFunction('swiss', {points = '1-0=5, 0-1=-5'}, true)
			local regulation = makeMatch{makeGame{7, 3}}
			local overtime = makeMatch{makeGame{7, 6}}
			assert.are_equal(5, score(scoreFunction, regulation, 1))
			assert.are_equal(-5, score(scoreFunction, regulation, 2))
			assert.are_equal(2, score(scoreFunction, overtime, 1))
			assert.are_equal(1, score(scoreFunction, overtime, 2))
		end)

		it('gives 1/0 points without overtime', function()
			setRegulationRounds(12)
			local scoreFunction = StandingsParseWiki.makeScoringFunction('swiss', {})
			local overtime = makeMatch{makeGame{7, 6}}
			assert.are_equal(1, score(scoreFunction, overtime, 1))
			assert.are_equal(0, score(scoreFunction, overtime, 2))
		end)
	end)

	describe('legacy swiss', function()
		it('enables overtime from show_otp', function()
			assert.is_true(StandingTableLegacySwiss.getStandardParameter{show_otp = 'true'}.overtime)
			assert.is_false(StandingTableLegacySwiss.getStandardParameter{}.overtime)
		end)

		it('maps the overtime points with show_otp', function()
			assert.are_equal(
				'win=3, draw=1, loss=0, otwin=2, otloss=1',
				StandingTableLegacySwiss.parsePoints{show_otp = 'true'}
			)
			assert.are_equal(
				'win=3, draw=1, loss=0, otwin=2.5, otloss=0.5, 1-0=4',
				StandingTableLegacySwiss.parsePoints{show_otp = 'true', otw_p = '2.5', otl_p = '0.5', ['1-0_p'] = '1'}
			)
		end)

		it('ignores the overtime points without show_otp', function()
			assert.are_equal('win=3, draw=1, loss=0', StandingTableLegacySwiss.parsePoints{otw_p = '2', otl_p = '1'})
		end)
	end)
end)
