---
-- @Liquipedia
-- page=Module:Features/PrizePool/Api/FetchLastMatches
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Condition = Lua.import('Module:Condition')
local ConditionUtil = Condition.Util
local ColumnName = Condition.ColumnName

-- TODO: move to Domain/Match/Store once it exists; every match2 read belongs there.
local FetchLastMatches = {}

--- The conditions of a query for the given matches.
---@param matchIds string[]
---@return string
function FetchLastMatches.conditions(matchIds)
	local condition = ConditionUtil.anyOf(ColumnName('match2id'), matchIds)
	return condition and tostring(condition) or ''
end

--- The match records for the conditions, latest first.
---@param conditions string
---@return match2[]
function FetchLastMatches.fetch(conditions)
	return mw.ext.LiquipediaDB.lpdb('match2', {
		conditions = conditions,
		order = 'date desc, match2id desc',
		query = 'match2id, date, match2opponents, winner',
		limit = 1000,
	})
end

return FetchLastMatches
