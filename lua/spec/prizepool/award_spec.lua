--- Triple Comment to Enable our LLS Plugin

-- Characterization tests for Module:PrizePool/Award.

describe('award prize pool', function()
	local AwardPrizePool = require('Module:PrizePool/Award')
	local InfoboxLeague = require('Module:Infobox/League/Custom')
	local Json = require('Module:Json')
	local Table = require('Module:Table')
	local tournamentData = require('test_assets.tournaments').dummy
	local TeamTemplateMock = require('wikis.commons.Mock.TeamTemplate')

	local LpdbPlacementStub

	before_each(function()
		TeamTemplateMock.setUp()
		stub(mw.ext.LiquipediaDB, 'lpdb', {})
		stub(mw.ext.LiquipediaDB, 'lpdb_tournament')
		LpdbPlacementStub = stub(mw.ext.LiquipediaDB, 'lpdb_placement')
		InfoboxLeague.run(tournamentData)
	end)

	after_each(function()
		TeamTemplateMock.tearDown()
		LpdbPlacementStub:revert()
		---@diagnostic disable-next-line: undefined-field
		mw.ext.LiquipediaDB.lpdb:revert()
		mw.ext.LiquipediaDB.lpdb_tournament:revert()
	end)

	local awardArgs = {
		type = {type = 'solo'},
		localcurrency = 'EUR',
		[1] = {award = 'MVP', localprize = '500', [1] = {'Rathoz', flag = 'se'}},
		[2] = {award = 'Best Team', usdprize = '100', [1] = {'Salt'}, [2] = {'Serral'}},
	}

	local IS_AWARD = true

	---@param args table
	---@return VNode
	local function build(args)
		return AwardPrizePool(args):create():build(IS_AWARD)
	end

	---@return table<string, table>
	local function storedByObjectName()
		local stored = {}
		for _, call in ipairs(LpdbPlacementStub.calls) do
			stored[call.vals[1]] = call.vals[2]
		end
		return stored
	end

	it('skips slots without an award', function()
		local prizePool = AwardPrizePool(Table.merge(awardArgs, {
			[3] = {usdprize = '10', [1] = {'Clem'}},
		})):create()
		assert.are_equal(2, #prizePool.placements)
		assert.are_same({'MVP', 'Best Team'}, {prizePool.placements[1].award, prizePool.placements[2].award})
	end)

	it('counts the participants before and up to each award', function()
		local prizePool = AwardPrizePool(awardArgs):create()
		assert.are_equal(0, prizePool.placements[1].previousTotalNumberOfParticipants)
		assert.are_equal(1, prizePool.placements[1].currentTotalNumberOfParticipants)
		assert.are_equal(1, prizePool.placements[2].previousTotalNumberOfParticipants)
		assert.are_equal(3, prizePool.placements[2].currentTotalNumberOfParticipants)
	end)

	describe('display', function()
		it('renders an award table with the award names in the first column', function()
			local output = tostring(build(awardArgs))
			assert.is_truthy(output:find('prizepooltable-award', 1, true))
			assert.is_truthy(output:find('<th data-align="center">Award</th>', 1, true))
			-- attribute order is unstable
			assert.is_truthy(output:find('<td class="prizepooltable%-place"[^>]*rowspan="1"[^>]*>MVP</td>'))
			assert.is_truthy(output:find('<td class="prizepooltable%-place"[^>]*rowspan="2"[^>]*>Best Team</td>'))
		end)

		it('merges equal prize cells of an award with several participants', function()
			local output = tostring(build(awardArgs))
			assert.is_truthy(output:find('<td[^>]*rowspan="2"[^>]*>%$100</td>'))
		end)

		it('has no placement background on its rows', function()
			local output = tostring(build(awardArgs))
			assert.is_nil(output:find('background-color', 1, true))
			assert.is_nil(output:find('bg%-'))
		end)

		it('uses award wording for the collapse toggle', function()
			local output = tostring(build(Table.merge(awardArgs, {collapseafter = 1})))
			assert.is_truthy(output:find('Show more Awards', 1, true))
			assert.is_truthy(output:find('Show less Awards', 1, true))
			assert.are_equal(2, select(2, output:gsub('table2__row%-%-hide%-on%-collapse', '')))
		end)

		it('display snapshot', function()
			GoldenTest('prize_pool_award', tostring(build(Table.merge(awardArgs, {storelpdb = false}))))
		end)
	end)

	describe('lpdb storage', function()
		it('stores one award record per participant', function()
			build(awardArgs)
			assert.stub(LpdbPlacementStub).called(3)

			local stored = storedByObjectName()
			assert.is_truthy(stored['award_MVP1_Rathoz'])
			assert.is_truthy(stored['award_Best Team1_Salt'])
			assert.is_truthy(stored['award_Best Team1_Serral'])
		end)

		it('stores the award record fields', function()
			build(awardArgs)
			assert.stub(LpdbPlacementStub).was.called_with('award_MVP1_Rathoz', {
				date = '2022-10-15',
				extradata = '{"award":"MVP","prizepoints":"","prizepoints2":""}',
				game = 'commons',
				icon = 'test.png',
				icondark = 'test dark.png',
				individualprizemoney = 485.48638453434500662,
				lastvsdata = '[]',
				liquipediatier = '1',
				liquipediatiertype = 'Qualifier',
				mode = 'award_individual',
				opponentname = 'Rathoz',
				opponentplayers = '{"p1":"Rathoz","p1dn":"Rathoz","p1flag":"Sweden"}',
				opponenttype = 'solo',
				parent = 'FakePage',
				participant = 'Rathoz', -- Legacy
				participantflag = 'Sweden', -- Legacy
				participantlink = 'Rathoz', -- Legacy
				players = '{"p1":"Rathoz","p1dn":"Rathoz","p1flag":"Sweden"}', -- Legacy
				prizemoney = 485.48638453434500662,
				prizepoolindex = 1,
				series = 'Test Series',
				shortname = 'Test Tourney',
				startdate = '2022-10-13',
				tournament = 'Test Tournament',
				type = 'Offline',
				weight = 0,
			})
		end)

		it('names team award records by the lowercased participant', function()
			build{
				type = {type = 'team'},
				[1] = {award = 'Best Team', usdprize = '100', [1] = {'mouz'}},
			}
			local objectNames = {}
			for _, call in ipairs(LpdbPlacementStub.calls) do
				table.insert(objectNames, call.vals[1])
			end
			assert.are_same({'award_Best Team_mouz'}, objectNames)
		end)

		it('stores a copy of the references for each participant of an award', function()
			local prizePool = AwardPrizePool{
				type = {type = 'solo'},
				storelpdb = false,
				[1] = {
					award = 'MVP',
					references = Json.stringify{{name = 'ref1', url = 'https://example.com', title = 'Source'}},
					[1] = {'Salt'},
					[2] = {'Serral'},
				},
			}:create()
			local entries = prizePool.placements[1]:_getLpdbData(1, '')
			assert.are_same({{name = 'ref1', url = 'https://example.com', title = 'Source'}}, entries[1].extradata.references)
			assert.are_same(entries[1].extradata.references, entries[2].extradata.references)
			assert.are_not_equal(entries[1].extradata.references, entries[2].extradata.references)
		end)

		it('stores nothing when storage is disabled', function()
			build(Table.merge(awardArgs, {storelpdb = false}))
			assert.stub(LpdbPlacementStub).called(0)
		end)
	end)
end)
