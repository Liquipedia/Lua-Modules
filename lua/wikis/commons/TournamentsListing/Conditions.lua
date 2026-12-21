---
-- @Liquipedia
-- page=Module:TournamentsListing/Conditions
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local DateExt = Lua.import('Module:Date/Ext')
local Flags = Lua.import('Module:Flags')
local Game = Lua.import('Module:Game')
local Logic = Lua.import('Module:Logic')
local Table = Lua.import('Module:Table')
local Tier = Lua.import('Module:Tier/Utils')

local Condition = Lua.import('Module:Condition')
local ConditionTree = Condition.Tree
local ConditionNode = Condition.Node
local Comparator = Condition.Comparator
local BooleanOperator = Condition.BooleanOperator
local ColumnName = Condition.ColumnName

local NON_TIER_TYPE_INPUT = 'none'

local TournamentsListingConditions = {}

---@param args table
---@return ConditionTree
function TournamentsListingConditions.base(args)
	local startDate = args.startdate or args.sdate
	local endDate = args.enddate or args.edate

	local conditions = ConditionTree(BooleanOperator.all)
		:add{ConditionNode(ColumnName('startdate'), Comparator.neq, DateExt.defaultDate)}

	if args.year then
		local yearConditions = ConditionTree(BooleanOperator.any)
			yearConditions:add{ConditionNode(ColumnName('enddate_year'), Comparator.eq, args.year)}
			yearConditions:add{
				ConditionTree(BooleanOperator.all)
					:add{ConditionNode(ColumnName('enddate_year'), Comparator.eq, DateExt.defaultYear)}
					:add{ConditionNode(ColumnName('startdate_year'), Comparator.eq, args.year)}
			}
		conditions:add{yearConditions}
	else
		if startDate then
			conditions:add(ConditionNode(ColumnName('startdate'), Comparator.ge, startDate))
		end
		if endDate then
			conditions:add(ConditionNode(ColumnName('startdate'), Comparator.le, endDate))
		end
	end

	if Logic.readBool(args.recent) then
		conditions:add{ConditionNode(ColumnName('enddate'), Comparator.lt, os.date('%Y-%m-%d'))}
	end

	if args.prizepool then
		conditions:add{ConditionNode(ColumnName('prizepool'), Comparator.gt, tonumber(args.prizepool))}
	end

	if args.mode then
		conditions:add{ConditionNode(ColumnName('mode'), Comparator.eq, args.mode)}
	end

	if Logic.isNotEmpty(args.game) then
		local game = assert(Game.toIdentifier{game = args.game, useDefault = false},
			'Invalid game input "' .. args.game .. '"')
		conditions:add(ConditionNode(ColumnName('game'), Comparator.eq, game))
	end

	if args.series1 or args.series then
		local seriesConditions = ConditionTree(BooleanOperator.any)
		for _, series in Table.iter.pairsByPrefix(args, 'series', {requireIndex = false}) do
			seriesConditions:add{
				ConditionNode(ColumnName('series'), Comparator.eq, series),
				ConditionNode(ColumnName('extradata_series2'), Comparator.eq, series)
			}
		end
		conditions:add{seriesConditions}
	end

	if args.location then
		local locationConditions = ConditionTree(BooleanOperator.any)
		locationConditions:add{ConditionNode(ColumnName('location'), Comparator.eq, args.location)}
		if args.location2 then
			locationConditions:add{ConditionNode(ColumnName('location'), Comparator.eq, args.location2)}
		end
		conditions:add{locationConditions}
	end

	if args.type then
		conditions:add{ConditionNode(ColumnName('type'), Comparator.eq, args.type)}
	end

	if args.shortnames then
		conditions:add{ConditionNode(ColumnName('shortname'), Comparator.neq, '')}
	end

	TournamentsListingConditions._addConditionsFromCsv(conditions, {
		input = args.organizer,
		lpdbKey = 'organizers_organizer',
		maxNumber = 3,
	})

	TournamentsListingConditions._addConditionsFromCsv(conditions, {
		input = args.region,
		lpdbKey = 'locations_region',
		maxNumber = 2,
	})

	TournamentsListingConditions._addConditionsFromCsv(conditions, {
		input = args.country,
		lpdbKey = 'locations_country',
		maxNumber = tonumber(args.numberOfCountries) or 2,
		normalize = function(flag) return Flags.CountryCode{flag = flag} end,
	})

	TournamentsListingConditions._addConditionsFromCsv(conditions, {
		input = args.city,
		lpdbKey = 'locations_city',
		maxNumber = tonumber(args.numberOfCities) or 2,
	})

	args.tier1 = args.tier1 or args.tier or '!'
	local tierConditions = ConditionTree(BooleanOperator.any)
	for _, tier in Table.iter.pairsByPrefix(args, 'tier') do
		tierConditions:add{ConditionNode(ColumnName('liquipediatier'), Comparator.eq, tier)}
	end
	conditions:add{tierConditions}

	args.tiertype1 = args.tiertype1 or args.tiertype
	if args.tiertype1 then
		local tierTypeConditions = ConditionTree(BooleanOperator.any)
		for _, tier in Table.iter.pairsByPrefix(args, 'tiertype') do
			tierTypeConditions:add{
				ConditionNode(ColumnName('liquipediatiertype'), Comparator.eq, tier == NON_TIER_TYPE_INPUT and '' or tier)
			}
		end
		conditions:add{tierTypeConditions}
	end
	args.excludeTiertype1 = args.excludeTiertype1 or args.excludeTiertype
	if args.excludeTiertype1 then
		local excludeTiertypeConditions = ConditionTree(BooleanOperator.all)
		for _, tier in Table.iter.pairsByPrefix(args, 'excludeTiertype') do
			excludeTiertypeConditions:add{
				ConditionNode(ColumnName('liquipediatiertype'), Comparator.neq, tier == NON_TIER_TYPE_INPUT and '' or tier)
			}
		end
		conditions:add{excludeTiertypeConditions}
	end

	return conditions
end

---@param tournamentData StandardTournament
---@param config table
---@return string
function TournamentsListingConditions.placeConditions(tournamentData, config)
	local tier, tierType = Tier.toValue(tournamentData.liquipediaTier, tournamentData.liquipediaTierType)
	local conditions = ConditionTree(BooleanOperator.all)
		:add{
			-- Condition on tier/tiertype is here to exclude on-page showmatch prizepools used on some wikis
			ConditionNode(ColumnName('liquipediatier'), Comparator.eq, tier),
			-- R6 used to store tiertype 'General' instead of empty. Unused on other wikis, so can just add it here.
			Condition.Util.anyOf(ColumnName('liquipediatiertype'), {tierType or '', 'General'}),
			ConditionNode(ColumnName(config.useParent and 'parent' or 'pagename'), Comparator.eq, tournamentData.pageName),
			ConditionNode(ColumnName('placement'), Comparator.neq, '')
		}

	if config.showQualifierColumnOverWinnerRunnerup then
		conditions:add{ConditionNode(ColumnName('qualified'), Comparator.eq, '1')}
		return conditions:toString()
	end

	local allowedPlacements = Table.copy(config.allowedPlacements)
	if config.dynamicPlacements then
		local queryResult = mw.ext.LiquipediaDB.lpdb('placement', {
			conditions = conditions:toString(),
			query = 'placement',
			order = 'placement asc',
			groupby = 'placement asc',
			limit = 1,
		})

		-- A placement 1-... will be sorted before 10-..., so this will be the best placement
		local firstPlacement = queryResult[1]
		if not firstPlacement then
			-- Early return is allowed since there is no placement available,
			-- thus allowedPlacements won't be needed.
			return conditions:toString()
		end

		table.insert(allowedPlacements, firstPlacement.placement)

		local parts = Array.parseCommaSeparatedString(firstPlacement.placement, '-')
		local upperBound = tonumber(parts[2] or parts[1])
		-- Avoid non-numeric placements (W/L)
		if upperBound then
			local runnerupPlacementStart = upperBound + 1
			local placeConditions = ConditionTree(BooleanOperator.all):add(conditions)
			placeConditions:add(ConditionTree(BooleanOperator.any):add{
				ConditionNode(ColumnName('placement'), Comparator.gt, runnerupPlacementStart .. '-'),
				ConditionNode(ColumnName('placement'), Comparator.eq, runnerupPlacementStart),
			})
			queryResult = mw.ext.LiquipediaDB.lpdb('placement', {
				conditions = placeConditions:toString(),
				query = 'placement',
				order = 'placement asc',
				groupby = 'placement asc',
				limit = 1,
			})[1]
			if queryResult then
				table.insert(allowedPlacements, queryResult.placement)
			end
		end
	end

	conditions:add(Condition.Util.anyOf(ColumnName('placement'), Array.extractValues(allowedPlacements)))

	return conditions:toString()
end

---@param conditions ConditionTree
---@param props {input: string, lpdbKey: string, maxNumber: integer, normalize?: fun(val: string): string?}
function TournamentsListingConditions._addConditionsFromCsv(conditions, props)
	local values = Array.parseCommaSeparatedString(props.input)

	if props.normalize then
		values = Array.map(values, props.normalize)
	end

	if Logic.isEmpty(values) then
		return
	end

	local csvConditions = ConditionTree(BooleanOperator.any)
	Array.forEach(values, function(value)
		Array.forEach(Array.range(1, props.maxNumber), function(index)
			csvConditions:add{ConditionNode(ColumnName(props.lpdbKey .. index), Comparator.eq, value)}
		end)
	end)

	conditions:add{csvConditions}
end



return TournamentsListingConditions
