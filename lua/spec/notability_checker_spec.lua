--- Triple Comment to Enable our LLS Plugin
insulate('NotabilityChecker', function()
	local DateExt, NotabilityChecker, Table
	local YEAR = 365.2425 * 86400

	---@param yearsAgo number
	---@return string
	local function dateYearsAgo(yearsAgo)
		return os.date('!%Y-%m-%d', DateExt.getCurrentTimestamp() - math.floor(yearsAgo * YEAR)) --[[@as string]]
	end

	---@param props table
	---@return placement
	local function placement(props)
		return Table.merge({
			liquipediatier = '1',
			liquipediatiertype = '',
			placement = '1',
			date = dateYearsAgo(0.1),
			extradata = {},
			mode = '',
		}, props)
	end

	setup(function()
		SetActiveWiki('rocketleague')
		Table = require('Module:Table')
		DateExt = require('Module:Date/Ext')
		NotabilityChecker = require('Module:NotabilityChecker')
	end)

	teardown(function()
		SetActiveWiki()
	end)

	describe('points that drop off by placement', function()
		it('divides by placement', function()
			assert.are_equal(1000, NotabilityChecker.calculatePlacementWeight(placement{}))
			assert.are_equal(500, NotabilityChecker.calculatePlacementWeight(placement{placement = '2'}))
			assert.are_equal(250, NotabilityChecker.calculatePlacementWeight(placement{placement = '2-3', liquipediatier = '2'}))
		end)

		it('uses the tier type exponent', function()
			assert.are_equal(250 / 9, NotabilityChecker.calculatePlacementWeight(
				placement{placement = '3', liquipediatiertype = 'Qualifier'}
			))
		end)

		it('normalizes tier type names', function()
			assert.are_equal(250, NotabilityChecker.calculatePlacementWeight(
				placement{liquipediatiertype = 'Show Match'}
			))
		end)
	end)

	describe('modifiers', function()
		it('applies mode multipliers', function()
			assert.are_equal(500, NotabilityChecker.calculatePlacementWeight(placement{mode = '2v2'}))
			assert.are_equal(250, NotabilityChecker.calculatePlacementWeight(placement{mode = '1v1'}))
		end)

		it('applies the notability mod', function()
			assert.are_equal(2000, NotabilityChecker.calculatePlacementWeight(placement{extradata = {notabilitymod = '2'}}))
			assert.are_equal(0, NotabilityChecker.calculatePlacementWeight(placement{extradata = {notabilitymod = '0'}}))
		end)

		it('applies date loss unless ignored', function()
			assert.are_equal(1000, NotabilityChecker.calculatePlacementWeight(placement{date = dateYearsAgo(3.5)}))
			assert.are_equal(500 / 4, NotabilityChecker.calculatePlacementWeight(
				placement{liquipediatier = '2', date = dateYearsAgo(3.5)}
			))
			assert.are_equal(500, NotabilityChecker.calculatePlacementWeight(
				placement{liquipediatier = '2', date = dateYearsAgo(-1)}
			))
		end)
	end)

	describe('placements', function()
		it('treats forfeits as first and second', function()
			assert.are_equal(1000, NotabilityChecker.calculatePlacementWeight(placement{placement = 'W'}))
			assert.are_equal(500, NotabilityChecker.calculatePlacementWeight(placement{placement = 'l'}))
		end)

		it('scores unknown tiers and placements as zero', function()
			assert.are_equal(0, NotabilityChecker.calculatePlacementWeight(placement{placement = ''}))
			assert.are_equal(0, NotabilityChecker.calculatePlacementWeight(placement{placement = 'dq'}))
			assert.are_equal(0, NotabilityChecker.calculatePlacementWeight(placement{liquipediatier = '-1'}))
			assert.are_equal(0, NotabilityChecker.calculatePlacementWeight(placement{liquipediatiertype = 'Unknown'}))
		end)
	end)

	describe('run', function()
		it('sums team weight and average person weight', function()
			local LpdbStub = stub(mw.ext.LiquipediaDB, 'lpdb', function(_, parameters)
				if (parameters.offset or 0) > 0 then
					return {}
				end
				if parameters.conditions:find('Team A', 1, true) then
					return {placement{opponentname = 'Team A', pagename = 'A', tournament = 'A'}}
				elseif parameters.conditions:find('Player B', 1, true) then
					return {placement{opponentname = 'Player B', placement = '2', pagename = 'B', tournament = 'B'}}
				end
				return {}
			end)

			local output = tostring(NotabilityChecker.run{team = 'Team A', player1 = 'Player B', player2 = 'Player C'})

			assert.is_truthy(output:find('<b>Final weight:</b> 1250', 1, true))
			assert.is_truthy(output:find('team is <b>NOTABLE</b>', 1, true))
			assert.is_truthy(output:find('Tournaments found featuring Player C', 1, true))

			LpdbStub:revert()
		end)
	end)
end)

insulate('NotabilityChecker placement ranges', function()
	local NotabilityChecker, Table

	setup(function()
		SetActiveWiki('deltaforce')
		Table = require('Module:Table')
		NotabilityChecker = require('Module:NotabilityChecker')
	end)

	teardown(function()
		SetActiveWiki()
	end)

	---@param props table
	---@return number
	local function weight(props)
		return NotabilityChecker.calculatePlacementWeight(Table.merge({
			liquipediatier = '1',
			liquipediatiertype = '',
			date = '2000-01-01',
			extradata = {},
			mode = '',
		}, props))
	end

	it('awards points per placement range', function()
		assert.are_equal(20, weight{placement = '6'})
		assert.are_equal(15, weight{placement = '7-8'})
		assert.are_equal(10, weight{placement = '200'})
		assert.are_equal(0, weight{placement = '13', liquipediatier = '3'})
	end)

	it('uses mode specific tiers', function()
		assert.are_equal(10, weight{placement = '6', mode = 'Warfare'})
		assert.are_equal(5, weight{placement = '9', mode = 'wf'})
		assert.are_equal(15, weight{placement = '9', mode = 'ops'})
	end)
end)

insulate('NotabilityChecker with a prize factor', function()
	local NotabilityChecker, Table

	setup(function()
		SetActiveWiki('warcraft')
		Table = require('Module:Table')
		NotabilityChecker = require('Module:NotabilityChecker')
	end)

	teardown(function()
		SetActiveWiki()
	end)

	---@param props table
	---@return number
	local function weight(props)
		return NotabilityChecker.calculatePlacementWeight(Table.merge({
			liquipediatier = '1',
			liquipediatiertype = '',
			placement = '1',
			date = '2024-01-01',
			individualprizemoney = 0,
			extradata = {},
			mode = '',
		}, props))
	end

	it('multiplies by the prize factor', function()
		assert.are_equal(10, weight{})
		assert.are_equal(20.5 * 20, weight{individualprizemoney = 500})
		assert.are_equal(2.5 * 8 * 0.75, weight{individualprizemoney = 50, liquipediatier = '2', placement = '2'})
	end)
end)

insulate('NotabilityChecker with a maximum age', function()
	local NotabilityChecker

	setup(function()
		SetActiveWiki('starcraft2')
		NotabilityChecker = require('Module:NotabilityChecker')
	end)

	teardown(function()
		SetActiveWiki()
	end)

	it('only queries placements from the last years', function()
		local placementConditions
		local LpdbStub = stub(mw.ext.LiquipediaDB, 'lpdb', function(_, parameters)
			placementConditions = placementConditions or parameters.conditions
			return {}
		end)

		NotabilityChecker.run{player1 = 'Player A'}

		local cutOffDate = os.date('!%Y-%m-%d', os.time() - math.floor(3 * 365.2425 * 86400))
		assert.is_truthy(placementConditions:find('[[date::>' .. cutOffDate .. ']]', 1, true))

		LpdbStub:revert()
	end)

	it('displays only the placements it scored', function()
		local placementQueries = 0
		local LpdbStub = stub(mw.ext.LiquipediaDB, 'lpdb', function(tableName)
			if tableName == 'placement' then
				placementQueries = placementQueries + 1
			end
			return {}
		end)

		NotabilityChecker.run{player1 = 'Player A'}

		assert.are_equal(1, placementQueries)

		LpdbStub:revert()
	end)

	it('multiplies the prize by the placement and tier factors', function()
		assert.are_equal(4 * 5 * 1000, NotabilityChecker.calculatePlacementWeight{
			liquipediatier = '1', liquipediatiertype = '', placement = '1', individualprizemoney = 1000,
			date = '2025-01-01', extradata = {}, mode = '',
		})
		assert.are_equal(0, NotabilityChecker.calculatePlacementWeight{
			liquipediatier = '1', liquipediatiertype = 'Qualifier', placement = '1', individualprizemoney = 1000,
			date = '2025-01-01', extradata = {}, mode = '',
		})
	end)
end)

---@param defaults table
---@param props table?
---@return table
local function withDefaults(defaults, props)
	for key, value in pairs(props or {}) do
		defaults[key] = value
	end
	return defaults
end

---@param props table?
---@return table
local function talentTournament(props)
	return withDefaults({liquipediaTier = '1', type = 'Offline'}, props)
end

---@param props table?
---@return table
local function talentBroadcast(props)
	return withDefaults({position = 'Commentator', language = 'en', date = '2025-01-01'}, props)
end

insulate('NotabilityChecker broadcast talent', function()
	local Array, NotabilityChecker

	setup(function()
		SetActiveWiki('valorant')
		Array = require('Module:Array')
		NotabilityChecker = require('Module:NotabilityChecker')
	end)

	teardown(function()
		SetActiveWiki()
	end)

	---@param broadcast table
	---@param tournament table?
	---@return number
	local function weight(broadcast, tournament)
		return NotabilityChecker.calculateBroadcastWeight(broadcast, tournament)
	end

	it('awards points by tier and tournament type', function()
		assert.are_equal(30, weight(talentBroadcast(), talentTournament()))
		assert.are_equal(30, weight(talentBroadcast(), talentTournament{type = 'Online'}))
		assert.are_equal(10, weight(talentBroadcast(), talentTournament{liquipediaTier = '2', type = 'Online'}))
		assert.are_equal(15, weight(talentBroadcast(), talentTournament{liquipediaTier = '2', type = 'Online/Offline'}))
	end)

	it('applies tier type and publisher tier multipliers', function()
		assert.are_equal(15 * 0.25, weight(
			talentBroadcast(), talentTournament{liquipediaTier = '2', liquipediaTierType = 'Qualifier'}
		))
		assert.are_equal(60, weight(talentBroadcast(), talentTournament{publisherTier = 'sponsored'}))
	end)

	it('scores unknown tiers and missing tournaments as zero', function()
		assert.are_equal(0, weight(talentBroadcast(), talentTournament{liquipediaTier = '9'}))
		assert.are_equal(0, weight(talentBroadcast(), nil))
	end)

	it('counts each tournament once and keeps talent apart from placements', function()
		local tournaments = {
			{pagename = 'A', name = 'A', liquipediatier = '1', type = 'Offline', extradata = {}},
			{pagename = 'B', name = 'B', liquipediatier = '1', type = 'Online', extradata = {}},
		}
		local LpdbStub = stub(mw.ext.LiquipediaDB, 'lpdb', function(tableName, parameters)
			if (parameters.offset or 0) > 0 then
				return {}
			end
			if tableName == 'broadcasters' then
				return {
					{parent = 'A', pagename = 'A', position = 'Host', language = 'en', date = '2025-01-01', extradata = {}},
					{parent = 'A', pagename = 'A', position = 'Commentator', language = 'en', date = '2025-01-01', extradata = {}},
					{parent = 'B', pagename = 'B', position = 'Host', language = 'en', date = '2024-01-01', extradata = {}},
				}
			elseif tableName == 'tournament' then
				return Array.filter(tournaments, function(record)
					return parameters.conditions:find('[[pagename::' .. record.pagename .. ']]', 1, true) ~= nil
				end)
			end
			return {}
		end)

		local output = tostring(NotabilityChecker.run{player1 = 'Caster A'})

		assert.is_truthy(output:find('<b>Broadcast talent weight:</b> 60', 1, true))
		assert.is_truthy(output:find('<b>Final weight:</b> 0', 1, true))
		assert.is_truthy(output:find('person is <b>NOT NOTABLE</b>', 1, true))
		assert.is_truthy(output:find('person is <b>NOTABLE</b> as broadcast talent', 1, true))

		LpdbStub:revert()
	end)
end)

insulate('NotabilityChecker broadcast talent positions', function()
	local NotabilityChecker

	setup(function()
		SetActiveWiki('rocketleague')
		NotabilityChecker = require('Module:NotabilityChecker')
	end)

	teardown(function()
		SetActiveWiki()
	end)

	it('applies position multipliers', function()
		local tournament = talentTournament{liquipediaTier = '3'}
		assert.are_equal(25, NotabilityChecker.calculateBroadcastWeight(talentBroadcast(), tournament))
		assert.are_equal(25 * 0.75, NotabilityChecker.calculateBroadcastWeight(
			talentBroadcast{position = 'Observer'}, tournament
		))
	end)
end)

insulate('NotabilityChecker broadcast talent regions', function()
	local NotabilityChecker

	setup(function()
		SetActiveWiki('leagueoflegends')
		NotabilityChecker = require('Module:NotabilityChecker')
	end)

	teardown(function()
		SetActiveWiki()
	end)

	it('applies region multipliers and remote work', function()
		assert.are_equal(100, NotabilityChecker.calculateBroadcastWeight(
			talentBroadcast(), talentTournament{type = 'Online'}
		))
		assert.are_equal(200 * 0.6, NotabilityChecker.calculateBroadcastWeight(
			talentBroadcast(), talentTournament{region = 'North America'}
		))
		assert.are_equal(0, NotabilityChecker.calculateBroadcastWeight(
			talentBroadcast(), talentTournament{liquipediaTierType = 'Showmatch'}
		))
	end)
end)

---@param tournaments table[] tournament records, each also broadcast once by the talent
---@return table
local function stubTalentLpdb(tournaments)
	return stub(mw.ext.LiquipediaDB, 'lpdb', function(tableName, parameters)
		if (parameters.offset or 0) > 0 then
			return {}
		end
		if tableName == 'broadcasters' then
			local broadcasts = {}
			for _, record in ipairs(tournaments) do
				table.insert(broadcasts, {
					parent = record.pagename, pagename = record.pagename, position = 'Host', language = '',
					date = '2025-01-01', extradata = {},
				})
			end
			return broadcasts
		elseif tableName == 'tournament' then
			local found = {}
			for _, record in ipairs(tournaments) do
				if parameters.conditions:find('[[pagename::' .. record.pagename .. ']]', 1, true) then
					table.insert(found, record)
				end
			end
			return found
		end
		return {}
	end)
end

---@param count integer
---@param props table?
---@return table[]
local function talentTournamentRecords(count, props)
	local records = {}
	for index = 1, count do
		table.insert(records, withDefaults({
			pagename = 'T' .. index, name = 'T' .. index, liquipediatier = '3', type = 'Offline', extradata = {},
		}, props))
	end
	return records
end

insulate('NotabilityChecker broadcast talent organizers', function()
	local NotabilityChecker

	setup(function()
		SetActiveWiki('callofduty')
		NotabilityChecker = require('Module:NotabilityChecker')
	end)

	teardown(function()
		SetActiveWiki()
	end)

	it('applies the highest organizer multiplier', function()
		assert.are_equal(50, NotabilityChecker.calculateBroadcastWeight(
			talentBroadcast(), talentTournament{organizers = {organizer1 = 'Someone', organizer2 = 'Activision'}}
		))
		assert.are_equal(25, NotabilityChecker.calculateBroadcastWeight(
			talentBroadcast(), talentTournament{organizers = {organizer1 = 'Someone'}}
		))
	end)
end)

insulate('NotabilityChecker broadcast talent series', function()
	local NotabilityChecker

	setup(function()
		SetActiveWiki('crossfire')
		NotabilityChecker = require('Module:NotabilityChecker')
	end)

	teardown(function()
		SetActiveWiki()
	end)

	it('applies series multipliers', function()
		assert.are_equal(50, NotabilityChecker.calculateBroadcastWeight(
			talentBroadcast(), talentTournament{series = 'CrossFire_Stars'}
		))
	end)
end)

insulate('NotabilityChecker broadcast talent requirements', function()
	local NotabilityChecker

	setup(function()
		SetActiveWiki('rematch')
		NotabilityChecker = require('Module:NotabilityChecker')
	end)

	teardown(function()
		SetActiveWiki()
	end)

	it('is not notable without enough events', function()
		local LpdbStub = stubTalentLpdb(talentTournamentRecords(5))
		local output = tostring(NotabilityChecker.run{player1 = 'Caster A'})
		assert.is_truthy(output:find('<b>Broadcast talent weight:</b> 100', 1, true))
		assert.is_truthy(output:find('<b>Not met:</b> Events (5/10)', 1, true))
		assert.is_truthy(output:find('person is <b>NOT NOTABLE</b> as broadcast talent', 1, true))
		LpdbStub:revert()
	end)

	it('is notable with enough points and events', function()
		local LpdbStub = stubTalentLpdb(talentTournamentRecords(10))
		local output = tostring(NotabilityChecker.run{player1 = 'Caster A'})
		assert.is_truthy(output:find('<b>Met:</b> Events (10/10)', 1, true))
		assert.is_truthy(output:find('person is <b>NOTABLE</b> as broadcast talent', 1, true))
		LpdbStub:revert()
	end)
end)

insulate('NotabilityChecker broadcast talent requirements only', function()
	local NotabilityChecker

	setup(function()
		SetActiveWiki('ageofempires')
		NotabilityChecker = require('Module:NotabilityChecker')
	end)

	teardown(function()
		SetActiveWiki()
	end)

	it('is notable when any event count is met', function()
		local records = talentTournamentRecords(3)
		local LpdbStub = stubTalentLpdb(records)
		local output = tostring(NotabilityChecker.run{player1 = 'Caster A'})
		assert.is_falsy(output:find('Broadcast talent weight', 1, true))
		assert.is_truthy(output:find('A-Tier or higher events (0/1) or B-Tier or higher events (3/3)', 1, true))
		assert.is_truthy(output:find('person is <b>NOTABLE</b> as broadcast talent', 1, true))
		LpdbStub:revert()
	end)

	it('ignores events below the tier', function()
		local LpdbStub = stubTalentLpdb(talentTournamentRecords(3, {liquipediatier = '-1'}))
		local output = tostring(NotabilityChecker.run{player1 = 'Caster A'})
		assert.is_truthy(output:find('person is <b>NOT NOTABLE</b> as broadcast talent', 1, true))
		LpdbStub:revert()
	end)
end)
