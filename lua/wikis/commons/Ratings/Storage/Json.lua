---
-- @Liquipedia
-- page=Module:Ratings/Storage/Json
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Operator = Lua.import('Module:Operator')
local Table = Lua.import('Module:Table')

local RatingsStorageUtil = Lua.import('Module:Ratings/Storage/Util')

---@class RatingsJsonWeek
---@field weekEnd string
---@field rating number
---@field rd number
---@field status string
---@field rank integer?

---@class RatingsJsonTeam
---@field team string
---@field status string
---@field rank integer?
---@field rating number
---@field history RatingsJsonWeek[]

---@class RatingsJsonData
---@field schemaVersion integer
---@field asOf string
---@field teams RatingsJsonTeam[]

local RANKED = 'ranked'

local RatingsStorageJson = {}

---@param dataPage string
---@return RatingsDisplayGetRankings
function RatingsStorageJson.createGetRankings(dataPage)
	---@param limit integer?
	---@return RatingsEntry[]
	return function(limit)
		---@type RatingsJsonData
		local data = mw.loadJsonData(dataPage)
		local rankedTeams = Array.filter(data.teams, function(team)
			return team.status == RANKED and team.rank ~= nil
		end)
		return RatingsStorageUtil.createEntries(Array.map(rankedTeams, RatingsStorageJson._toRow), limit)
	end
end

---@param team RatingsJsonTeam
---@return RatingsRow
function RatingsStorageJson._toRow(team)
	local progression = Array.map(team.history, function(week)
		return {
			date = week.weekEnd,
			rank = week.rank,
			rating = week.rating,
		}
	end)

	return {
		name = team.team,
		rank = team.rank,
		rating = team.rating,
		progression = Array.sortBy(progression, Operator.property('date')),
		extradata = Table.filterByKey(team, function(key) return key ~= 'history' end),
	}
end

return RatingsStorageJson
