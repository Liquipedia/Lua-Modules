---
-- @Liquipedia
-- page=Module:Widget/Patch/Calendar
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local DateExt = Lua.import('Module:Date/Ext')
local Patch = Lua.import('Module:Patch')
local Set = Lua.import('Module:Set')

local Component = Lua.import('Module:Widget/Component')
local Link = Lua.import('Module:Widget/Basic/Link')
local Html = Lua.import('Module:Widget/Html')
local S = Html.S
local TableWidgets = Lua.import('Module:Widget/Table2/All')

local PatchCalendar = {}

---@param props table
---@return VNode
function PatchCalendar.render(props)
	local patches = PatchCalendar._fetch(props)
	local monthsPresent = PatchCalendar._getMonthsPresent(patches)

	---@param month integer
	---@return VNode
	local buildMonthCell = function(month)
		local timeStamp = DateExt.readTimestamp{
			year = props.displayYear,
			month = month,
			day = 1,
		}
		---@cast timeStamp -nil
		local monthShort = DateExt.formatTimestamp('M', timeStamp)

		if monthsPresent:contains(month) then
			return TableWidgets.Cell{children = Link{
				link = '#' .. monthShort .. '_' .. props.displayYear,
				children = monthShort,
			}}
		end
		return TableWidgets.Cell{children = S{children = monthShort}}
	end

	return TableWidgets.Table{
		css = {['font-size'] = '110%'},
		striped = false,
		columns = Array.rep({align = 'center'}, 6),
		children = {
			TableWidgets.TableHeader{children = {
				TableWidgets.Row{children = TableWidgets.CellHeader{colspan = 6, children = props.displayYear}},
			}},
			TableWidgets.TableBody{children = {
				TableWidgets.Row{children = Array.mapRange(1, 6, buildMonthCell)},
				TableWidgets.Row{children = Array.mapRange(7, 12, buildMonthCell)},
			}},
		},
	}
end

---@param props table
---@return StandardPatch[]
function PatchCalendar._fetch(props)
	local startDate = DateExt.readTimestamp(props.sdate)
	local year = startDate and DateExt.getYearOf(startDate)
		or tonumber(props.year) or DateExt.getYearOf()

	props.displayYear = year

	return Patch.getByGameYearStartDateEndDate{
		game = props.game,
		startDate = startDate,
		endDate = DateExt.readTimestamp(props.edate),
		year = (not startDate) and year or nil,
		limit = tonumber(props.limit),
	}
end

---@param patches StandardPatch[]
---@return Set<integer>
function PatchCalendar._getMonthsPresent(patches)
	---@type Set<integer>
	local monthsPresent = Set()
	Array.forEach(patches, function(patch)
		local patchTimeStamp = patch.releaseDate.timestamp
		local month = DateExt.getMonthOf(patchTimeStamp)
		monthsPresent:add(month)
	end)

	return monthsPresent
end

return Component.component(PatchCalendar.render)
