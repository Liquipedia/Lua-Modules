---
-- @Liquipedia
-- page=Module:Ratings/Storage/Util
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Opponent = Lua.import('Module:Opponent/Custom')
local Operator = Lua.import('Module:Operator')

local Condition = Lua.import('Module:Condition')
local ConditionNode = Condition.Node
local Comparator = Condition.Comparator
local ColumnName = Condition.ColumnName

---@alias RatingsTeam {name: string, rank: integer, rating: number,
---progression: {date: string, rating: number?, rank: integer?}[]}

local RatingsStorageUtil = {}

--- Sorts by rank, applies the team limit and creates the display entries
---@param teams RatingsTeam[]
---@param teamLimit integer?
---@return RatingsEntry[]
function RatingsStorageUtil.createEntries(teams, teamLimit)
	teams = Array.sortBy(teams, Operator.property('rank'))
	teams = Array.sub(teams, 1, math.min(teamLimit or #teams))
	return Array.map(teams, RatingsStorageUtil._createTeamEntry)
end

---@param team RatingsTeam
---@return RatingsEntry
function RatingsStorageUtil._createTeamEntry(team)
	local previous = team.progression[#team.progression - 1]
	local previousRank = previous and previous.rank

	---@type RatingsEntry
	return {
		name = team.name,
		rank = team.rank,
		rating = team.rating,
		region = RatingsStorageUtil._fetchTeamInfo(team.name).region,
		opponent = Opponent.resolve(Opponent.readOpponentArgs({ type = Opponent.team, team.name })),
		change = previousRank and previousRank - team.rank or nil,
		progression = team.progression,
	}
end

--- Fetch team information from Team Page
---@param name string
---@return {region: string?}
function RatingsStorageUtil._fetchTeamInfo(name)
	local res = mw.ext.LiquipediaDB.lpdb(
		'team',
		{
			query = 'region, template',
			limit = 1,
			conditions = tostring(ConditionNode(ColumnName('pagename'), Comparator.eq, (string.gsub(name, ' ', '_')))),
		}
	)
	if not res[1] then
		mw.log('Warning: Cannot find teampage for ' .. name)
	end

	return res[1] or {}
end

return RatingsStorageUtil
