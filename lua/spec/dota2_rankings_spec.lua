--- Triple Comment to Enable our LLS Plugin
insulate('Rankings', function()
	local TeamTemplateMock = require('wikis.commons.Mock.TeamTemplate')
	local TestAsset = require('test_assets/dota2_rankings_example')
	local LpdbQuery, Dota2Extension

	before_each(function()
		TeamTemplateMock.setUp()
		LpdbQuery = stub(mw.ext.LiquipediaDB, 'lpdb', function() return {} end)
		Dota2Extension = stub(mw.ext.Dota2Ranking, 'get', function() return TestAsset end)
	end)

	after_each(function()
		Dota2Extension:revert()
		LpdbQuery:revert()
		TeamTemplateMock.tearDown()
	end)

	it('dota2', function()
		local RatingWidget = require('Module:Widget/Ratings')

		GoldenTest('dota2 rankings', tostring(RatingWidget{
			storageType = 'extension',
			teamLimit = 20,
		}))
	end)

	it('injected getRankings', function()
		local RatingWidget = require('Module:Widget/Ratings')
		local RatingsStorageFactory = require('Module:Ratings/Storage/Factory')

		local fromExtension = tostring(RatingWidget{storageType = 'extension', teamLimit = 20})
		Dota2Extension:clear()

		local getRankings = spy.new(RatingsStorageFactory.createGetRankings{storageType = 'extension'})
		Dota2Extension:clear()
		local fromInjected = tostring(RatingWidget{
			storageType = 'nope',
			getRankings = getRankings,
			dataProviderLogo = 'SAP_logo.svg',
			teamLimit = 20,
		})

		assert.spy(getRankings).called_with(20)
		assert.stub(Dota2Extension).called(1)
		assert.is_truthy(fromExtension:find('SAP_logo.svg', 1, true))
		assert.are_equal(fromExtension, fromInjected)
	end)

	it('unknown storage type', function()
		local RatingsStorageFactory = require('Module:Ratings/Storage/Factory')
		assert.error_matches(function()
			RatingsStorageFactory.createGetRankings{storageType = 'nope'}
		end, 'Unknown storage type: nope', nil, true)
	end)
end)
