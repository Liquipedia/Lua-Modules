---
-- @Liquipedia
-- page=Module:NotabilityChecker
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Class = Lua.import('Module:Class')
local DateExt = Lua.import('Module:Date/Ext')
local Info = Lua.import('Module:Info', {loadData = true})
local Logic = Lua.import('Module:Logic')
local Lpdb = Lua.import('Module:Lpdb')
local MathUtil = Lua.import('Module:MathUtil')
local Operator = Lua.import('Module:Operator')
local Region = Lua.import('Module:Region')
local Tier = Lua.import('Module:Tier/Custom')
local Tournament = Lua.import('Module:Tournament')

local BroadcastTalentTable = Lua.import('Module:BroadcastTalentTable')
local ResultsTable = Lua.import('Module:ResultsTable/Custom')

local Condition = Lua.import('Module:Condition')
local ConditionTree = Condition.Tree
local ConditionNode = Condition.Node
local Comparator = Condition.Comparator
local BooleanOperator = Condition.BooleanOperator
local ColumnName = Condition.ColumnName
local ConditionUtil = Condition.Util

local GeneralCollapsible = Lua.import('Module:Widget/GeneralCollapsible/Default')
local Html = Lua.import('Module:Widget/Html')
local Link = Lua.import('Module:Widget/Basic/Link')
local WidgetUtil = Lua.import('Module:Widget/Util')

---@class NotabilityCheckerPlacementPoints
---@field maxPlacement integer? applies to all remaining placements if omitted
---@field points number

---A number is the points for first place, reduced by `placementDropOff` for lower placements.
---A list awards fixed points per placement range; placements beyond the last range get 0.
---@alias NotabilityCheckerTierTypePoints number|NotabilityCheckerPlacementPoints[]

---@class NotabilityCheckerTierConfig
---@field ignoreDateLoss boolean?
---@field points table<string, NotabilityCheckerTierTypePoints> keyed by tier type identifier, `general` if none

---@class NotabilityCheckerPrizeFactor
---@field base number
---@field dollarsPerPoint number

---@class NotabilityCheckerTalentTierPoints
---@field offline number
---@field online number? defaults to `offline`

---Multipliers are keyed by lowercase value; `default` applies to unlisted non-empty values
---@class NotabilityCheckerTalentConfig
---@field thresholds {discussion: number, notable: number}
---@field points table<integer, NotabilityCheckerTalentTierPoints> keyed by tier
---@field applyDateLoss boolean?
---@field maxAgeInYears number? ignores older broadcasts
---@field tierTypeMultipliers table<string, number>? keyed by tier type identifier
---@field publisherTierMultipliers table<string, number>?
---@field positionMultipliers table<string, number>?
---@field languageMultipliers table<string, number>?
---@field regionMultipliers table<string, number>? keyed by tournament region

---@class NotabilityCheckerConfig
---@field thresholds {discussion: number, notable: number}
---@field maxCoaches integer
---@field maxAgeInYears number? ignores older placements
---@field modeMultipliers table<string, number>?
---@field prizeFactor NotabilityCheckerPrizeFactor? multiplies by `base + individual prize / dollarsPerPoint`
---@field placementDropOff table<string, number>? exponent by tier type identifier, with a `default` fallback
---@field tiers table<integer, NotabilityCheckerTierConfig>
---@field modeTiers table<string, table<integer, NotabilityCheckerTierConfig>>? replaces `tiers` for that mode
---@field talent NotabilityCheckerTalentConfig? scores broadcasts of people separately from their placements

---@type NotabilityCheckerConfig
local Config = Lua.import('Module:NotabilityChecker/config')

local GENERAL_TIER_TYPE = 'general'
local NOW = DateExt.getCurrentTimestamp()
local SECONDS_IN_YEAR = DateExt.daysToSeconds(365.2425)
local MAX_NUMBER_OF_PARTICIPANTS = Info.config.defaultMaxPlayersPerPlacement or 10
local FORFEIT_PLACEMENTS = {w = 1, l = 2}
local IGNORED_BROADCAST_STATUSES = {'cancelled', 'postponed'}
local TOURNAMENT_BATCH_SIZE = 100

local NotabilityChecker = {}

---@param args table
---@return VNode
function NotabilityChecker.run(args)
	local team = Logic.nilIfEmpty(args.team)
	local people = Array.mapIndexes(function(index)
		return Logic.nilIfEmpty(args['player' .. index])
	end)

	local teamResult = team and NotabilityChecker._runForOpponent(team, 'team') or nil
	local personResults = Array.map(people, function(person)
		return NotabilityChecker._runForOpponent(person, 'solo')
	end)

	local talentResults = Config.talent and Array.map(people, NotabilityChecker._runForTalent) or {}

	local weight = (teamResult and teamResult.weight or 0) + NotabilityChecker._averageWeight(personResults)

	return Html.Fragment{children = WidgetUtil.collect(
		teamResult and Html.H3{children = 'Team Results'} or nil,
		teamResult and teamResult.display or nil,
		#personResults > 0 and Html.H3{children = 'People Results'} or nil,
		Array.map(personResults, Operator.property('display')),
		#talentResults > 0 and Html.H3{children = 'Broadcast Talent Results'} or nil,
		Array.map(talentResults, Operator.property('display')),
		Html.H3{children = 'Summary'},
		NotabilityChecker._summary('Final weight:', weight, Config.thresholds, team and 'team' or 'person', ''),
		#talentResults > 0 and NotabilityChecker._summary(
			'Final broadcast talent weight:',
			NotabilityChecker._averageWeight(talentResults),
			Config.talent.thresholds,
			'person',
			' as broadcast talent'
		) or nil
	)}
end

---@private
---@param results {weight: number}[]
---@return number
function NotabilityChecker._averageWeight(results)
	if #results == 0 then
		return 0
	end
	return MathUtil.sum(Array.map(results, Operator.property('weight'))) / #results
end

---@private
---@param label string
---@param weight number
---@param thresholds {discussion: number, notable: number}
---@param subject string
---@param suffix string
---@return VNode[]
function NotabilityChecker._summary(label, weight, thresholds, subject, suffix)
	return {
		Html.P{children = {Html.B{children = label}, ' ', MathUtil.round(weight, 2)}},
		Html.P{children = {
			'This means this ',
			subject,
			' is ',
			Html.B{children = NotabilityChecker._verdict(weight, thresholds)},
			suffix,
		}},
	}
end

---@private
---@param weight number
---@param thresholds {discussion: number, notable: number}
---@return string
function NotabilityChecker._verdict(weight, thresholds)
	if weight >= thresholds.notable then
		return 'NOTABLE'
	elseif weight >= thresholds.discussion then
		return 'OPEN FOR DISCUSSION'
	end
	return 'NOT NOTABLE'
end

---@private
---@param name string
---@param queryType 'team'|'solo'
---@return {weight: number, display: VNode}
function NotabilityChecker._runForOpponent(name, queryType)
	name = mw.ext.TeamLiquidIntegration.resolve_redirect(name)
	local conditions = queryType == 'team'
		and NotabilityChecker._buildTeamConditions(name)
		or NotabilityChecker._buildPersonConditions(name)
	local placements = NotabilityChecker._queryPlacements(conditions)
	local weight = MathUtil.sum(Array.map(placements, NotabilityChecker.calculatePlacementWeight))

	return {
		weight = weight,
		display = Html.Div{children = {
			GeneralCollapsible{
				title = 'Tournaments found featuring ' .. name,
				shouldCollapse = true,
				children = ResultsTable.results{
					querytype = queryType,
					team = queryType == 'team' and name or nil,
					player = queryType == 'solo' and name or nil,
					hideresult = true,
					data = placements,
				},
			},
			NotabilityChecker._weightLine(name, 'Weight:', weight),
		}},
	}
end

---@private
---@param name string
---@return {weight: number, display: VNode}
function NotabilityChecker._runForTalent(name)
	name = mw.ext.TeamLiquidIntegration.resolve_redirect(name)
	local cutOffDate = NotabilityChecker._cutOffDate(Config.talent.maxAgeInYears)
	local broadcasts = NotabilityChecker._queryBroadcasts(name, cutOffDate)
	local parents = Array.unique(Array.map(broadcasts, Operator.property('parent')))
	local tournaments = NotabilityChecker._queryTournaments(parents)

	-- Several positions at one tournament count once, with the best scoring one
	local weight = MathUtil.sum(Array.map(Array.groupBy(broadcasts, Operator.property('parent')), function(group)
		return Array.max(Array.map(group, function(broadcast)
			return NotabilityChecker.calculateBroadcastWeight(broadcast, tournaments[broadcast.parent])
		end))
	end))

	return {
		weight = weight,
		display = Html.Div{children = {
			GeneralCollapsible{
				title = 'Broadcasts found featuring ' .. name,
				shouldCollapse = true,
				children = BroadcastTalentTable{
					broadcaster = name,
					sdate = cutOffDate,
					displayPartnerLists = false,
				}:create(),
			},
			NotabilityChecker._weightLine(name, 'Broadcast talent weight:', weight),
		}},
	}
end

---@private
---@param name string
---@param label string
---@param weight number
---@return VNode
function NotabilityChecker._weightLine(name, label, weight)
	return Html.P{children = {
		Link{link = name},
		' ',
		Html.B{children = label},
		' ',
		MathUtil.round(weight, 2),
	}}
end

---@private
---@param team string
---@return ConditionTree
function NotabilityChecker._buildTeamConditions(team)
	return ConditionTree(BooleanOperator.all):add{
		ConditionNode(ColumnName('opponentname'), Comparator.eq, team),
	}
end

---@private
---@param person string
---@return ConditionTree
function NotabilityChecker._buildPersonConditions(person)
	local names = NotabilityChecker._nameVariants(person)
	local columns = Array.extend(
		'opponentname',
		Array.map(Array.range(1, MAX_NUMBER_OF_PARTICIPANTS), function(index)
			return 'opponentplayers_p' .. index
		end),
		Array.map(Array.range(1, Config.maxCoaches), function(index)
			return 'opponentplayers_c' .. index
		end)
	)

	return ConditionTree(BooleanOperator.any):add(Array.map(columns, function(column)
		return ConditionUtil.anyOf(ColumnName(column), names)
	end))
end

---@private
---@param name string
---@return string[]
function NotabilityChecker._nameVariants(name)
	return Array.unique{name, (name:gsub(' ', '_'))}
end

---@private
---@param maxAgeInYears number?
---@return string?
function NotabilityChecker._cutOffDate(maxAgeInYears)
	if not maxAgeInYears then
		return
	end
	return os.date('!%Y-%m-%d', NOW - maxAgeInYears * SECONDS_IN_YEAR) --[[@as string]]
end

---@private
---@param conditions ConditionTree
---@param cutOffDate string?
---@return ConditionTree
function NotabilityChecker._afterDate(conditions, cutOffDate)
	if not cutOffDate then
		return conditions
	end
	return ConditionTree(BooleanOperator.all):add{
		conditions,
		ConditionNode(ColumnName('date'), Comparator.gt, cutOffDate),
	}
end

---@private
---@param conditions ConditionTree
---@return placement[]
function NotabilityChecker._queryPlacements(conditions)
	conditions = NotabilityChecker._afterDate(conditions, NotabilityChecker._cutOffDate(Config.maxAgeInYears))
	local placements = {}
	Lpdb.executeMassQuery('placement', {
		conditions = conditions:toString(),
		order = 'date desc',
	}, function(placement)
		table.insert(placements, placement)
	end)
	return placements
end

---@private
---@param name string
---@param cutOffDate string?
---@return broadcasters[]
function NotabilityChecker._queryBroadcasts(name, cutOffDate)
	local conditions = NotabilityChecker._afterDate(ConditionTree(BooleanOperator.all):add{
		ConditionUtil.anyOf(ColumnName('page'), NotabilityChecker._nameVariants(name)),
		ConditionUtil.noneOf(ColumnName('extradata_status'), IGNORED_BROADCAST_STATUSES),
	}, cutOffDate)
	local broadcasts = {}
	Lpdb.executeMassQuery('broadcasters', {
		conditions = conditions:toString(),
		query = 'parent, position, language, date',
		order = 'date desc',
	}, function(broadcast)
		table.insert(broadcasts, broadcast)
	end)
	return broadcasts
end

---@private
---@param pageNames string[]
---@return table<string, StandardTournament>
function NotabilityChecker._queryTournaments(pageNames)
	local tournaments = {}
	for startIndex = 1, #pageNames, TOURNAMENT_BATCH_SIZE do
		local batch = Array.sub(pageNames, startIndex, startIndex + TOURNAMENT_BATCH_SIZE - 1)
		Array.forEach(Tournament.getAllTournaments(ConditionUtil.anyOf(ColumnName('pagename'), batch)), function(tournament)
			tournaments[tournament.pageName] = tournament
		end)
	end
	return tournaments
end

---@param broadcast broadcasters
---@param tournament StandardTournament?
---@return number
function NotabilityChecker.calculateBroadcastWeight(broadcast, tournament)
	local talent = Config.talent --[[@as NotabilityCheckerTalentConfig]]
	local tierPoints = tournament and talent.points[Tier.toIdentifier(tournament.liquipediaTier)]
	if not tierPoints then
		return 0
	end
	---@cast tournament -nil

	local points = (tournament.type or ''):lower() == 'online' and tierPoints.online or tierPoints.offline
	local region = tournament.region and Logic.emptyOr(Region.name{region = tournament.region}, tournament.region)
	local tierType = Tier.toIdentifier(tournament.liquipediaTierType)
	local multiplier = NotabilityChecker._multiplier(talent.tierTypeMultipliers, tierType)
		* NotabilityChecker._multiplier(talent.publisherTierMultipliers, tournament.publisherTier)
		* NotabilityChecker._multiplier(talent.positionMultipliers, broadcast.position)
		* NotabilityChecker._multiplier(talent.languageMultipliers, broadcast.language)
		* NotabilityChecker._multiplier(talent.regionMultipliers, region)
	local dateLoss = talent.applyDateLoss and NotabilityChecker._dateLoss(broadcast.date) or 1

	return points * multiplier / dateLoss
end

---@private
---@param multipliers table<string, number>?
---@param value string|number?
---@return number
function NotabilityChecker._multiplier(multipliers, value)
	if not multipliers or Logic.isEmpty(value) then
		return 1
	end
	return multipliers[tostring(value):lower()] or multipliers.default or 1
end

---@param placement placement
---@return number
function NotabilityChecker.calculatePlacementWeight(placement)
	local mode = (placement.mode or ''):lower()
	local tiers = (Config.modeTiers or {})[mode] or Config.tiers
	local tierConfig = tiers[Tier.toIdentifier(placement.liquipediatier)]
	local placementNumber = NotabilityChecker._parsePlacement(placement.placement)
	if not tierConfig or not placementNumber then
		return 0
	end

	local tierType = tostring(Tier.toIdentifier(placement.liquipediatiertype) or GENERAL_TIER_TYPE)
	local points = NotabilityChecker._placementPoints(tierConfig.points[tierType], tierType, placementNumber)
	local dateLoss = tierConfig.ignoreDateLoss and 1 or NotabilityChecker._dateLoss(placement.date)
	local notabilityMod = tonumber((placement.extradata or {}).notabilitymod) or 1
	local modeMultiplier = (Config.modeMultipliers or {})[mode] or 1
	local prizeFactor = NotabilityChecker._prizeFactor(placement)

	return points * notabilityMod * modeMultiplier * prizeFactor / dateLoss
end

---@private
---@param placement placement
---@return number
function NotabilityChecker._prizeFactor(placement)
	local prizeFactor = Config.prizeFactor
	if not prizeFactor then
		return 1
	end
	return prizeFactor.base + (tonumber(placement.individualprizemoney) or 0) / prizeFactor.dollarsPerPoint
end

---@private
---@param tierTypePoints NotabilityCheckerTierTypePoints?
---@param tierType string
---@param placement integer
---@return number
function NotabilityChecker._placementPoints(tierTypePoints, tierType, placement)
	if type(tierTypePoints) == 'number' then
		local dropOff = Config.placementDropOff or {}
		return tierTypePoints / placement ^ (dropOff[tierType] or dropOff.default or 0)
	end

	local range = Array.find(tierTypePoints or {}, function(placementPoints)
		return placementPoints.maxPlacement == nil or placement <= placementPoints.maxPlacement
	end)
	return range and range.points or 0
end

---Parses the upper bound of a placement, e.g. `3-4` -> 3, and treats forfeit wins/losses as 1st/2nd
---@private
---@param placement string?
---@return integer?
function NotabilityChecker._parsePlacement(placement)
	if Logic.isEmpty(placement) then
		return
	end
	---@cast placement -nil
	placement = placement:lower()
	return FORFEIT_PLACEMENTS[placement] or tonumber((placement:match('^([^-]+)')))
end

---Each started year since the tournament divides its weight by one more
---@private
---@param date string
---@return integer
function NotabilityChecker._dateLoss(date)
	local differenceSeconds = NOW - (DateExt.readTimestamp(date) or NOW)
	-- Future dates come from editor mistakes in prize pools
	if differenceSeconds < 0 then
		return 1
	end
	return math.floor(differenceSeconds / SECONDS_IN_YEAR) + 1
end

return Class.export(NotabilityChecker, {exports = {'run'}})
