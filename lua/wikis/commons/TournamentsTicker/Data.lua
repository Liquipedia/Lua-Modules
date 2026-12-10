---
-- @Liquipedia
-- page=Module:TournamentsTicker/Data
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Condition = Lua.import('Module:Condition')
local DateExt = Lua.import('Module:Date/Ext')
local Tier = Lua.import('Module:Tier/Custom')
local Tournament = Lua.import('Module:Tournament')

local TournamentsTickerData = {}

---@class TournamentsTickerDataProps
---@field upcomingDays number?
---@field completedDays number?
---@field modifierTier1 number?
---@field modifierTier2 number?
---@field modifierTier3 number?
---@field modifierTier4 number?
---@field modifierTier5 number?
---@field modifierTierMisc number?
---@field modifierTypeQualifier number?

---@class TournamentsTickerDataResult
---@field upcoming StandardTournament[]
---@field ongoing StandardTournament[]
---@field completed StandardTournament[]

---@param props TournamentsTickerDataProps
---@return TournamentsTickerDataResult
function TournamentsTickerData.get(props)
	local upcomingDays = props.upcomingDays or 5
	local completedDays = props.completedDays or 5

	local tierThresholdModifiers = {
		[1] = props.modifierTier1,
		[2] = props.modifierTier2,
		[3] = props.modifierTier3,
		[4] = props.modifierTier4,
		[5] = props.modifierTier5,
		[-1] = props.modifierTierMisc,
	}

	--- The Tier Type thresholds only affect completed tournaments.
	local tierTypeThresholdModifiers = {
		['qualifier'] = props.modifierTypeQualifier,
	}

	local currentTimestamp = DateExt.getCurrentTimestamp()

	---@param tournament StandardTournament
	---@return boolean
	local function isWithinDateRange(tournament)
		local modifiedThreshold = tierThresholdModifiers[
			Tier.toIdentifier(tournament.liquipediaTier)
		] or 0
		local modifiedCompletedThreshold = tierTypeThresholdModifiers[
			Tier.toIdentifier(tournament.liquipediaTierType)
		] or modifiedThreshold

		if not tournament.startDate then
			return false
		end

		local startDateThreshold = currentTimestamp + DateExt.daysToSeconds(upcomingDays + modifiedThreshold)
		local endDateThreshold = currentTimestamp - DateExt.daysToSeconds(completedDays + modifiedCompletedThreshold)

		if tournament.phase == 'ONGOING' then
			return true
		elseif tournament.phase == 'UPCOMING' then
			return tournament.startDate.timestamp < startDateThreshold
		elseif tournament.phase == 'FINISHED' then
			assert(tournament.endDate, 'Tournament without end date: ' .. tournament.pageName)
			return tournament.endDate.timestamp > endDateThreshold
		end
		return false
	end

	local lpdbFilter = Condition.Tree(Condition.BooleanOperator.all):add{
		Condition.Util.anyOf(Condition.ColumnName('status'), {'', 'finished'}),
		Condition.Node(Condition.ColumnName('liquipediatiertype'), Condition.Comparator.neq, 'Points')
	}

	local allTournaments = Tournament.getAllTournaments(lpdbFilter, function(tournament)
		return isWithinDateRange(tournament)
	end)

	---@param date {timestamp: integer?}?
	---@return number
	local function timestampOf(date)
		return date and date.timestamp or -math.huge
	end

	---@param tournament StandardTournament
	---@return (number|string)[]
	local function startDateAscending(tournament)
		return {timestampOf(tournament.startDate), timestampOf(tournament.endDate), tournament.pageName}
	end

	---@param tournament StandardTournament
	---@return (number|string)[]
	local function endDateAscending(tournament)
		return {timestampOf(tournament.endDate), timestampOf(tournament.startDate), tournament.pageName}
	end

	---@param tournament StandardTournament
	---@return (number|string)[]
	local function endDateDescending(tournament)
		return {-timestampOf(tournament.endDate), -timestampOf(tournament.startDate), tournament.pageName}
	end

	---@param phase TournamentPhase
	---@return fun(tournament: StandardTournament): boolean
	local function filterByPhase(phase)
		return function(tournament)
			return tournament.phase == phase
		end
	end

	local upcomingTournaments = Array.filter(allTournaments, filterByPhase('UPCOMING'))
	local ongoingTournaments = Array.filter(allTournaments, filterByPhase('ONGOING'))
	local completedTournaments = Array.filter(allTournaments, filterByPhase('FINISHED'))
	Array.sortInPlaceBy(upcomingTournaments, startDateAscending)
	Array.sortInPlaceBy(ongoingTournaments, endDateAscending)
	Array.sortInPlaceBy(completedTournaments, endDateDescending)

	return {
		upcoming = upcomingTournaments,
		ongoing = ongoingTournaments,
		completed = completedTournaments,
	}
end

return TournamentsTickerData
