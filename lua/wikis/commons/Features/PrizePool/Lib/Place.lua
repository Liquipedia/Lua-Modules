---
-- @Liquipedia
-- page=Module:Features/PrizePool/Lib/Place
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local PlacementInfo = Lua.import('Module:Placement')

local DASH = '&#045;'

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

---@param status PrizePoolSpecialStatus?
---@param placeStart integer
---@param placeEnd integer
---@return string
function Place.display(status, placeStart, placeEnd)
	if status then
		return status.display()
	end

	if placeEnd > placeStart then
		return placeStart .. DASH .. placeEnd
	end

	return tostring(placeStart)
end

---@param statusName string?
---@param placeStart integer
---@return string?
function Place.backgroundClass(statusName, placeStart)
	return PlacementInfo.getBgClass{placement = statusName and statusName:lower() or placeStart}
end

--- The placement badge class for top 3 placements and special statuses, colored by the top of the range.
---@param statusName string?
---@param placeStart integer
---@return string?
function Place.badgeClass(statusName, placeStart)
	local specialStatus = statusName and statusName:lower() or nil
	if (not specialStatus) and placeStart > 3 then
		return nil
	end
	return PlacementInfo.raw(specialStatus or placeStart).backgroundClass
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
