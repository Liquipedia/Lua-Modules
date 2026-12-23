---
-- @Liquipedia
-- page=Module:Features/PrizePool/Lib/Place
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Place = {}

--- The first active special status (DQ, DNF, …) of a slot.
--- The status table is passed in, as wikis may extend it.
---@param specialStatuses table<string, PrizePoolSpecialStatus>
---@param args table
---@return string? statusName
---@return PrizePoolSpecialStatus? status
function Place.activeStatus(specialStatuses, args)
	for statusName, status in pairs(specialStatuses) do
		if status.active(args) then
			return statusName, status
		end
	end
end

---@param status PrizePoolSpecialStatus?
---@param placeStart integer
---@param placeEnd integer
---@return string|integer
function Place.lpdbValue(status, placeStart, placeEnd)
	if status then
		return status.lpdb
	end

	if placeEnd > placeStart then
		return placeStart .. '-' .. placeEnd
	end

	return placeStart
end

--- Whether a slot gets a TBD opponent at an index without input.
--- Every slot has at least one opponent; with fillPlaceRange, empty spots of the slot are filled up.
---@param opponentIndex integer
---@param count integer?
---@param fillPlaceRange boolean
---@return boolean
function Place.shouldAddTbdOpponent(opponentIndex, count, fillPlaceRange)
	if opponentIndex == 1 then
		return true
	end
	if not fillPlaceRange or not count then
		return false
	end
	return opponentIndex <= count
end

return Place
