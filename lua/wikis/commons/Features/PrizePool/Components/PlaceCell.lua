---
-- @Liquipedia
-- page=Module:Features/PrizePool/Components/PlaceCell
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local PlacementInfo = Lua.import('Module:Placement')

local Html = Lua.import('Module:Widget/Html')
local TableWidgets = Lua.import('Module:Widget/Table2/All')

local DASH = '&#045;'

---@param status PrizePoolSpecialStatus?
---@param placeStart integer
---@param placeEnd integer
---@return Renderable
local function placeDisplay(status, placeStart, placeEnd)
	if status then
		return status.display()
	end
	if placeEnd > placeStart then
		return placeStart .. DASH .. placeEnd
	end
	return tostring(placeStart)
end

--- The placement badge class for top 3 placements and special statuses, colored by the top of the range.
---@param statusName string?
---@param placeStart integer
---@return string?
local function badgeClass(statusName, placeStart)
	local specialStatus = statusName and statusName:lower() or nil
	if (not specialStatus) and placeStart > 3 then
		return nil
	end
	return PlacementInfo.raw(specialStatus or placeStart).backgroundClass
end

--- A plain function rather than a component: the table row reads the cell's rowspan.
---@param props {statusName: string?, status: PrizePoolSpecialStatus?, placeStart: integer, placeEnd: integer,
---rowspan: integer}
---@return VNode
return function(props)
	local display = placeDisplay(props.status, props.placeStart, props.placeEnd)
	local badge = badgeClass(props.statusName, props.placeStart)
	local content = badge
		and Html.Span{classes = {'prizepooltable-badge', badge}, children = display}
		or display

	return TableWidgets.Cell{
		children = content,
		classes = {'prizepooltable-place'},
		rowspan = props.rowspan,
	}
end
