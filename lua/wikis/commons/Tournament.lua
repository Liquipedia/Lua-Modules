---
-- @Liquipedia
-- page=Module:Tournament
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local DateExt = Lua.import('Module:Date/Ext')
local FnUtil = Lua.import('Module:FnUtil')
local HighlightConditions = Lua.import('Module:HighlightConditions')
local Lpdb = Lua.import('Module:Lpdb')
local Logic = Lua.import('Module:Logic')
local Page = Lua.import('Module:Page')
local Table = Lua.import('Module:Table')
local Tier = Lua.import('Module:Tier/Custom')
local Variables = Lua.import('Module:Variables')

local Tournament = {}

---@enum TournamentPhase
local TOURNAMENT_PHASE = {
	UPCOMING = 'UPCOMING',
	ONGOING = 'ONGOING',
	FINISHED = 'FINISHED',
}

---@class StandardTournamentPartial
---@field displayName string
---@field tickerName string?
---@field shortName string?
---@field fullName string
---@field pageName string
---@field icon string?
---@field iconDark string?
---@field series string?
---@field liquipediaTier string?
---@field liquipediaTierType string?
---@field game string?
---@field publisherTier string|boolean?
---@field type string?
---@field mode string?

---@class StandardTournament: StandardTournamentPartial
---@field startDate {year: integer, month: integer?, day: integer?, timestamp: integer?}?
---@field endDate {year: integer, month: integer?, day: integer?, timestamp: integer?}?
---@field locations table
---@field region string?
---@field type string
---@field featured boolean
---@field status string?
---@field phase TournamentPhase
---@field tierOptions table
---@field prizepool number
---@field participantsNumber number
---@field extradata table
---@field organizers table
---@field isHighlighted fun(self: StandardTournament, options?: table): boolean

---@param conditions string|AbstractConditionNode?
---@param filterTournament? fun(tournament: StandardTournament): boolean
---@param queryProps LpdbQueryParameters?
---@return StandardTournament[]
function Tournament.getAllTournaments(conditions, filterTournament, queryProps)
	local tournaments = {}
	local limit = queryProps and Table.extract(queryProps, 'limit') or nil
	Lpdb.executeMassQuery(
		'tournament',
		Table.merge({
			conditions = conditions and tostring(conditions),
			order = 'sortdate desc',
			limit = 1000,
		}, queryProps),
		function(record)
			local tournament = Tournament.tournamentFromRecord(record)
			if not filterTournament or filterTournament(tournament) then
				table.insert(tournaments, tournament)
			end
		end,
		limit
	)
	return tournaments
end

---@param pagename string
---@return StandardTournament?
function Tournament.getTournament(pagename)
	local record = mw.ext.LiquipediaDB.lpdb('tournament', {
		conditions = '[[pagename::' .. Page.pageifyLink(pagename) .. ']]',
		limit = 1,
	})[1]
	if not record then
		return nil
	end
	return Tournament.tournamentFromRecord(record)
end

local TournamentMT = {
	__index = function(tournament, property)
		if property == 'featured' then
			tournament[property] = Tournament.isFeatured(tournament)
		elseif property == 'phase' then
			tournament[property] = Tournament.calculatePhase(tournament)
		elseif property == 'isHighlighted' then
			return HighlightConditions.tournament
		end
		return rawget(tournament, property)
	end
}

---@return StandardTournamentPartial
Tournament.partialTournamentFromContext = FnUtil.memoize(function ()
	local fullName = Variables.varDefault('tournament_name')
	local parent = Variables.varDefault('tournament_parent')
	local tickerName = Variables.varDefault('tournament_tickername')

	return {
		displayName = Logic.emptyOr(tickerName, fullName) or (parent or ''):gsub('_', ' '),
		tickerName = tickerName,
		shortName = Variables.varDefault('tournament_shortname'),
		fullName = fullName,
		pageName = parent,
		liquipediaTier = Variables.varDefault('tournament_liquipediatier'),
		liquipediaTierType = Variables.varDefault('tournament_liquipediatiertype'),
		icon = Variables.varDefault('tournament_icon'),
		iconDark = Variables.varDefault('tournament_icondark'),
		series = Variables.varDefault('tournament_series'),
		game = Variables.varDefault('tournament_game'),
		publisherTier = Variables.varDefault('tournament_publishertier'),
		type = Variables.varDefault('tournament_type'),
		mode = Variables.varDefault('tournament_mode'),
	}
end)

---@param tournament StandardTournamentPartial
function Tournament.setContextFromTournament(tournament)
	Variables.varDefine('tournament_name', tournament.fullName)
	Variables.varDefine('tournament_shortname', tournament.shortName)
	Variables.varDefine('tournament_tickername', tournament.tickerName)
	Variables.varDefine('tournament_series', tournament.series)

	Variables.varDefine('tournament_icon', tournament.icon)
	Variables.varDefine('tournament_icondark', tournament.iconDark)

	Variables.varDefine('tournament_liquipediatier', tournament.liquipediaTier)
	Variables.varDefine('tournament_liquipediatiertype', tournament.liquipediaTierType)
	Variables.varDefine('tournament_publishertier', tostring(tournament.publisherTier or ''))

	Variables.varDefine('tournament_type', tournament.type)
	Variables.varDefine('tournament_mode', tournament.mode)

	Variables.varDefine('tournament_game', tournament.game)

	Variables.varDefine('tournament_parent', tournament.pageName)
end

---@param match MatchGroupUtilMatch
---@return StandardTournamentPartial
function Tournament.partialTournamentFromMatch(match)
	---@type StandardTournamentPartial
	return {
		displayName = Logic.emptyOr(match.tickername, match.tournament) or (match.parent or ''):gsub('_', ' '),
		tickerName = match.tickername,
		shortName = match.shortname,
		fullName = match.tournament,
		pageName = match.parent,
		liquipediaTier = match.liquipediatier,
		liquipediaTierType = match.liquipediatiertype,
		icon = match.icon,
		iconDark = match.iconDark,
		series = match.series,
		game = match.game,
		publisherTier = match.publisherTier,
		type = match.type,
		mode = match.mode,
	}
end

---@param record tournament
---@return StandardTournament
function Tournament.tournamentFromRecord(record)
	local extradata = record.extradata or {}
	local startDate = DateExt.parseDateRecord(Logic.nilOr(extradata.startdatetext, record.startdate))
	local endDate = DateExt.parseDateRecord(Logic.nilOr(extradata.enddatetext, record.sortdate, record.enddate))
	local tier, tierType, tierOptions = Tier.parseFromQueryData(record)

	local tournament = {
		displayName = Logic.emptyOr(record.tickername, record.name) or record.pagename:gsub('_', ' '),
		tickerName = Logic.nilIfEmpty(record.tickername),
		shortName = Logic.nilIfEmpty(record.shortname),
		fullName = record.name,
		pageName = record.pagename,
		startDate = startDate,
		endDate = endDate,
		liquipediaTier = tier,
		liquipediaTierType = tierType,
		publisherTier = record.publishertier,
		locations = record.locations,
		region = (record.locations or {}).region1,
		type = record.type,
		mode = record.mode,
		status = record.status,
		icon = record.icon,
		iconDark = record.icondark,
		series = record.series,
		game = record.game,
		tierOptions = tierOptions,
		prizepool = record.prizepool,
		participantsNumber = record.participantsnumber,
		organizers = record.organizers,
		extradata = extradata,
	}

	-- Some properties are derived from other properties and we can calculate them when accessed.
	setmetatable(tournament, TournamentMT)

	return tournament
end

---@param tournament StandardTournament
---@return TournamentPhase
function Tournament.calculatePhase(tournament)
	if tournament.status == 'finished' then
		return TOURNAMENT_PHASE.FINISHED
	end
	if not tournament.startDate then
		return TOURNAMENT_PHASE.UPCOMING
	end
	if DateExt.getCurrentTimestamp() < tournament.startDate.timestamp then
		return TOURNAMENT_PHASE.UPCOMING
	end
	if not tournament.endDate then
		return TOURNAMENT_PHASE.ONGOING
	end
	if DateExt.getCurrentTimestamp() < (tournament.endDate.timestamp + DateExt.daysToSeconds(1)) then
		return TOURNAMENT_PHASE.ONGOING
	end
	return TOURNAMENT_PHASE.FINISHED
end

--- Determines if a tournament is featured.
---@param record StandardTournament
---@return boolean
function Tournament.isFeatured(record)
	local curatedData = Lua.requireIfExists('Module:TournamentsList/CuratedData', {loadData = true})
	if not curatedData then
		return false
	end

	local pagename = record.pageName
	if Table.includes(curatedData.exclude, pagename) then
		return false
	end
	if Table.includes(curatedData.include, pagename) then
		return true
	end
	if Table.includes({1, 2}, Tier.toIdentifier(record.liquipediaTier)) then
		return true
	end

	if Logic.isEmpty(record.liquipediaTierType) then
		return false
	end

	local function parentData(page, maxDepth)
		if maxDepth == 0 then
			return nil
		end

		local parentPage = table.concat(Array.sub(mw.text.split(page, '/'), 1, -2), '/')
		if Logic.isEmpty(parentPage) then
			return nil
		-- Avoid infinite loops
		elseif page == Page.pageifyLink(parentPage) then
			return nil
		end

		return Tournament.getTournament(parentPage) or parentData(parentPage, maxDepth - 1)
	end
	local parentTournament = parentData(pagename, 2)

	if not parentTournament then
		return false
	end

	return parentTournament.featured
end

return Tournament
