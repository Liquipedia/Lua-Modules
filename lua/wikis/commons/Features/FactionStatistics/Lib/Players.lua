---
-- @Liquipedia
-- page=Module:Features/FactionStatistics/Lib/Players
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Faction = Lua.import('Module:Faction')
local Table = Lua.import('Module:Table')

local PlayerStatisticsUtil = {}

---@return table<string, {w: integer, l: integer}>
function PlayerStatisticsUtil.newEmptyFactionData()
	return Table.map(Array.append(Faction.knownFactions, 'total'), function(index, key)
		return key, {w = 0, l = 0}
	end)
end

-- can not use Array.extend due to the metatable
---@return string[]
function PlayerStatisticsUtil.getFactionOrder()
	local order = {'total'}
	Array.forEach(Faction.knownFactions, function(faction) table.insert(order, faction) end)
	return order
end






return PlayerStatisticsUtil
