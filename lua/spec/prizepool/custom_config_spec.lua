--- Triple Comment to Enable our LLS Plugin

-- Tests for the PrizePoolCustomConfig hooks that wikis use to customize a prize pool.

describe('prize pool custom config', function()
	local AwardPrizePool = require('Module:PrizePool/Award')
	local InfoboxLeague = require('Module:Infobox/League/Custom')
	local PrizePool = require('Module:PrizePool')
	local Table = require('Module:Table')
	local tournamentData = require('test_assets.tournaments').dummy
	local TeamTemplateMock = require('wikis.commons.Mock.TeamTemplate')

	local IS_AWARD = true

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
		---@diagnostic disable-next-line: undefined-field
		mw.ext.LiquipediaDB.lpdb_tournament:revert()
	end)

	local function placementArgs()
		return {
			type = {type = 'solo'},
			import = false,
			storelpdb = true,
			points1 = 'points',
			[1] = {usdprize = '1,000', points1 = '10', [1] = {'Rathoz', flag = 'se'}},
			[2] = {usdprize = '500', dq = true, [1] = {'Salt'}},
		}
	end

	---@return table[]
	local function storedRecords()
		return Table.map(LpdbPlacementStub.calls, function(index, call)
			return index, {objectName = call.vals[1], record = call.vals[2]}
		end)
	end

	it('changes the arguments before they are read', function()
		local prizePool = PrizePool(placementArgs(), {
			adjustArgs = function(args)
				args.prizesummary = false
			end,
		}):create()
		assert.is_false(prizePool.options.prizeSummary)
	end)

	it('uses config defaults that template arguments still override', function()
		local customConfig = {configDefaults = {prizeSummary = false, exchangeInfo = false}}
		local prizePool = PrizePool(Table.merge(placementArgs(), {exchangeinfo = true}), customConfig):create()
		assert.is_false(prizePool.options.prizeSummary)
		assert.is_true(prizePool.options.exchangeInfo)
	end)

	it('keeps config defaults per prize pool', function()
		PrizePool(placementArgs(), {configDefaults = {prizeSummary = false}}):create()
		assert.is_true(PrizePool(placementArgs()):create().options.prizeSummary)
	end)

	it('rejects config defaults for unknown options', function()
		assert.has_error(function()
			PrizePool(placementArgs(), {configDefaults = {notAnOption = true}}):create()
		end)
	end)

	it('lets adjustConfig have the last word', function()
		local prizePool = PrizePool(Table.merge(placementArgs(), {storelpdb = true}), {
			adjustConfig = function(options)
				options.storeLpdb = false
			end,
		}):create()
		assert.is_false(prizePool.options.storeLpdb)
		prizePool:build()
		assert.stub(LpdbPlacementStub).called(0)
	end)

	it('adds special statuses for this prize pool only', function()
		local args = Table.merge(placementArgs(), {
			[2] = {usdprize = '500', dns = true, [1] = {'Salt'}},
		})
		local customConfig = {specialStatuses = {
			DNS = {
				active = function(slotArgs) return slotArgs.dns == true end,
				display = function() return 'DNS' end,
				lpdb = 'DNS',
			},
		}}
		local prizePool = PrizePool(args, customConfig):create()
		assert.are_equal('DNS', (prizePool.placements[2]:getActiveStatus()))
		assert.is_nil((PrizePool(args):create().placements[2]:getActiveStatus()))
	end)

	it('passes views to adjustLpdbData and stores its changes', function()
		local seen = {}
		PrizePool(placementArgs(), {
			adjustLpdbData = function(record, slot, opponent, prizePool)
				table.insert(seen, {
					placeStart = slot.placeStart,
					placeEnd = slot.placeEnd,
					specialStatus = slot.specialStatus,
					name = opponent.opponentData.players[1].pageName,
					usd = opponent.reward('BASE_CURRENCY1'),
					points = opponent.reward('POINTS1'),
					prizeIds = Table.map(prizePool.prizes, function(index, prize) return index, prize.id end),
					opponentType = prizePool.opponentType,
				})
				record.extradata.custom = 'yes'
				record.objectName = record.objectName .. '_custom'
			end,
		}):create():build()

		assert.are_same({
			{placeStart = 1, placeEnd = 1, name = 'Rathoz', usd = 1000, points = 10,
				prizeIds = {'BASE_CURRENCY1', 'POINTS1'}, opponentType = 'solo'},
			{placeStart = 2, placeEnd = 2, specialStatus = 'DQ', name = 'Salt', usd = 500,
				prizeIds = {'BASE_CURRENCY1', 'POINTS1'}, opponentType = 'solo'},
		}, seen)

		local stored = storedRecords()
		assert.are_equal(2, #stored)
		for _, entry in ipairs(stored) do
			assert.truthy(entry.objectName:find('_custom$'))
			assert.truthy(entry.record.extradata:find('"custom":"yes"', 1, true))
		end
	end)

	it('runs afterBuild with the built prize pool', function()
		local view
		PrizePool(placementArgs(), {
			afterBuild = function(prizePool)
				view = prizePool
			end,
		}):create():build()

		assert.are_equal('solo', view.opponentType)
		assert.are_equal(2, #view.slots)
		assert.are_equal('Rathoz', view.slots[1].opponents[1].opponentData.players[1].pageName)
		assert.are_equal(1000, view.slots[1].opponents[1].reward('BASE_CURRENCY1'))
	end)

	it('works for award prize pools', function()
		local awards = {}
		AwardPrizePool({
			type = {type = 'solo'},
			storelpdb = true,
			[1] = {award = 'MVP', usdprize = '100', [1] = {'Rathoz'}},
		}, {
			configDefaults = {prizeSummary = false},
			adjustLpdbData = function(record, slot, opponent, prizePool)
				table.insert(awards, {award = slot.award, placeStart = slot.placeStart,
					name = opponent.opponentData.players[1].pageName})
				record.extradata.custom = 'yes'
			end,
		}):create():build(IS_AWARD)

		assert.are_same({{award = 'MVP', name = 'Rathoz'}}, awards)
		local stored = storedRecords()
		assert.are_equal(1, #stored)
		assert.truthy(stored[1].record.extradata:find('"custom":"yes"', 1, true))
	end)
end)
