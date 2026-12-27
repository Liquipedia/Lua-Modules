--- Triple Comment to Enable our LLS Plugin
describe('Ratings', function()
	local Ratings = require('Module:Ratings')

	local function makeMatch(id, status2)
		return {
			match2id = id,
			liquipediatier = '1',
			match2opponents = {
				{name = 'Team A', score = 4, status = 'S'},
				{name = 'Team B', score = 2, status = status2},
			},
		}
	end

	it('rates a match where both opponents have a regular score', function()
		local ratingTable = {}
		Ratings._processMatch(ratingTable, makeMatch('rated', 'S'))
		assert.is_not_nil(ratingTable['Team A'])
		assert.is_not_nil(ratingTable['Team B'])
	end)

	it('skips a match where only the second opponent has a non-regular status', function()
		local ratingTable = {}
		Ratings._processMatch(ratingTable, makeMatch('forfeit', 'FF'))
		assert.are_same({}, ratingTable)
	end)

	it('stores a transfer without a destination team', function()
		local DatapointStub = stub(mw.ext.LiquipediaDB, 'lpdb_datapoint')
		Ratings._storeTransfer('Team A', nil, 0)
		assert.stub(DatapointStub).was.called_with('LPR_TRANSFER_01/01/70_Team A_', match.is_table())
		DatapointStub:revert()
	end)
end)
