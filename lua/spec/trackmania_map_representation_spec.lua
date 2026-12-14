--- Triple Comment to Enable our LLS Plugin
describe('Trackmania map representation', function()
	local Maps
	setup(function()
		SetActiveWiki('trackmania')
		Maps = require('Module:Features/MapRepresentation/Lib/Maps')
	end)
	teardown(function() SetActiveWiki() end)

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
end)

insulate('Trackmania map representation end to end', function()
	local CustomMapRepresentation
	local makeTitleStub
	setup(function()
		SetActiveWiki('trackmania')
		makeTitleStub = stub(mw.title, 'makeTitle', function(_, title, fragment)
			return {fullText = title .. (fragment and ('#' .. fragment) or '')}
		end)
		CustomMapRepresentation = require('Module:Features/MapRepresentation/Custom')
	end)
	teardown(function()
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
