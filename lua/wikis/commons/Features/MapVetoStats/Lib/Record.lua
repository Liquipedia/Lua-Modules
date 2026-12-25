---
-- @Liquipedia
-- page=Module:Features/MapVetoStats/Lib/Record
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Record = {}

---@return MapVetoStatsRecord
function Record.new()
	return {wins = 0, draws = 0, losses = 0}
end

---@param record MapVetoStatsRecord
---@return integer
function Record.gamesPlayed(record)
	return record.wins + record.draws + record.losses
end

---@param record MapVetoStatsRecord
---@return number # between 0 and 1
function Record.winRate(record)
	return record.wins / Record.gamesPlayed(record)
end

---@param record MapVetoStatsRecord
---@return string
function Record.format(record)
	if record.draws > 0 then
		return record.wins .. '-' .. record.draws .. '-' .. record.losses
	end
	return record.wins .. '-' .. record.losses
end

return Record
