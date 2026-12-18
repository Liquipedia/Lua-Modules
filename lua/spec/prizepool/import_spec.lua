--- Triple Comment to Enable our LLS Plugin

--- Fixtures only name the fields the import reads.
---@diagnostic disable: missing-fields

--[[
Characterization tests for Module:PrizePool/Import, with TournamentStructure.fetchStages stubbed.
Tests read opponents' additionalData directly because wiki customs read it too
(LASTVS, LASTVSMATCHID); commons never stores LASTVSMATCHID.
]]

describe('prize pool import', function()
	local Array = require('Module:Array')
	local InfoboxLeague = require('Module:Infobox/League/Custom')
	local Opponent = require('Module:Opponent/Custom')
	local PrizePool = require('Module:PrizePool')
	local Table = require('Module:Table')
	local TournamentStructure = require('Module:TournamentStructure')
	local Variables = require('Module:Variables')
	local tournamentData = require('test_assets.tournaments').dummy
	local TeamTemplateMock = require('wikis.commons.Mock.TeamTemplate')

	local FetchStagesStub

	---@param name string
	---@param score integer
	---@param placement integer
	---@return table
	local function opponentRecord(name, score, placement)
		return {
			type = 'solo',
			name = name,
			score = score,
			status = 'S',
			placement = placement,
			extradata = {},
			match2players = {{name = name, displayname = name, extradata = {}}},
		}
	end

	---@param matchId string
	---@param winner integer
	---@param names string[]
	---@param bracketData table?
	---@return table
	local function matchRecord(matchId, winner, names, bracketData)
		return {
			match2id = matchId,
			date = '2024-01-05 12:00:00',
			dateexact = '1',
			finished = '1',
			winner = tostring(winner),
			bestof = '3',
			mode = 'solo',
			extradata = {},
			match2games = {},
			match2bracketdata = bracketData or {type = 'bracket'},
			match2opponents = {
				opponentRecord(names[1], winner == 1 and 2 or 0, winner == 1 and 1 or 2),
				opponentRecord(names[2], winner == 2 and 2 or 0, winner == 2 and 1 or 2),
			},
		}
	end

	local bracket = require('test_assets.lpdb_match2').prizePoolImport

	---@param name string
	---@param placement integer
	---@param fields table
	---@return table
	local function standingRecord(name, placement, fields)
		return Table.merge({
			standingsindex = 0,
			type = 'league',
			placement = placement,
			currentstatus = 'down',
			extradata = {enddate = '2024-01-02', finished = 'true'},
			matches = {},
			opponent = {type = 'solo', name = name, players = {{pageName = name, displayName = name}}},
		}, fields)
	end

	--- A league group whose bottom two are eliminated.
	local group = {
		standingRecord('Oliveira', 5, {scoreboard = {match = {w = 1, d = 0, l = 2}}}),
		standingRecord('Cure', 6, {scoreboard = {match = {w = 0, d = 0, l = 3}}}),
	}

	---@param stages table
	local function stubStages(stages)
		FetchStagesStub = stub(TournamentStructure, 'fetchStages', function() return stages end)
	end

	---@param prizePool PrizePool
	---@return {place: string, name: string?, date: string?, lastVs: string?, score: table?,
	---matchId: string?, wdl: string?}[]
	local function summarize(prizePool)
		return Array.flatMap(prizePool.placements, function(placement)
			return Array.map(placement.opponents, function(opponent)
				local additionalData = opponent.additionalData or {}
				return {
					place = placement.placeStart .. '-' .. placement.placeEnd,
					name = Opponent.toName(opponent.opponentData),
					date = opponent.date,
					lastVs = additionalData.LASTVS and additionalData.LASTVS.name or nil,
					score = additionalData.LASTVSSCORE,
					matchId = additionalData.LASTVSMATCHID,
					wdl = additionalData.GROUPSCORE,
				}
			end)
		end)
	end

	local baseArgs = {type = {type = 'solo'}, import = true, storelpdb = false}

	before_each(function()
		TeamTemplateMock.setUp()
		stub(mw.ext.LiquipediaDB, 'lpdb', {})
		stub(mw.ext.LiquipediaDB, 'lpdb_tournament')
		stub(mw.ext.LiquipediaDB, 'lpdb_placement')
		InfoboxLeague.run(tournamentData)
	end)

	after_each(function()
		TeamTemplateMock.tearDown()
		if FetchStagesStub then
			FetchStagesStub:revert()
			FetchStagesStub = nil
		end
		---@diagnostic disable-next-line: undefined-field
		mw.ext.LiquipediaDB.lpdb:revert()
		mw.ext.LiquipediaDB.lpdb_tournament:revert()
		mw.ext.LiquipediaDB.lpdb_placement:revert()
	end)

	describe('enabling', function()
		it('does not import when import is disabled', function()
			stubStages{{bracket}}
			local prizePool = PrizePool(Table.merge(baseArgs, {import = false, [1] = {usdprize = '100'}})):create()
			assert.stub(FetchStagesStub).called(0)
			assert.are_equal(1, #prizePool.placements)
		end)

		it('does not import when the import limit is 0', function()
			stubStages{{bracket}}
			PrizePool(Table.merge(baseArgs, {importLimit = 0, [1] = {usdprize = '100'}})):create()
			assert.stub(FetchStagesStub).called(0)
		end)

		it('does not import by default for tournaments before 2023', function()
			-- the dummy tournament is from 2022
			stubStages{{bracket}}
			PrizePool{type = {type = 'solo'}, storelpdb = false, [1] = {usdprize = '100'}}:create()
			assert.stub(FetchStagesStub).called(0)
		end)

		it('imports by default for tournaments from 2023 on', function()
			Variables.varDefine('tournament_enddate', '2024-01-10')
			stubStages{{bracket}}
			PrizePool{type = {type = 'solo'}, storelpdb = false}:create()
			assert.stub(FetchStagesStub).called(1)
		end)
	end)

	describe('brackets', function()
		it('imports the placements of a bracket with a third place match', function()
			stubStages{{bracket}}
			local prizePool = PrizePool(baseArgs):create()
			assert.are_same({
				{place = '1-1', name = 'Serral', date = '2024-01-05 12:00:00', lastVs = 'Maru',
					score = {score = 2, vsscore = 0}, matchId = 'IMPORTTEST_R02-M001'},
				{place = '2-2', name = 'Maru', date = '2024-01-05 12:00:00', lastVs = 'Serral',
					score = {score = 0, vsscore = 2}, matchId = 'IMPORTTEST_R02-M001'},
				{place = '3-3', name = 'Clem', date = '2024-01-05 12:00:00', lastVs = 'Reynor',
					score = {score = 2, vsscore = 0}, matchId = 'IMPORTTEST_RxMTP'},
				{place = '4-4', name = 'Reynor', date = '2024-01-05 12:00:00', lastVs = 'Clem',
					score = {score = 0, vsscore = 2}, matchId = 'IMPORTTEST_RxMTP'},
			}, summarize(prizePool))
		end)

		it('stores the imported placements', function()
			stubStages{{bracket}}
			PrizePool(Table.merge(baseArgs, {storelpdb = true})):create():build()

			local stored = Array.map(mw.ext.LiquipediaDB.lpdb_placement.calls, function(call)
				local record = call.vals[2]
				return {
					placement = record.placement,
					opponentname = record.opponentname,
					date = record.date,
					lastvs = record.lastvs,
					lastscore = record.lastscore,
					lastvsscore = record.lastvsscore,
				}
			end)
			assert.are_same({
				{placement = 1, opponentname = 'Serral', date = '2024-01-05 12:00:00', lastvs = 'Maru',
					lastscore = 2, lastvsscore = 0},
				{placement = 2, opponentname = 'Maru', date = '2024-01-05 12:00:00', lastvs = 'Serral',
					lastscore = 0, lastvsscore = 2},
				{placement = 3, opponentname = 'Clem', date = '2024-01-05 12:00:00', lastvs = 'Reynor',
					lastscore = 2, lastvsscore = 0},
				{placement = 4, opponentname = 'Reynor', date = '2024-01-05 12:00:00', lastvs = 'Clem',
					lastscore = 0, lastvsscore = 2},
			}, stored)
		end)

		it('keeps the rewards entered on the slots', function()
			stubStages{{bracket}}
			local prizePool = PrizePool(Table.merge(baseArgs, {
				[1] = {usdprize = '100'},
				[2] = {usdprize = '50'},
			})):create()
			assert.are_equal(100, prizePool.placements[1].prizeRewards.BASE_CURRENCY1)
			assert.are_equal(50, prizePool.placements[2].prizeRewards.BASE_CURRENCY1)
			assert.are_equal('Serral', prizePool.placements[1].opponents[1].opponentData.name)
		end)

		it('keeps an opponent entered manually over the imported one', function()
			stubStages{{bracket}}
			local prizePool = PrizePool(Table.merge(baseArgs, {
				[1] = {[1] = {'Rathoz'}},
			})):create()
			assert.are_equal(1, #prizePool.placements[1].opponents)
			assert.are_equal('Rathoz', Opponent.toName(prizePool.placements[1].opponents[1].opponentData))
			assert.is_nil(prizePool.placements[1].opponents[1].additionalData.LASTVS)
		end)

		it('leaves out the winner of a bracket that is not the last stage', function()
			stubStages{{bracket}, {bracket}}
			local names = Array.map(summarize(PrizePool(Table.merge(baseArgs, {
				stage2importWinners = false,
			})):create()), function(entry) return entry.name end)
			assert.are_same({'Maru', 'Clem', 'Reynor'}, Array.sub(names, 1, 3))
		end)

		it('keeps a player named bye', function()
			stubStages{{{
				matchRecord('IMPORTTEST_R01-M001', 1, {'Serral', 'Bye'}, {type = 'bracket', header = 'Final'}),
			}}}
			local names = Array.map(summarize(PrizePool(baseArgs):create()), function(entry) return entry.name end)
			assert.are_same({'Serral', 'Bye'}, names)
		end)

		it('removes literal byes', function()
			local semifinal = matchRecord('IMPORTTEST_R01-M001', 1, {'Serral', 'Bye'})
			semifinal.match2opponents[2] = {type = 'literal', name = 'BYE', score = 0, status = 'S', placement = 2,
				extradata = {}, match2players = {}}
			stubStages{{{
				semifinal,
				matchRecord('IMPORTTEST_R01-M002', 2, {'Clem', 'Maru'}),
				matchRecord('IMPORTTEST_R02-M001', 1, {'Serral', 'Maru'}, {
					type = 'bracket',
					header = 'Final',
					lowerMatchIds = {'IMPORTTEST_R01-M001', 'IMPORTTEST_R01-M002'},
				}),
			}}}
			local entries = summarize(PrizePool(baseArgs):create())
			assert.are_same({'Serral', 'Maru', 'Clem'}, Array.map(entries, function(entry) return entry.name end))
			-- slot is sized after removing the bye
			assert.are_same({'1-1', '2-2', '3-3'}, Array.map(entries, function(entry) return entry.place end))
		end)
	end)

	describe('limits', function()
		it('imports up to the import limit', function()
			stubStages{{bracket}}
			local names = Array.map(summarize(PrizePool(Table.merge(baseArgs, {importLimit = 2})):create()),
				function(entry) return entry.name end)
			assert.are_same({'Serral', 'Maru'}, names)
		end)

		it('skips the first placements', function()
			stubStages{{bracket}}
			local entries = summarize(PrizePool(Table.merge(baseArgs, {placementsToSkip = 2})):create())
			assert.are_same({'Clem', 'Reynor'}, Array.map(entries, function(entry) return entry.name end))
			assert.are_same({'1-1', '2-2'}, Array.map(entries, function(entry) return entry.place end))
		end)

		it('shifts the imported placements down', function()
			stubStages{{bracket}}
			local entries = summarize(PrizePool(Table.merge(baseArgs, {shiftPlacementsBy = 1})):create())
			assert.are_equal('1-1', entries[1].place)
			assert.is_nil(entries[1].lastVs)
			assert.are_equal('Serral', entries[2].name)
			assert.are_equal('2-2', entries[2].place)
		end)
	end)

	describe('group tables', function()
		it('imports the eliminated opponents of a group below the bracket', function()
			stubStages{{group}, {bracket}}
			local entries = summarize(PrizePool(baseArgs):create())
			assert.are_same({
				{place = '5-5', name = 'Oliveira', date = '2024-01-02', score = {}, wdl = '1/2'},
				{place = '6-6', name = 'Cure', date = '2024-01-02', score = {}, wdl = '0/3'},
			}, Array.sub(entries, 5))
		end)

		it('stores the group score of the imported group opponents', function()
			stubStages{{group}, {bracket}}
			PrizePool(Table.merge(baseArgs, {storelpdb = true})):create():build()

			local groupScores = {}
			for _, call in ipairs(mw.ext.LiquipediaDB.lpdb_placement.calls) do
				groupScores[call.vals[2].opponentname] = call.vals[2].groupscore
			end
			assert.are_same({Oliveira = '1/2', Cure = '0/3'}, groupScores)
		end)

		it('uses the group score delimiter and shows draws when the group has them', function()
			stubStages{{{
				standingRecord('Oliveira', 5, {hasDraw = true, scoreboard = {match = {w = 1, d = 1, l = 1}}}),
			}}}
			local entries = summarize(PrizePool(Table.merge(baseArgs, {groupScoreDelimiter = '-'})):create())
			assert.are_equal('1-1-1', entries[1].wdl)
		end)

		it('only imports opponents with an elimination status', function()
			stubStages{{{
				standingRecord('Serral', 1, {currentstatus = 'up', scoreboard = {match = {w = 3, d = 0, l = 0}}}),
				standingRecord('Cure', 2, {scoreboard = {match = {w = 0, d = 0, l = 3}}}),
			}}, {bracket}}
			local names = Array.map(summarize(PrizePool(baseArgs):create()), function(entry) return entry.name end)
			assert.are_same({'Serral', 'Maru', 'Clem', 'Reynor', 'Cure'}, names)
		end)

		it('takes the last match of a swiss group from lpdb instead of the group score', function()
			stubStages{{{
				standingRecord('Cure', 8, {
					type = 'swiss',
					matches = {'klmnopqrst_0001'},
					scoreboard = {match = {w = 0, d = 0, l = 3}},
				}),
			}}}
			---@diagnostic disable-next-line: undefined-field
			mw.ext.LiquipediaDB.lpdb:revert()
			local lpdbStub = stub(mw.ext.LiquipediaDB, 'lpdb', function(tableName)
				if tableName ~= 'match2' then
					return {}
				end
				return {Table.merge(matchRecord('klmnopqrst_0001', 1, {'Oliveira', 'Cure'}), {date = '2024-01-01 10:00:00'})}
			end)

			local entries = summarize(PrizePool(baseArgs):create())

			assert.stub(lpdbStub).was.called_with('match2', {
				conditions = '[[match2id::klmnopqrst_0001]]',
				order = 'date desc, match2id desc',
				query = 'match2id, date, match2opponents, winner',
				limit = 1000,
			})
			assert.are_same({
				{place = '1-1', name = 'Cure', date = '2024-01-01 10:00:00', lastVs = 'Oliveira',
					score = {score = 0, vsscore = 2}, matchId = 'klmnopqrst_0001'},
			}, entries)
		end)
	end)
end)
