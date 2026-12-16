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
local Table = Lua.import('Module:Table')

local Condition = Lua.import('Module:Condition')
local ConditionNode = Condition.Node
local Comparator = Condition.Comparator
local ColumnName = Condition.ColumnName

---@alias RatingsRow {name: string, rank: integer, rating: number, progression: RatingsProgression, extradata: table?}

---@class RatingsTeamEntry: RatingsEntry
---@field opponent standardOpponent
---@field region string?

local RatingsStorageUtil = {}

--- Sorts by rank, applies the limit and creates the entries
---@param rows RatingsRow[]
---@param limit integer?
---@return RatingsEntry[]
function RatingsStorageUtil.createEntries(rows, limit)
	rows = Array.sortBy(rows, Operator.property('rank'))
	rows = Array.sub(rows, 1, limit or #rows)
	return Array.map(rows, RatingsStorageUtil._createEntry)
end

---@param row RatingsRow
---@return RatingsEntry
function RatingsStorageUtil._createEntry(row)
	local previous = row.progression[#row.progression - 1]
	local previousRank = previous and previous.rank

	---@type RatingsEntry
	return {
		name = row.name,
		rank = row.rank,
		rating = row.rating,
		change = previousRank and previousRank - row.rank or nil,
		progression = row.progression,
		extradata = row.extradata or {},
	}
end

--- Adds the team opponent and the region from the team page
---@param entry RatingsEntry
---@return RatingsTeamEntry
function RatingsStorageUtil.toTeamEntry(entry)
	return Table.merge(entry, {
		region = RatingsStorageUtil._fetchTeamInfo(entry.name).region,
		opponent = Opponent.resolve(Opponent.readOpponentArgs({ type = Opponent.team, entry.name })),
	})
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
