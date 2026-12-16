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
		local Variables = require('Module:Variables')

		local fromExtension = tostring(RatingWidget{storageType = 'extension', teamLimit = 20})
		Dota2Extension:clear()
		Variables.varDefine('ratingsTableIndex', nil)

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

	it('gives each table on a page its own graph ids', function()
		local RatingWidget = require('Module:Widget/Ratings')

		local first = tostring(RatingWidget{storageType = 'extension', teamLimit = 2})
		local second = tostring(RatingWidget{storageType = 'extension', teamLimit = 2})

		local firstId = first:match('data%-ranking%-table%-id="([^"]+)"')
		local secondId = second:match('data%-ranking%-table%-id="([^"]+)"')
		assert.are_not_equal(firstId, secondId)
		assert.is_truthy(second:find('ratings-graph-view-' .. secondId, 1, true))
	end)

	it('links the footer to the given rankings page', function()
		local RatingWidget = require('Module:Widget/Ratings')
		local props = {storageType = 'extension', teamLimit = 5, isSmallerVersion = true}

		assert.is_truthy(tostring(RatingWidget(props)):find('Portal:Rankings', 1, true))

		props.rankingsPage = 'Portal:Example Rankings'
		assert.is_truthy(tostring(RatingWidget(props)):find('Portal:Example Rankings', 1, true))
	end)

	it('unknown storage type', function()
		local RatingsStorageFactory = require('Module:Ratings/Storage/Factory')
		assert.error_matches(function()
			RatingsStorageFactory.createGetRankings{storageType = 'nope'}
		end, 'Unknown storage type: nope', nil, true)
	end)
end)
