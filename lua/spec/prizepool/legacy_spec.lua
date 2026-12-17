--- Triple Comment to Enable our LLS Plugin

--[[
Characterization tests for Module:PrizePool/Legacy: the arguments it passes to the new prize pool.
It keeps module-level state, so each test is insulated.
]]

---@param moduleName string
---@param returnValues table[]
---@return {kind: 'placement'|'award', args: table}
local function convert(moduleName, returnValues)
	local Template = require('Module:Template')
	local CustomPrizePool = require('Module:PrizePool/Custom')
	local CustomAwardPrizePool = require('Module:PrizePool/Award/Custom')

	local result = {}
	stub(Template, 'retrieveReturnValues', function() return returnValues end)
	stub(CustomPrizePool, 'run', function(args) result = {kind = 'placement', args = args} end)
	stub(CustomAwardPrizePool, 'run', function(args) result = {kind = 'award', args = args} end)

	require(moduleName).run()

	return result
end

describe('legacy prize pool', function()
	insulate('placement prize pool', function()
		it('converts header and slots', function()
			local result = convert('Module:PrizePool/Legacy', {
				{
					prizeinfo = 'true',
					cutafter = '3',
					localcurrency = 'eur',
					points = 'Some Freetext',
					points2 = 'qualified',
					lpdb_prefix = 'x',
					mergeSlots = 'true',
				},
				{
					place = '1', usdprize = '1000', localprize = '900', points = '50', points2 = '[[Next Cup|Next]]',
					'Rathoz', flag1 = 'se', lastvs1 = 'Salt', lastscore1 = '3', lastvsscore1 = '1',
				},
				{place = '2', usdprize = '0', 'Salt', wofrom1 = 'Serral'},
				{place = '3-4', usdprize = '100', 'Clem'},
				{place = '3-4', usdprize = '100', 'Maru'},
				{place = 'dq', 'Oliveira'},
			})

			assert.are_equal('placement', result.kind)
			assert.are_same({
				collapseafter = '3',
				fillPlaceRange = false,
				freetext1 = 'Some Freetext',
				import = false,
				localcurrency = 'eur',
				lpdb_prefix = 'x',
				prizesummary = true,
				qualifies1 = 'Next_Cup',
				qualifies1name = 'Next',
				syncPlayers = false,
				type = {type = 'team'},
				{
					place = '1',
					{
						'Rathoz',
						flag = 'se',
						freetext1 = '50',
						lastvs = {'Salt'},
						lastvsscore = '3-1',
						localprize = '900',
						place = '1',
						qualified1 = true,
						usdprize = '1000',
					},
				},
				{
					place = '2',
					-- walkover becomes W-FF; a 0 prize is dropped
					{'Salt', lastvs = {'Serral'}, lastvsscore = 'W-FF', place = '2'},
				},
				{
					place = '3-4',
					-- merged slots copy slot fields onto each opponent
					{'Clem', lastvsscore = '-', place = '3-4', usdprize = '100'},
					{'Maru', lastvsscore = '-', place = '3-4', usdprize = '100'},
				},
				{
					dq = true,
					{'Oliveira', dq = true, lastvsscore = '-'},
				},
			}, result.args)
		end)
	end)

	insulate('award prize pool', function()
		it('converts an individual award and splits the player link from the name', function()
			local result = convert('Module:PrizePool/Legacy', {
				{award = 'true'},
				{award = 'MVP', usdprize = '100', 'Rathoz|Rath'},
			})

			assert.are_equal('award', result.kind)
			assert.are_same({
				fillPlaceRange = false,
				import = false,
				prizesummary = false,
				syncPlayers = false,
				type = {type = 'solo'},
				{award = 'MVP', usdprize = '100', {'Rath', lastvsscore = '-', link = 'Rathoz'}},
			}, result.args)
		end)
	end)

	insulate('custom handlers', function()
		it('lets a wiki adjust the header, slots and opponents', function()
			local Template = require('Module:Template')
			local CustomPrizePool = require('Module:PrizePool/Custom')
			local captured
			stub(Template, 'retrieveReturnValues', function() return {
				{},
				{place = '1', 'Rathoz'},
			} end)
			stub(CustomPrizePool, 'run', function(args) captured = args end)

			require('Module:PrizePool/Legacy').run{
				customHeader = function(newArgs) newArgs.custom = 'header' return newArgs end,
				customSlot = function(newData) newData.custom = 'slot' return newData end,
				customOpponent = function(opponentData) opponentData.custom = 'opponent' return opponentData end,
			}

			assert.are_equal('header', captured.custom)
			assert.are_equal('slot', captured[1].custom)
			assert.are_equal('opponent', captured[1][1].custom)
		end)
	end)

	insulate('end to end', function()
		it('renders and stores the converted prize pool', function()
			local InfoboxLeague = require('Module:Infobox/League/Custom')
			local Template = require('Module:Template')
			local TeamTemplateMock = require('wikis.commons.Mock.TeamTemplate')
			local tournamentData = require('test_assets.tournaments').dummy

			TeamTemplateMock.setUp()
			stub(mw.ext.LiquipediaDB, 'lpdb', {})
			stub(mw.ext.LiquipediaDB, 'lpdb_tournament')
			local lpdbPlacementStub = stub(mw.ext.LiquipediaDB, 'lpdb_placement')
			InfoboxLeague.run(tournamentData)
			stub(Template, 'retrieveReturnValues', function() return {
				{},
				{place = '1', usdprize = '1000', 'mouz'},
				{place = '2', usdprize = '500', 't1'},
			} end)

			local output = tostring(require('Module:PrizePool/Legacy').run())

			TeamTemplateMock.tearDown()
			---@diagnostic disable-next-line: undefined-field
			mw.ext.LiquipediaDB.lpdb:revert()
			mw.ext.LiquipediaDB.lpdb_tournament:revert()
			lpdbPlacementStub:revert()

			assert.is_truthy(output:find('prizepooltable-placement', 1, true))
			assert.stub(lpdbPlacementStub).called(2)
			assert.stub(lpdbPlacementStub).was.called_with('ranking_mouz', match._)
			assert.stub(lpdbPlacementStub).was.called_with('ranking_t1', match._)
		end)
	end)
end)
