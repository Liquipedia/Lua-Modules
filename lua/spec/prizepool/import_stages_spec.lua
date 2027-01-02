--- Triple Comment to Enable our LLS Plugin

--- Fixtures only name the fields the import reads.
---@diagnostic disable: missing-fields

--[[
Characterization tests for fetching the stages a prize pool imports from: group tables and brackets are read
from LPDB (stubbed per table) and sorted into stages.
]]

describe('prize pool import stages', function()
	local Array = require('Module:Array')
	local InfoboxLeague = require('Module:Infobox/League/Custom')
	local Opponent = require('Module:Opponent/Custom')
	local PrizePool = require('Module:PrizePool')
	local Table = require('Module:Table')
	local tournamentData = require('test_assets.tournaments').dummy
	local TeamTemplateMock = require('wikis.commons.Mock.TeamTemplate')

	--- The bracket of the import fixtures, as LPDB returns it for a page.
	---@param bracketIndex integer
	---@return table[]
	local function bracketRecords(bracketIndex)
		return Array.map(require('test_assets.lpdb_match2').prizePoolImport, function(record)
			return Table.deepMerge(record, {
				match2bracketid = 'IMPORTTEST',
				namespace = 0,
				match2bracketdata = {bracketindex = bracketIndex},
			})
		end)
	end

	---@param fields table
	---@return table
	local function standingsTable(fields)
		return Table.deepMerge({
			pagename = 'Example_Championship/2024',
			namespace = 0,
			standingsindex = 0,
			title = 'Group A',
			type = 'league',
			matches = {},
			config = {},
			extradata = {roundcount = 3, finished = true, enddate = '2024-01-02', bracketindex = 0},
		}, fields)
	end

	---@param name string
	---@param placement integer
	---@param fields table?
	---@return table
	local function standingsEntry(name, placement, fields)
		return Table.deepMerge({
			opponenttype = 'solo',
			opponentname = name,
			opponentplayers = {p1 = name, p1dn = name},
			placement = tostring(placement),
			currentstatus = 'down',
			scoreboard = {match = {w = 3 - placement, d = 0, l = placement}},
			extradata = {slotindex = placement},
		}, fields or {})
	end

	---@param data {standingstable: table[]?, standingsentry: table[]?, match2: table[]?}
	local function stubLpdb(data)
		stub(mw.ext.LiquipediaDB, 'lpdb', function(tableName)
			return data[tableName] or {}
		end)
	end

	---@param prizePool PrizePool
	---@return {place: string, name: string?, wdl: string?, lastVs: string?}[]
	local function summarize(prizePool)
		return Array.flatMap(prizePool.placements, function(placement)
			return Array.map(placement.opponents, function(opponent)
				local additionalData = opponent.additionalData or {}
				return {
					place = placement.placeStart .. '-' .. placement.placeEnd,
					name = Opponent.toName(opponent.opponentData),
					wdl = additionalData.GROUPSCORE,
					lastVs = additionalData.LASTVS and Opponent.toName(additionalData.LASTVS) or nil,
				}
			end)
		end)
	end

	local args = {type = {type = 'solo'}, import = true, storelpdb = false}

	local originalNamespaces

	before_each(function()
		originalNamespaces = mw.site.namespaces
		mw.site.namespaces = {[0] = {name = ''}}
		stub(mw.title, 'makeTitle', function(namespace, title, fragment)
			local prefix = (namespace or '') ~= '' and (namespace .. ':') or ''
			return {fullText = prefix .. title .. (fragment and ('#' .. fragment) or '')}
		end)
		TeamTemplateMock.setUp()
		stub(mw.ext.LiquipediaDB, 'lpdb', {})
		stub(mw.ext.LiquipediaDB, 'lpdb_tournament')
		InfoboxLeague.run(tournamentData)
		---@diagnostic disable-next-line: undefined-field
		mw.ext.LiquipediaDB.lpdb:revert()
	end)

	after_each(function()
		mw.site.namespaces = originalNamespaces
		---@diagnostic disable-next-line: undefined-field
		mw.title.makeTitle:revert()
		TeamTemplateMock.tearDown()
		---@diagnostic disable-next-line: undefined-field
		mw.ext.LiquipediaDB.lpdb:revert()
		mw.ext.LiquipediaDB.lpdb_tournament:revert()
	end)

	it('imports a bracket of the page', function()
		stubLpdb{match2 = bracketRecords(0)}
		local names = Array.map(summarize(PrizePool(args):create()), function(entry) return entry.name end)
		assert.are_same({'Serral', 'Maru', 'Clem', 'Reynor'}, names)
	end)

	it('imports the eliminated opponents of a group below the bracket that follows it', function()
		stubLpdb{
			standingstable = {standingsTable{}},
			standingsentry = {
				standingsEntry('Oliveira', 2),
				standingsEntry('Cure', 3),
				standingsEntry('Rogue', 1, {currentstatus = 'up'}),
			},
			match2 = bracketRecords(1),
		}
		assert.are_same({
			{place = '1-1', name = 'Serral', lastVs = 'Maru'},
			{place = '2-2', name = 'Maru', lastVs = 'Serral'},
			{place = '3-3', name = 'Clem', lastVs = 'Reynor'},
			{place = '4-4', name = 'Reynor', lastVs = 'Clem'},
			{place = '5-5', name = 'Oliveira', wdl = '1/2'},
			{place = '6-6', name = 'Cure', wdl = '0/3'},
		}, summarize(PrizePool(args):create()))
	end)

	it('orders a group after a bracket with a lower bracket index into a later stage', function()
		stubLpdb{
			standingstable = {standingsTable{extradata = {bracketindex = 2}}},
			standingsentry = {standingsEntry('Oliveira', 1), standingsEntry('Cure', 2)},
			match2 = bracketRecords(1),
		}
		local names = Array.map(summarize(PrizePool(args):create()), function(entry) return entry.name end)
		-- the group is the last stage, so its winner is imported too
		assert.are_same({'Oliveira', 'Cure'}, Array.sub(names, 1, 2))
	end)

	it('uses the slot index for unfinished groups and the place mapping of the group', function()
		stubLpdb{
			standingstable = {standingsTable{extradata = {finished = false, placemapping = {[1] = 3, [2] = 4}}}},
			standingsentry = {
				standingsEntry('Oliveira', 1, {extradata = {slotindex = 2, placerange = {4, 4}}}),
				standingsEntry('Cure', 2, {extradata = {slotindex = 1, placerange = {3, 3}}}),
			},
		}
		local entries = summarize(PrizePool(Table.merge(args, {stage1importWinners = true})):create())
		assert.are_same({'Cure', 'Oliveira'}, Array.map(entries, function(entry) return entry.name end))
	end)

	it('skips groups without rounds', function()
		local group = standingsTable{}
		group.extradata.roundcount = nil
		stubLpdb{
			standingstable = {group},
			standingsentry = {standingsEntry('Oliveira', 2)},
			match2 = bracketRecords(1),
		}
		local names = Array.map(summarize(PrizePool(args):create()), function(entry) return entry.name end)
		assert.are_same({'Serral', 'Maru', 'Clem', 'Reynor'}, names)
	end)

	it('ignores free for all brackets', function()
		local ffaMatch = Table.deepMerge(bracketRecords(0)[1], {})
		table.insert(ffaMatch.match2opponents, ffaMatch.match2opponents[1])
		stubLpdb{match2 = {ffaMatch}}
		local prizePool = PrizePool(Table.merge(args, {[1] = {[1] = {'Rathoz'}}})):create()
		assert.are_same({'Rathoz'}, Array.map(summarize(prizePool), function(entry) return entry.name end))
	end)
end)
