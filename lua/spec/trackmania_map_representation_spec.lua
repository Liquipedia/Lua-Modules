--- Triple Comment to Enable our LLS Plugin
describe('Trackmania map representation', function()
	local Maps
	local Map
	local mapLookupStub
	local mapsByPage = {}
	setup(function()
		SetActiveWiki('trackmania')
		Maps = require('Module:Features/MapRepresentation/Lib/Maps')
		Map = require('Module:Map')
		mapLookupStub = stub(Map, 'getMapByPageName', function(pageName)
			return mapsByPage[pageName]
		end)
	end)
	teardown(function()
		mapLookupStub:revert()
		mapsByPage = {}
		SetActiveWiki()
	end)

	it('counts, ranks and sorts maps', function()
		local maps, total = Maps.countMaps({
			{map = 'Map A'},
			{map = 'Map B'},
			{map = 'Map A'},
		})

		assert.are_equal(3, total)
		assert.are_equal(2, #maps)
		assert.are_equal('Map A', maps[1].name)
		assert.are_equal(2, maps[1].count)
		assert.are_equal(1, maps[1].rank)
		assert.are_equal(2 / 3, maps[1].ratio)
		assert.are_equal('Map B', maps[2].name)
		assert.are_equal(1, maps[2].count)
		assert.are_equal(2, maps[2].rank)
		assert.are_equal(1 / 3, maps[2].ratio)
	end)

	it('resolves map redirects', function()
		local resolveStub = stub(mw.ext.TeamLiquidIntegration, 'resolve_redirect', function(name)
			return name == 'Map A alias' and 'Map A' or name
		end)

		local maps, total = Maps.countMaps({
			{map = 'Map A'},
			{map = 'Map A alias'},
		})
		resolveStub:revert()

		assert.are_equal(2, total)
		assert.are_equal(1, #maps)
		assert.are_equal('Map A', maps[1].name)
		assert.are_equal(2, maps[1].count)
		assert.are_equal(1, maps[1].ratio)
	end)

	it('skips empty maps and falls back to display names', function()
		local maps, total = Maps.countMaps({
			{map = ''},
			{},
			{mapDisplayName = 'Display Only'},
			{map = 'Map A', mapDisplayName = 'Display A'},
		})

		assert.are_equal(2, total)
		assert.are_equal(2, #maps)
		assert.are_equal('Display A', maps[1].name)
		assert.are_equal(0.5, maps[1].ratio)
		assert.are_equal('Display Only', maps[2].name)
		assert.are_equal(0.5, maps[2].ratio)
	end)

	it('resolves map page and display names via map data', function()
		mapsByPage['Ancient/cs2'] = {displayName = 'Ancient', pageName = 'Ancient/cs2'}
		mapsByPage['Mirage/cs2'] = {displayName = 'Mirage', pageName = 'Mirage/cs2'}

		local maps = Maps.countMaps({
			{map = 'Ancient/cs2'},
			{map = 'Mirage/cs2', mapDisplayName = 'Mirage (CS2)'},
		})

		assert.are_equal('Ancient', maps[1].name)
		assert.are_equal('Ancient/cs2', maps[1].pageName)
		assert.are_equal('Mirage (CS2)', maps[2].name)
		assert.are_equal('Mirage/cs2', maps[2].pageName)
	end)
end)

insulate('Trackmania map representation end to end', function()
	local CustomMapRepresentation
	local makeTitleStub
	local mapLookupStub
	setup(function()
		SetActiveWiki('trackmania')
		makeTitleStub = stub(mw.title, 'makeTitle', function(_, title, fragment)
			return {fullText = title .. (fragment and ('#' .. fragment) or '')}
		end)
		mapLookupStub = stub(require('Module:Map'), 'getMapByPageName', function() return nil end)
		CustomMapRepresentation = require('Module:Features/MapRepresentation/Custom')
	end)
	teardown(function()
		mapLookupStub:revert()
		makeTitleStub:revert()
		SetActiveWiki()
	end)

	it('renders the map table from match2 records', function()
		local lpdbStub = stub(mw.ext.LiquipediaDB, 'lpdb', function(tableName)
			assert.are_equal('match2', tableName)
			return {
				{
					match2id = 'R1-M1',
					pagename = 'Test_Tournament',
					match2opponents = {},
					match2bracketdata = {type = 'matchlist'},
					match2games = {{map = 'Map A'}, {map = 'Map A'}},
				},
				{
					match2id = 'R1-M2',
					pagename = 'Test_Tournament',
					match2opponents = {},
					match2bracketdata = {type = 'matchlist'},
					match2games = {{map = 'Map B'}, {map = ''}, {}},
				},
			}
		end)

		local output = tostring(CustomMapRepresentation.run{tournament = 'Test Tournament'})
		lpdbStub:revert()

		assert.is_truthy(output:find('Map A', 1, true))
		assert.is_truthy(output:find('2 (67%)', 1, true))
		assert.is_truthy(output:find('Map B', 1, true))
		assert.is_truthy(output:find('1 (33%)', 1, true))
		assert.is_truthy(output:find('Total', 1, true))
	end)
end)
