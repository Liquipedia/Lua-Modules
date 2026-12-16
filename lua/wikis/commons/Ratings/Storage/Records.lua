---
-- @Liquipedia
-- page=Module:Ratings/Storage/Records
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Date = Lua.import('Module:Date/Ext')
local Operator = Lua.import('Module:Operator')

local RatingsStorageUtil = Lua.import('Module:Ratings/Storage/Util')

---@class RatingsRecordEntry
---@field name string
---@field rating number
---@field rank integer

---@class RatingsRecord
---@field date string
---@field provisional boolean?
---@field entries RatingsRecordEntry[]

---@alias RatingsRecordsProvider fun(): RatingsRecord[]?

local RatingsStorageRecords = {}

---@param getRecords RatingsRecordsProvider
---@return RatingsDisplayGetRankings
function RatingsStorageRecords.createGetRankings(getRecords)
	---@param limit integer?
	---@return RatingsEntry[]
	return function(limit)
		local records = getRecords()
		if not records then
			return {}
		end
		return RatingsStorageUtil.createEntries(RatingsStorageRecords._mapDataToExpectedFormat(records), limit)
	end
end

---@param allRankings RatingsRecord[]
---@return RatingsRow[]
function RatingsStorageRecords._mapDataToExpectedFormat(allRankings)
	local nonProvisionalRankings = Array.filter(allRankings, function(ranking)
		return not ranking.provisional
	end)
	local newestEntry = Array.maxBy(nonProvisionalRankings, function(rankedDate)
		return Date.readTimestamp(rankedDate.date)
	end)
	if not newestEntry then
		return {}
	end
	local dateOfNewestEntry = newestEntry.date

	local teamsData = {}

	Array.forEach(nonProvisionalRankings, function(datedResults)
		Array.forEach(datedResults.entries, function(datedEntry)
			if not teamsData[datedEntry.name] then
				teamsData[datedEntry.name] = {
					name = datedEntry.name,
					progression = {}
				}
			end
			local teamData = teamsData[datedEntry.name]

			if datedResults.date == dateOfNewestEntry then
				teamData.rank = datedEntry.rank
				teamData.rating = datedEntry.rating
				teamData.extradata = datedEntry
			end

			table.insert(teamData.progression, {
				timestamp = Date.readTimestamp(datedResults.date),
				date = Date.toYmdInUtc(Date.parseIsoDate(datedResults.date)),
				rank = datedEntry.rank,
				rating = datedEntry.rating
			})
		end)
	end)

	local teamList = Array.map(Array.extractValues(teamsData), function(team)
		team.progression = Array.sortBy(team.progression, Operator.property('timestamp'), function (a, b)
			return a < b
		end)
		return team
	end)

	teamList = Array.filter(teamList, Operator.property('rank'))

	return teamList
end

return RatingsStorageRecords
