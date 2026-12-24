---
-- @Liquipedia
-- page=Module:HiddenDataBox
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Class = Lua.import('Module:Class')
local Logic = Lua.import('Module:Logic')
local Game = Lua.import('Module:Game')
local I18n = Lua.import('Module:I18n')
local Info = Lua.import('Module:Info', {loadData = true})
local MatchTicker = Lua.import('Module:MatchTicker/Controller')
local Namespace = Lua.import('Module:Namespace')
local ReferenceCleaner = Lua.import('Module:ReferenceCleaner')
local String = Lua.import('Module:StringUtils')
local Table = Lua.import('Module:Table')
local TextSanitizer = Lua.import('Module:TextSanitizer')
local Tier = Lua.import('Module:Tier/Custom')
local TournamentService = Lua.import('Module:Tournament')
local Variables = Lua.import('Module:Variables')

local Html = Lua.import('Module:Widget/Html')
local Fragment = Html.Fragment
local WarningBoxGroup = Lua.import('Module:Widget/WarningBox/Group')
local WidgetUtil = Lua.import('Module:Widget/Util')

local HiddenDataBox = {}
local DEFAULT_TIER_TYPE = 'general'

local Opponent = Lua.import('Module:Opponent/Custom')

---Entry point
---@param args table?
---@return VNode
function HiddenDataBox.run(args)
	args = args or {}
	local doQuery = not Logic.readBool(args.noQuery)

	local warnings
	args.liquipediatier, args.liquipediatiertype, warnings
		= HiddenDataBox.validateTier(args.liquipediatier, args.liquipediatiertype)

	local parent = args.parent or args.tournament or tostring(mw.title.getCurrentTitle().basePageTitle)
	parent = parent:gsub(' ', '_')

	local queryResult = {}
	if doQuery then
		queryResult = mw.ext.LiquipediaDB.lpdb('tournament', {
			conditions = '[[pagename::' .. parent .. ']]',
			limit = 1,
		})[1] or {}

		if Table.isEmpty(queryResult) and Namespace.isMain() then
			mw.ext.TeamLiquidIntegration.add_category('Pages with invalid parent')
			table.insert(warnings, I18n.translate('hiddendatabox-invalid-parent-warning', {parent = parent}))
		else
			local date = HiddenDataBox.cleanDate(args.date, args.sdate) or queryResult.startdate or
				Variables.varDefault('tournament_startdate') or HiddenDataBox.cleanDate(args.edate) or
				queryResult.enddate or Variables.varDefault('tournament_enddate')

			Array.forEach(HiddenDataBox._fetchPlacements(parent), function(placement)
				HiddenDataBox._setWikiVariablesFromPlacement(placement, date)
			end)
		end
	end

	-- tournamentFromRecord needs a record with at least a pagename
	local tournament = Logic.isNotEmpty(queryResult) and TournamentService.tournamentFromRecord(queryResult) or {}

	tournament.fullName = HiddenDataBox._resolve(
		'tournament_name',
		TextSanitizer.stripHTML(args.name),
		tournament.fullName
	)
	tournament.shortName = HiddenDataBox._resolve(
		'tournament_shortname',
		TextSanitizer.stripHTML(args.shortname),
		tournament.shortName
	)
	tournament.tickerName = HiddenDataBox._resolve(
		'tournament_tickername',
		TextSanitizer.stripHTML(args.tickername),
		tournament.tickerName
	)
	tournament.pageName = HiddenDataBox._resolve('tournament_parent', parent)
	tournament.series = HiddenDataBox._resolve('tournament_series', args.series, tournament.series)
	tournament.icon = HiddenDataBox._resolve('tournament_icon', args.icon, tournament.icon)
	tournament.iconDark = HiddenDataBox._resolve(
		'tournament_icondark',
		args.icondark or args.icondarkmode,
		tournament.iconDark
	)
	tournament.liquipediaTier = HiddenDataBox._resolve(
		'tournament_liquipediatier',
		args.liquipediatier,
		tournament.liquipediaTier
	)
	tournament.liquipediaTierType = HiddenDataBox._resolve(
		'tournament_liquipediatiertype',
		args.liquipediatiertype,
		tournament.liquipediaTierType
	)
	tournament.publisherTier = HiddenDataBox._resolve(
		'tournament_publishertier',
		Logic.readBool(args.highlighted) and 'true' or args.publishertier,
		tournament.publisherTier
	)
	tournament.type = HiddenDataBox._resolve('tournament_type', args.type, tournament.type)
	tournament.mode = HiddenDataBox._resolve('tournament_mode', args.mode, tournament.mode)
	tournament.game = HiddenDataBox._resolve(
		'tournament_game',
		Game.toIdentifier{game = args.game, useDefault = false},
		tournament.game
	)

	TournamentService.setContextFromTournament(tournament)

	HiddenDataBox.checkAndAssign('tournament_status', args.status, tournament.status)
	HiddenDataBox.checkAndAssign('tournament_parentname', args.parentname, queryResult.name)

	local startDate = HiddenDataBox.cleanDate(args.sdate, args.date)
	local endDate = HiddenDataBox.cleanDate(args.edate, args.date)
	HiddenDataBox.checkAndAssign('tournament_startdate', startDate, queryResult.startdate)
	HiddenDataBox.checkAndAssign('tournament_enddate', endDate, queryResult.enddate)

	queryResult.extradata = queryResult.extradata or {}
	HiddenDataBox.addCustomVariables(args, queryResult)

	return Fragment{children = WidgetUtil.collect(
		HiddenDataBox._matchTicker(Logic.readBool(args.suppressMatchTicker)),
		WarningBoxGroup{data = warnings}
	)}
end

---Cleans date input
---@param primaryDate string?
---@param secondaryDate string?
---@return string?
function HiddenDataBox.cleanDate(primaryDate, secondaryDate)
	return String.nilIfEmpty(ReferenceCleaner.clean{input = primaryDate}) or
		String.nilIfEmpty(ReferenceCleaner.clean{input = secondaryDate})
end

---Assigns the wiki Variables according to given input, wiki variable and queryResults
---@param variableName string
---@param valueFromArgs string|number|nil
---@param valueFromQuery string|number|nil
function HiddenDataBox.checkAndAssign(variableName, valueFromArgs, valueFromQuery)
	Variables.varDefine(variableName, HiddenDataBox._resolve(variableName, valueFromArgs, valueFromQuery))
end

---Resolves the value for a wiki variable: input from args takes precedence,
---then the current value of the wiki variable, then the query result
---@package
---@generic T
---@param variableName string
---@param valueFromArgs T?
---@param valueFromQuery T?
---@return T|string
function HiddenDataBox._resolve(variableName, valueFromArgs, valueFromQuery)
	if Logic.isNotEmpty(valueFromArgs) then
		return valueFromArgs
	end
	return Logic.emptyOr(Variables.varDefault(variableName), valueFromQuery) or ''
end

---Fetches participant information from the parent page
---@param parent string
---@return placement[]
function HiddenDataBox._fetchPlacements(parent)
	local placements = mw.ext.LiquipediaDB.lpdb('placement', {
		conditions = '[[pagename::' .. parent .. ']] AND [[opponenttype::!' .. Opponent.literal .. ']]',
		limit = 1000,
		query = 'opponentplayers, opponentname, opponenttype, extradata',
	})

	return Array.filter(placements, function(placement)
		return String.isNotEmpty(placement.opponentname) and placement.opponentname:lower() ~= 'tbd'
	end)
end

-- overridable so that wikis can add custom vars
---@param args table
---@param queryResult tournament
function HiddenDataBox.addCustomVariables(args, queryResult)
end

---@param placement placement
---@param date string
function HiddenDataBox._setWikiVariablesFromPlacement(placement, date)
	if Opponent.typeIsParty(placement.opponenttype) then
		local opponent = Opponent.fromLpdbStruct(placement)
		-- set `'noteam'` as fallback team so that the sync doesn't try to query in `PlayerExt.syncTeam`
		Array.forEach(opponent.players, function(player)
			player.team = player.team or 'noteam'
		end)
		---Opponent.resolve with syncPlayer enabled sets wiki variables as needed
		Opponent.resolve(opponent, date, {syncPlayer = true})
		return
	end

	-- TODO: Share functionality with TeamParticipants module
	local aliases = (placement.extradata or {}).opponentaliases or {}

	Table.iter.forEachPair(placement.opponentplayers or {}, function(key, value)
		Array.forEach(aliases, function(alias)
			Variables.varDefine(alias .. '_' .. key, value)
			Variables.varDefine(alias:gsub(' ', '_') .. '_' .. key, value)
		end)
	end)
end

---Validates the provided tier, tierType pair
---@param tier string|number|nil
---@param tierType string?
---@return string?, string?, string[]
function HiddenDataBox.validateTier(tier, tierType)
	local warnings = {}

	if not tier and not tierType then
		return nil, nil, warnings
	end

	local tierValue, tierTypeValue = Tier.toValue(tier, tierType)

	if tier and not tierValue then
		mw.ext.TeamLiquidIntegration.add_category('Pages with invalid Tier')
		table.insert(
			warnings,
			I18n.translate('hiddendatabox-invalid-tier-warning', {tierString = tier, tierMode = 'Tier'})
		)
	end

	if tierType and tierType:lower() ~= DEFAULT_TIER_TYPE and not tierTypeValue then
		mw.ext.TeamLiquidIntegration.add_category('Pages with invalid Tiertype')
		table.insert(
			warnings,
			I18n.translate('hiddendatabox-invalid-tier-warning', {tierString = tierType, tierMode = 'Tiertype'})
		)
	end

	return tierValue, tierTypeValue, warnings
end

---@param suppressMatchTicker boolean
---@return Renderable?
function HiddenDataBox._matchTicker(suppressMatchTicker)
	if suppressMatchTicker or Info.config.match2.status == 0 then
		return nil
	end

	return Logic.tryCatch(
		function()
			return MatchTicker.makeMatchTicker{
				tournament = mw.title.getCurrentTitle().prefixedText,
				limit = 5,
				upcoming = true,
				ongoing = true,
				hideTournament = true,
				entityStyle = true,
			}
		end,
		function()
			return nil
		end
	)
end

return Class.export(HiddenDataBox, {exports = {'run'}})
