--- Triple Comment to Enable our LLS Plugin
insulate('Ratings json storage', function()
	local TeamTemplateMock = require('wikis.commons.Mock.TeamTemplate')
	local TestAsset = require('test_assets/mlbb_ratings_example')
	local Table = require('Module:Table')
	local DATA_PAGE = 'MediaWiki:Mobilelegends-ratings.json'
	local LpdbQuery, LoadJsonData, data

	local function findTeam(name)
		for _, team in ipairs(data.teams) do
			if team.team == name then
				return team
			end
		end
	end

	before_each(function()
		data = Table.deepCopy(TestAsset)
		TeamTemplateMock.setUp()
		LpdbQuery = stub(mw.ext.LiquipediaDB, 'lpdb', function() return {} end)
		LoadJsonData = stub(mw, 'loadJsonData', function() return data end)
	end)

	after_each(function()
		LoadJsonData:revert()
		LpdbQuery:revert()
		TeamTemplateMock.tearDown()
	end)

	it('renders', function()
		local RatingWidget = require('Module:Widget/Ratings')

		GoldenTest('mlbb rankings', tostring(RatingWidget{
			storageType = 'json',
			dataPage = DATA_PAGE,
			teamLimit = 20,
		}))
		assert.stub(LoadJsonData).called_with(DATA_PAGE)
	end)

	it('shows a data provider credit only when given', function()
		local RatingWidget = require('Module:Widget/Ratings')
		local props = {storageType = 'json', dataPage = DATA_PAGE, teamLimit = 5}

		assert.is_nil(tostring(RatingWidget(props)):find('Data provided by', 1, true))

		props.dataProviderLogo = 'Example_logo.svg'
		local withCredit = tostring(RatingWidget(props))
		assert.is_truthy(withCredit:find('Data provided by', 1, true))
		assert.is_truthy(withCredit:find('Example_logo.svg', 1, true))
	end)

	it('maps teams sorted by rank', function()
		local RatingsStorageFactory = require('Module:Ratings/Storage/Factory')
		local getRankings = RatingsStorageFactory.createGetRankings{storageType = 'json', dataPage = DATA_PAGE}

		local teams = getRankings(20)
		assert.are_same({1, 2, 3, 4, 15, 22}, Table.mapValues(teams, function(team) return team.rank end))
		assert.are_equal('Team Liquid', teams[1].name)
		assert.are_equal(0, teams[1].change)
		assert.are_equal(1, teams[6].change)
		assert.are_equal(10, #teams[6].progression)
		assert.is_nil(teams[6].progression[1].rank)
		assert.are_equal('2025-05-03', teams[6].progression[10].date)
		assert.are_equal('ranked', teams[1].extradata.status)
		assert.is_nil(teams[1].extradata.history)

		assert.are_equal(2, #getRankings(2))
	end)

	it('skips teams that are not ranked', function()
		findTeam('Team Liquid').status = 'provisional'
		local RatingsStorageJson = require('Module:Ratings/Storage/Json')

		local teams = RatingsStorageJson.createGetRankings(DATA_PAGE)(20)
		assert.are_equal(5, #teams)
		assert.are_equal('T1', teams[1].name)
	end)

	it('marks teams unranked in the previous week as new', function()
		findTeam('Team Liquid').history[9].rank = nil
		local RatingsStorageJson = require('Module:Ratings/Storage/Json')

		assert.is_nil(RatingsStorageJson.createGetRankings(DATA_PAGE)(1)[1].change)
	end)

	it('requires a data page', function()
		local RatingsStorageFactory = require('Module:Ratings/Storage/Factory')
		assert.error_matches(function()
			RatingsStorageFactory.createGetRankings{storageType = 'json'}
		end, 'dataPage is required for storage type json', nil, true)
	end)
end)
