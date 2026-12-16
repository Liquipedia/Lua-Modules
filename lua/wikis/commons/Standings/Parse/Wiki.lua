---
-- @Liquipedia
-- page=Module:Standings/Parse/Wiki
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local DateExt = Lua.import('Module:Date/Ext')
local Json = Lua.import('Module:Json')
local Logic = Lua.import('Module:Logic')
local MathUtil = Lua.import('Module:MathUtil')
local MatchGroupUtil = Lua.import('Module:MatchGroup/Util/Custom')
local Opponent = Lua.import('Module:Opponent/Custom')
local Table = Lua.import('Module:Table')
local TournamentStructure = Lua.import('Module:TournamentStructure')

local Condition = Lua.import('Module:Condition')
local ConditionTree = Condition.Tree
local ConditionNode = Condition.Node
local Comparator = Condition.Comparator
local BooleanOperator = Condition.BooleanOperator
local ColumnName = Condition.ColumnName

local StandingsOvertime = Lua.import('Module:Standings/Overtime')
local TiebreakerFactory = Lua.import('Module:Standings/Tiebreaker/Factory')
local TiebreakerScope = Lua.import('Module:Standings/Tiebreaker/Scope')

local StandingsParseWiki = {}

local DEFAULT_POINTS = {
	swiss = {w = 1, d = 0.5, l = 0},
	group = {w = 3, d = 1, l = 0},
}
local DEFAULT_OVERTIME_POINTS = {w = 3, d = 1.5, l = 0, otw = 2, otl = 1}
local RESULT_POINTS_KEYS = {win = 'w', draw = 'd', loss = 'l', otwin = 'otw', otloss = 'otl', walkoverloss = 'wol'}
local OVERTIME_POINTS_KEYS = {otw = true, otl = true}
local WALKOVER_LOSS_STATUSES = {FF = true, DQ = true}
local ADJUSTMENT_RECORDS = {
	match = {w = 'matchwins', d = 'matchdraws', l = 'matchlosses'},
	game = {w = 'gamewins', d = 'gamedraws', l = 'gamelosses'},
	round = {w = 'roundwins', l = 'roundlosses'},
}

--[[
{{FfaStandings|title=League Standings
|bg=1-10=stay, 11-20=down
|matches=...,...,...
<!-- Rounds -->
|round1={{Round|title=A vs B|started=true|finished=false}}
<more rounds>
<!-- Opponents -->
|{{TeamOpponent|dreamfire|r1=17|r2=-|r3=-|r4=34|r5=32|r6=-}}
<more opponents>
}}
]]

---@param args table
---@return {rounds: {roundNumber: integer, started: boolean?, finished: boolean?, title: string?, matches: string[]}[],
---opponents: StandingTableOpponentData[],
---bgs: table<integer, string>,
---matches: string[]}
function StandingsParseWiki.parseWikiInput(args)
	---@type {roundNumber: integer, started: boolean?, finished: boolean?, title: string?, matches: string[]}[]
	local rounds = {}
	for _, roundData, roundIndex in Table.iter.pairsByPrefix(args, 'round', {requireIndex = true}) do
		table.insert(rounds, StandingsParseWiki.parseWikiRound(roundData, roundIndex))
	end

	if Logic.isEmpty(rounds) then
		rounds = {StandingsParseWiki.parseWikiRound(args, 1)}
	end

	local date = DateExt.readTimestamp(args.date) or DateExt.getContextualDateOrNow()

	---@type StandingTableOpponentData[]
	local opponents = Array.map(args, function (opponentData)
		return StandingsParseWiki.parseWikiOpponent(opponentData, #rounds, date)
	end)

	local wrapperMatches = Array.parseCommaSeparatedString(args.matches)
	Array.extendWith(wrapperMatches, Array.flatMap(rounds, function(round)
		return round.matches
	end))

	return {
		rounds = rounds,
		opponents = opponents,
		bgs = StandingsParseWiki.parseWikiBgs(args.bg),
		matches = Array.unique(wrapperMatches),
	}
end

---@param roundInput string|table
---@param roundIndex integer
---@return {roundNumber: integer, started: boolean?, finished: boolean?, title: string?, matches: string[]}
function StandingsParseWiki.parseWikiRound(roundInput, roundIndex)
	local roundData = Json.parseIfString(roundInput)
	local matches = Array.parseCommaSeparatedString(roundData.matches)
	local startDate = DateExt.readTimestamp(roundData.sdate) or DateExt.defaultTimestamp
	local endDate = DateExt.readTimestamp(roundData.edate) or DateExt.defaultTimestamp
	local matchGroupsSpec = {
		matchGroupIds = Array.parseCommaSeparatedString(roundData.matchgroups),
		pageNames = {Array.parseCommaSeparatedString(roundData.stages)},
	}
	if Logic.isNotDeepEmpty(matchGroupsSpec) then
		local conditions = ConditionTree(BooleanOperator.all):add(TournamentStructure.getMatch2Filter(matchGroupsSpec))
		if not DateExt.isDefaultTimestamp(startDate) then
			conditions:add(ConditionNode(ColumnName('date'), Comparator.ge, startDate))
		end
		if not DateExt.isDefaultTimestamp(endDate) then
			conditions:add(ConditionNode(ColumnName('date'), Comparator.le, endDate))
		end
		Array.extendWith(matches, MatchGroupUtil.fetchMatchIds{
			conditions = conditions,
			limit = 1000,
		})
	end
	return {
		roundNumber = roundIndex,
		started = Logic.readBoolOrNil(roundData.started),
		finished = Logic.readBoolOrNil(roundData.finished),
		title = roundData.title,
		matches = Array.unique(matches),
	}
end

---@param opponentInput string|table
---@param numberOfRounds integer
---@param resolveDate string|number?
---@return StandingTableOpponentData
function StandingsParseWiki.parseWikiOpponent(opponentInput, numberOfRounds, resolveDate)
	local opponentData = Json.parseIfString(opponentInput)
	local rounds = {}
	for i = 1, numberOfRounds do
		local input = opponentData['r' .. i]
		local points, specialStatus = nil, ''
		if Logic.isNumeric(input) then
			points = tonumber(input)
		elseif input == '-' then
			specialStatus = 'nc'
		else
			specialStatus = input
		end
		table.insert(rounds, {
			scoreboard = {points = points},
			specialstatus = specialStatus,
		})
	end

	local opponent = Opponent.readOpponentArgs(opponentData)
	opponent = Opponent.resolve(opponent, resolveDate, {syncPlayer = true})

	local aliases
	if opponent.type == Opponent.team then
		aliases = {opponent}
		Array.extendWith(aliases,
			Array.map(Array.parseCommaSeparatedString(opponentData.aliases, ';'), function(alias)
				return Opponent.resolve(Opponent.readOpponentArgs{type = Opponent.team, template = alias}, resolveDate)
			end)
		)
	end

	return {
		rounds = rounds,
		opponent = opponent,
		aliases = aliases,
		startingPoints = opponentData.startingpoints,
		disqualifiedFromRound = StandingsParseWiki.parseDisqualifiedFromRound(opponentData.dq),
		definiteStatuses = StandingsParseWiki.parseDefiniteStatuses(opponentData, numberOfRounds),
		minStatuses = StandingsParseWiki.parseMinStatuses(opponentData, numberOfRounds),
		adjustments = StandingsParseWiki.parseAdjustments(opponentData, numberOfRounds),
	}
end

---Reads the `dq` input of an opponent. `dq=true` means disqualified from the first round,
---`dq=<number>` means disqualified from that round onwards.
---@param input string|number|boolean?
---@return integer?
function StandingsParseWiki.parseDisqualifiedFromRound(input)
	local fromRound = tonumber(input)
	if fromRound then
		return math.floor(fromRound)
	end
	return Logic.readBool(input) and 1 or nil
end

---Reads `r<round><suffix>` inputs, each applying from that round onwards.
---@param opponentData table
---@param numberOfRounds integer
---@param inputs string[] # Suffixes by priority
---@return table<integer, string>?
local function parseRoundStatuses(opponentData, numberOfRounds, inputs)
	local statuses = {}
	for round = 1, numberOfRounds do
		local input = Array.find(inputs, function(suffix)
			return Logic.isNotEmpty(opponentData['r' .. round .. suffix])
		end)
		statuses[round] = input and opponentData['r' .. round .. input] or nil
	end
	return Logic.nilIfEmpty(statuses)
end

---Reads `r<round>status`, with `r<round>bg` as alias.
---@param opponentData table
---@param numberOfRounds integer
---@return table<integer, string>?
function StandingsParseWiki.parseDefiniteStatuses(opponentData, numberOfRounds)
	return parseRoundStatuses(opponentData, numberOfRounds, {'status', 'bg'})
end

---Reads `r<round>minstatus`.
---@param opponentData table
---@param numberOfRounds integer
---@return table<integer, string>?
function StandingsParseWiki.parseMinStatuses(opponentData, numberOfRounds)
	return parseRoundStatuses(opponentData, numberOfRounds, {'minstatus'})
end

---Reads the manual adjustments of an opponent, keyed by the round they apply from.
---`r<round><input>` applies from that round onwards, an unprefixed input from the final round.
---@param opponentData table
---@param numberOfRounds integer
---@return table<integer, StandingsAdjustment>?
function StandingsParseWiki.parseAdjustments(opponentData, numberOfRounds)
	local adjustments = {}
	for round = 1, numberOfRounds do
		local function read(input)
			return tonumber(opponentData['r' .. round .. input])
				or (round == numberOfRounds and tonumber(opponentData[input]) or nil)
		end
		adjustments[round] = Logic.nilIfEmpty(Table.merge(
			{points = read('points'), tiebreaker = read('tiebreaker')},
			Table.mapValues(ADJUSTMENT_RECORDS, function(inputs)
				return Logic.nilIfEmpty(Table.mapValues(inputs, read))
			end)
		))
	end
	return Logic.nilIfEmpty(adjustments)
end

---@param input string
---@return table<integer, string>
function StandingsParseWiki.parseWikiBgs(input)
	local statusParsed = {}
	Array.forEach(Array.parseCommaSeparatedString(input, ','), function (status)
		local placements, color = unpack(Array.parseCommaSeparatedString(status, '='))
		local pStart, pEnd = unpack(Array.parseCommaSeparatedString(placements, '-'))
		local pStartNumber = tonumber(pStart) --[[@as integer]]
		local pEndNumber = tonumber(pEnd) or pStartNumber
		Array.forEach(Array.range(pStartNumber, pEndNumber), function(placement)
			statusParsed[placement] = color
		end)
	end)
	return statusParsed
end

---A score as written in `X-Y` points keys, so `1.50` and `1.5` are the same
---@param score string|number
---@return string
local function formatScore(score)
	local number = tonumber(score) --[[@as number]]
	if number == math.floor(number) then
		return string.format('%d', number)
	end
	return tostring(number)
end

---@param ownScore string|number
---@param otherScore string|number
---@return string
local function makeScoreKey(ownScore, otherScore)
	return formatScore(ownScore) .. '-' .. formatScore(otherScore)
end

---Reads the `points` input of swiss and group standings, e.g. `win=3, draw=1, loss=0, 2-0=4`.
---`win`, `draw` and `loss` are the points of that result and are keyed `w`, `d` and `l`.
---With overtime, `otwin` and `otloss` are the points of an overtime result and are keyed `otw` and `otl`.
---`walkoverloss` is the points of a loss by forfeit (FF) or disqualification (DQ), keyed `wol`, a loss if unset.
---`X-Y` is the fixed amount of points for an opponent scoring X against Y, replacing the points of its result.
---Scores may have decimals, e.g. `1.5-0.5`.
---@param input string?
---@param overtime boolean?
---@param tableType 'swiss'|'group'|nil # Picks the default points, swiss if unset
---@return table<string, number>
function StandingsParseWiki.parsePoints(input, overtime, tableType)
	local points = Table.copy(overtime and DEFAULT_OVERTIME_POINTS or DEFAULT_POINTS[tableType or 'swiss'])
	local entries = Array.filter(Array.parseCommaSeparatedString(input), Logic.isNotEmpty)
	Array.forEach(entries, function(entry)
		local key, value = unpack(Array.parseCommaSeparatedString(entry, '='))
		local ownScore, otherScore = (key or ''):match('^(%d+%.?%d*)%-(%d+%.?%d*)$')
		local pointsKey = RESULT_POINTS_KEYS[key] or (ownScore and makeScoreKey(ownScore, otherScore))
		assert(pointsKey, 'Invalid points input: unknown key "' .. tostring(key) .. '" in "' .. entry .. '"')
		assert(overtime or not OVERTIME_POINTS_KEYS[pointsKey],
			'Invalid points input: "' .. entry .. '" requires overtime to be enabled')
		points[pointsKey] = assert(tonumber(value), 'Invalid points input: "' .. entry .. '" is not a number')
	end)
	return points
end

local MAX_FORMAT_RESULTS = 10

---@type table<string, table>
local FORMAT_SHORTHANDS = {
	gsl = {'swiss', adv = 2},
	swiss = {'swiss'},
	srr = {'roundrobin', cycles = 1},
	drr = {'roundrobin', cycles = 2},
}

---A positive integer up to `max`, or `default` without input
---@param data table
---@param key string
---@param input string
---@param default integer?
---@param max integer?
---@return integer
local function readFormatCount(data, key, input, default, max)
	if default and Logic.isEmpty(data[key]) then
		return default
	end
	local value = MathUtil.toInteger(data[key])
	assert(value and value > 0 and value <= (max or math.huge), 'Invalid format input: "' .. input .. '" needs '
		.. key .. ' as ' .. (max and ('an integer from 1 to ' .. max) or 'a positive integer'))
	return value
end

---@type table<string, fun(data: table, input: string): StandingsFormat>
local FORMAT_PARSERS = {
	swiss = function(data, input)
		local winsToAdvance = readFormatCount(data, 'adv', input, nil, MAX_FORMAT_RESULTS)
		local lossesToEliminate = readFormatCount(data, 'elim', input, winsToAdvance, MAX_FORMAT_RESULTS)
		return {type = 'swiss', winsToAdvance = winsToAdvance, lossesToEliminate = lossesToEliminate}
	end,
	roundrobin = function(data, input)
		return {type = 'roundrobin', cycles = readFormatCount(data, 'cycles', input, 1)}
	end,
	classicswiss = function(data, input)
		return {type = 'classicswiss', rounds = readFormatCount(data, 'rounds', input)}
	end,
}

---@param input string
---@return table?
local function parseFormatShorthand(input)
	local adv = input:match('^swiss(%d+)$')
	return FORMAT_SHORTHANDS[input] or (adv and {'swiss', adv = adv}) or nil
end

---Reads `format`: `gsl`, `swiss<N>`, `srr`, `drr`, or `{{Json|<type>|...}}` with type `swiss` (`adv`, `elim`
---defaulting to `adv`), `roundrobin` (`cycles`, defaulting to 1) or `classicswiss` (`rounds`).
---@param args table
---@param tableType StandingsTableTypes
---@return StandingsFormat?
function StandingsParseWiki.parseFormat(args, tableType)
	local input = args.format
	if Logic.isEmpty(input) then
		return nil
	end
	local data = Json.parseIfTable(input) or parseFormatShorthand(input)
	assert(data, 'Invalid format input: unknown format "' .. input .. '"')
	assert(tableType ~= 'ffa', 'Invalid format input: ffa standings do not support a format')
	local formatType = data[1] or data['1']
	local parseFormatData = FORMAT_PARSERS[formatType]
	assert(parseFormatData, 'Invalid format input: unknown format type "' .. tostring(formatType) .. '"')
	return parseFormatData(data, input)
end

---The score of the opponent in the format of the `X-Y` points input, nil if the match has no (proper) score.
---@param match MatchGroupUtilMatch
---@param opponent standardOpponent
---@return string?
local function getScoreKey(match, opponent)
	local opponents = match.opponents
	if #opponents ~= 2 then
		return nil
	end
	local hasScores = Array.all(opponents, function(matchOpponent)
		return matchOpponent.status == 'S' and Logic.isNumeric(matchOpponent.score)
	end)
	if not hasScores then
		return nil
	end
	local other = opponents[1] == opponent and opponents[2] or opponents[1]
	return makeScoreKey(opponent.score, other.score)
end

---@param tabletype StandingsTableTypes
---@param args table
---@param overtime boolean? # Overtime results get their own points, by default win 3, overtime win 2,
---overtime loss 1, loss 0
---@return fun(opponent: standardOpponent, match: MatchGroupUtilMatch): number|nil
function StandingsParseWiki.makeScoringFunction(tabletype, args, overtime)
	if tabletype == 'ffa' then
		if not args['p1'] then
			return function(opponent)
				if opponent.status == 'S' then
					return tonumber(opponent.score)
				end
				return nil
			end
		end
		return function(opponent)
			local scoreFromPlacement = tonumber(args['p' .. opponent.placement])
			return scoreFromPlacement or 0
		end
	elseif tabletype == 'swiss' or tabletype == 'group' then
		---@cast tabletype 'swiss'|'group'
		local points = StandingsParseWiki.parsePoints(args.points, overtime, tabletype)
		return function(opponent, match)
			if not match.finished then
				return nil
			end
			local result = TiebreakerScope.matchResult(match, opponent)
			if result == 'l' and points.wol and WALKOVER_LOSS_STATUSES[opponent.status] then
				return points.wol
			end
			-- Overtime takes priority over the score, as overtime is only supported for Bo1 matches,
			-- where the score of an overtime match does not differ from a regulation one
			if overtime and result ~= 'd' and StandingsOvertime.isOvertimeMatch(match) then
				return points['ot' .. result]
			end
			return points[getScoreKey(match, opponent)] or points[result]
		end
	end
	error('Unknown table type')
end

---@param args table
---@param tableType StandingsTableTypes
---@return StandingsTiebreaker[]
function StandingsParseWiki.parseTiebreakers(args, tableType)
	local tiebreakerInput = Json.parseIfString(args.tiebreakers) or {}
	local tiebreakers = Array.map(tiebreakerInput, TiebreakerFactory.validateAndNormalizeInput)
	if #tiebreakers == 0 then
		if tableType == 'ffa' or tableType == 'group' then
			tiebreakers = {
				TiebreakerFactory.validateAndNormalizeInput('points'),
			}
		elseif tableType == 'swiss' then
			tiebreakers = {
				TiebreakerFactory.validateAndNormalizeInput('matchscore'),
			}
		end
	end
	if tableType == 'ffa' then
		Array.forEach(tiebreakers, function(tiebreaker)
			assert(
				TiebreakerFactory.parseId(tiebreaker) == 'full',
				'Tiebreaker "' .. tiebreaker .. '" is not supported, only full tiebreakers are supported in ffa standings'
			)
		end)
	end
	table.insert(tiebreakers, 1, TiebreakerFactory.validateAndNormalizeInput('disqualified'))
	table.insert(tiebreakers, TiebreakerFactory.validateAndNormalizeInput('manual'))
	return tiebreakers
end

---Reads which levels draws are explicitly enabled/disabled for. Unset (nil) means auto-detect from the data.
---@param args table
---@return {match: boolean?}
function StandingsParseWiki.parseDrawConfig(args)
	return {
		match = Logic.readBoolOrNil(args.matchdraws),
	}
end

---@param args table
---@param key string
---@return integer?
local function readNonNegativeInteger(args, key)
	local input = args[key]
	if Logic.isEmpty(input) then
		return nil
	end
	local value = tonumber(input)
	assert(
		value and value >= 0 and value == math.floor(value),
		'Invalid ' .. key .. ' input: "' .. input .. '" is not a non-negative integer'
	)
	return value
end

---Reads the `walkovergames` input, the number of games a walkover (FF, DQ, L) counts as in the game tiebreakers.
---The winner of the walkover is credited with that many game wins, the loser with that many game losses.
---Unset means walkovers do not count towards the games.
---@param args table
---@return integer?
function StandingsParseWiki.parseWalkoverGames(args)
	return readNonNegativeInteger(args, 'walkovergames')
end

---Reads the `walkoverrounds` input, the number of rounds a walkover (FF, DQ, L) of a map counts as in the round
---tiebreakers. Unset means walkovers do not count towards the rounds.
---@param args table
---@return integer?
function StandingsParseWiki.parseWalkoverRounds(args)
	return readNonNegativeInteger(args, 'walkoverrounds')
end

local DQ_HANDLINGS = {exclude = 'exclude', forfeit = 'forfeit', ff = 'forfeit'}

---Reads `dqhandling`, whether the matches of disqualified opponents are left out or lost from their dq round on
---@param args table
---@param tableType StandingsTableTypes
---@return StandingsDqHandling?
function StandingsParseWiki.parseDqHandling(args, tableType)
	local input = args.dqhandling
	if Logic.isEmpty(input) then
		return nil
	end
	local handling = DQ_HANDLINGS[input]
	assert(handling, 'Invalid dqhandling input: "' .. input .. '", expected "exclude", "forfeit" or "ff"')
	assert(handling ~= 'forfeit' or tableType ~= 'ffa', 'Invalid dqhandling input: ffa standings cannot forfeit')
	return handling
end

---Reads the `width` input in px, e.g. `600` or `600px`, the same as the width of a matchlist.
---@param args table
---@return number?
function StandingsParseWiki.parseWidth(args)
	return tonumber((string.gsub(args.width or '', 'px', '')))
end

---Reads the `collapseafter` input, the number of rows shown before the rest collapses.
---@param args table
---@return integer?
function StandingsParseWiki.parseCollapseAfter(args)
	local collapseAfter = readNonNegativeInteger(args, 'collapseafter')
	assert(collapseAfter ~= 0, 'Invalid collapseafter input: "0" is not a positive integer')
	return collapseAfter
end

---Reads the `regulationrounds` input, the number of rounds a game has in regulation. More rounds is overtime.
---Unset means the regulation rounds of the wiki config.
---@param args table
---@return integer?
function StandingsParseWiki.parseRegulationRounds(args)
	local regulationRounds = readNonNegativeInteger(args, 'regulationrounds')
	assert(regulationRounds ~= 0, 'Invalid regulationrounds input: "0" is not a positive integer')
	return regulationRounds
end

---Reads whether overtime is tracked separately from regulation.
---Requires regulation rounds, from the `regulationrounds` input or the wiki config,
---unless `overtimeflag` is set, where matches are overtime by their `overtime` flag only.
---@param args table
---@return boolean
function StandingsParseWiki.parseOvertime(args)
	local overtime = Logic.readBool(args.overtime)
	if overtime and not Logic.readBool(args.overtimeflag)
		and not StandingsOvertime.regulationRounds(StandingsParseWiki.parseRegulationRounds(args)) then
		error('Overtime standings require `regulationrounds` or '
			.. '`Info.config.standings.overtime.regulationRounds` to be configured, '
			.. 'or `overtimeflag=true` to use the `overtime` flag of the matches')
	end
	return overtime
end

---@param args table
---@param opponents StandingTableOpponentData[]
---@return table?
function StandingsParseWiki.parsePlaceMapping(args, opponents)
	local input = args.placements
	if not input then
		return
	end

	local function placementMappingError(msg)
		error('Invalid placement mapping: "' .. (input or 'nil') .. '" ' .. msg)
	end

	local mapping = {}
	Array.forEach(Array.parseCommaSeparatedString(input, ';'), function (place)
		local places = Array.parseCommaSeparatedString(place, '-')
		local startPlace = tonumber(places[1])
		local placeEnd = tonumber(places[#places])

		if (not startPlace) or (not placeEnd) or (placeEnd < startPlace) or #places > 2 then
			return placementMappingError('Invalid placement range: ' .. place)
		end

		Array.forEach(Array.range(startPlace, placeEnd), function(placeIndex)
			if mapping[placeIndex] then
				return placementMappingError('Duplicate placement mapping: ' .. placeIndex)
			end

			mapping[placeIndex] = startPlace
		end)
	end)

	local numberOfOpponents = #opponents

	if Table.size(mapping) > numberOfOpponents then
		placementMappingError('More placements than opponents: ' .. Table.size(mapping) .. ' > ' .. numberOfOpponents)
	end

	Array.forEach(Array.range(1, numberOfOpponents), function(placeIndex)
		if not mapping[placeIndex] then
			placementMappingError('Missing placement mapping for placement: ' .. placeIndex)
		end
	end)

	return mapping
end

return StandingsParseWiki
