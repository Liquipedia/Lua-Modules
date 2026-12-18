--- Triple Comment to Enable our LLS Plugin

describe('prize pool controller', function()
	local AwardPrizePool = require('Module:PrizePool/Award')
	local Controller = require('Module:Features/PrizePool/Controller')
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

	local placementArgs = {
		type = {type = 'solo'},
		import = false,
		storelpdb = true,
		[1] = {usdprize = '1,000', [1] = {'Rathoz', flag = 'se'}},
		[2] = {usdprize = '500', [1] = {'Salt'}},
	}

	local awardArgs = {
		type = {type = 'solo'},
		storelpdb = true,
		[1] = {award = 'MVP', usdprize = '100', [1] = {'Rathoz'}},
	}

	it('renders a placement prize pool like the class pipeline', function()
		local expected = tostring(PrizePool(Table.deepCopy(placementArgs)):create():build())
		assert.are_equal(expected, tostring(Controller.run(Table.deepCopy(placementArgs))))
	end)

	it('renders an award prize pool like the class pipeline, with the award defaults', function()
		local awardDefaults = {configDefaults = {prizeSummary = false, syncPlayers = true}}
		local expected = tostring(AwardPrizePool(Table.deepCopy(awardArgs), awardDefaults):create():build(IS_AWARD))
		assert.are_equal(expected, tostring(Controller.runAward(Table.deepCopy(awardArgs))))
	end)

	it('lets the template and the wiki override the award defaults', function()
		local fromTemplate = tostring(Controller.runAward(Table.merge(awardArgs, {prizesummary = true})))
		local fromWiki = tostring(Controller.runAward(Table.deepCopy(awardArgs), {configDefaults = {prizeSummary = true}}))
		assert.truthy(fromTemplate:find('are spread among the participants', 1, true))
		assert.truthy(fromWiki:find('are spread among the participants', 1, true))
		assert.falsy(tostring(Controller.runAward(Table.deepCopy(awardArgs))):find('are spread among', 1, true))
	end)

	it('passes the custom config on', function()
		local placementCalls, awardCalls = 0, 0
		Controller.run(Table.deepCopy(placementArgs), {
			adjustLpdbData = function() placementCalls = placementCalls + 1 end,
		})
		Controller.runAward(Table.deepCopy(awardArgs), {
			adjustLpdbData = function() awardCalls = awardCalls + 1 end,
		})
		assert.are_equal(2, placementCalls)
		assert.are_equal(1, awardCalls)
	end)
end)
