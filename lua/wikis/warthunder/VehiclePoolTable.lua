---
-- @Liquipedia
-- page=Module:VehiclePoolTable
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Arguments = Lua.import('Module:Arguments')
local Array = Lua.import('Module:Array')
local Class = Lua.import('Module:Class')
local Flags = Lua.import('Module:Flags')
local Json = Lua.import('Module:Json')
local Logic = Lua.import('Module:Logic')
local Page = Lua.import('Module:Page')
local Table = Lua.import('Module:Table')

---for vehicles that have no page, keyed by unit id
local VehicleData = Lua.import('Module:VehiclePoolTable/Data', {loadData = true})
---named pool versions, used with |pool=
local Pools = Lua.import('Module:VehiclePoolTable/Pools', {loadData = true})

local Html = Lua.import('Module:Widget/Html')
local Image = Lua.import('Module:Widget/Image/Icon/Image')
local Link = Lua.import('Module:Widget/Basic/Link')
local TableWidgets = Lua.import('Module:Widget/Table2/All')
local WidgetUtil = Lua.import('Module:Widget/Util')

local DEFAULT_THUMB_SIZE = 'x60px'
local DEFAULT_PER_ROW = 6
local PLACEHOLDER_IMAGE = 'MapImagePlaceholder.jpg'
local LPDB_BATCH = 50

local AVAILABLE_NATIONS = {'us', 'germany', 'ussr', 'britain', 'japan', 'china', 'italy', 'france', 'sweden', 'israel'}

---@class WarThunderPoolVehicle
---@field unitId string
---@field index integer
---@field displayName string?
---@field pageName string?
---@field image string?
---@field br number?

---@class VehiclePoolTable
---@operator call(Frame): VehiclePoolTable
---@field config table
---@field nations {nation: string, vehicles: WarThunderPoolVehicle[]}[]
local VehiclePoolTable = Class.new(function(self, frame)
	local args = Arguments.getArgs(frame)
	self.config = {
		title = args.title,
		note = args.note,
		size = args.size or DEFAULT_THUMB_SIZE,
		perRow = math.max(1, tonumber(args.perrow) or DEFAULT_PER_ROW),
		sort = args.sort,
		showBr = Logic.readBool(args.br),
		collapsed = Logic.readBool(args.collapsed),
	}
	self.nations = self:_readNations(args, self._readPool(args.pool))
end)

---@param frame Frame
---@return VNode?
function VehiclePoolTable.run(frame)
	return VehiclePoolTable(frame):display()
end

---A pool version with the nations of its `base` version that it does not list itself.
---@param name string?
---@return table
function VehiclePoolTable._readPool(name)
	if Logic.isEmpty(name) then
		return {}
	end
	local pool = Pools[name]
	assert(pool, 'Unknown vehicle pool "' .. name .. '" (see Module:VehiclePoolTable/Pools)')
	if not pool.base then
		return pool
	end
	local base = VehiclePoolTable._readPool(pool.base)
	return Table.map(AVAILABLE_NATIONS, function(index, nation)
		return nation, pool[nation] or base[nation]
	end)
end

---@private
---@param args table
---@param pool table
---@return {nation: string, vehicles: WarThunderPoolVehicle[]}[]
function VehiclePoolTable:_readNations(args, pool)
	local nations = Array.map(AVAILABLE_NATIONS, function(nation)
		-- a nation given on the page replaces the pool's
		local list = args[nation] or pool[nation]
		local entries = Array.filter(Array.parseCommaSeparatedString(list), Logic.isNotEmpty)
		return {
			nation = nation,
			vehicles = Array.map(entries, function(entry, index)
				-- `unit_id=Name` overrides the name
				local unitId, displayName = entry:match('^(.-)%s*=%s*(.+)$')
				return {unitId = unitId or entry, displayName = displayName, index = index}
			end),
		}
	end)
	nations = Array.filter(nations, function(group) return #group.vehicles > 0 end)

	self:_fillVehicleData(Array.flatMap(nations, function(group) return group.vehicles end))

	Array.forEach(nations, function(group)
		Array.sortInPlaceBy(group.vehicles, function(vehicle)
			if self.config.sort == 'br' then
				return {vehicle.br or math.huge, vehicle.index}
			end
			return {vehicle.index}
		end, Array.lexicalCompare)
	end)

	return nations
end

---Vehicle pages are named after the unit id (`f_15e` -> [[F 15e]]) and store
---their infobox data as `vehicle` datapoints (Module:Infobox/Unit/Custom).
---@private
---@param vehicles WarThunderPoolVehicle[]
function VehiclePoolTable:_fillVehicleData(vehicles)
	local pages = {}
	for start = 1, #vehicles, LPDB_BATCH do
		local pageNames = Array.map(Array.sub(vehicles, start, start + LPDB_BATCH - 1), function(vehicle)
			return '[[pagename::' .. Page.pageifyLink(vehicle.unitId) .. ']]'
		end)
		Array.forEach(mw.ext.LiquipediaDB.lpdb('datapoint', {
			conditions = '[[type::vehicle]] AND (' .. table.concat(pageNames, ' OR ') .. ')',
			query = 'name, pagename, image, extradata',
			limit = LPDB_BATCH,
		}), function(page)
			pages[page.pagename] = page
		end)
	end

	Array.forEach(vehicles, function(vehicle)
		local page = pages[Page.pageifyLink(vehicle.unitId)]
		local data = VehicleData[vehicle.unitId] or {}

		if page then
			local extradata = Json.parseIfString(page.extradata) or {}
			vehicle.pageName = page.pagename
			vehicle.displayName = vehicle.displayName or Logic.nilIfEmpty(page.name)
			vehicle.image = Logic.nilIfEmpty(page.image)
			vehicle.br = tonumber(extradata.battlerating)
		end

		vehicle.displayName = vehicle.displayName or data.name or vehicle.unitId
		vehicle.image = vehicle.image or data.image or VehiclePoolTable._defaultImage(vehicle.unitId)
		vehicle.br = vehicle.br or tonumber(data.br)

		if not vehicle.image then
			mw.ext.TeamLiquidIntegration.add_category('Pages with vehicles without image in VehiclePoolTable')
		end
	end)
end

---@param unitId string
---@return string?
function VehiclePoolTable._defaultImage(unitId)
	local file = unitId .. '.png'
	local title = mw.title.new(file, 'File')
	if title and title.file.exists then
		return file
	end
end

---@return VNode?
function VehiclePoolTable:display()
	if Logic.isEmpty(self.nations) then
		return
	end

	local perRow = self.config.perRow

	return TableWidgets.Table{
		title = self.config.title,
		sortable = false,
		tableClasses = self.config.collapsed and {'collapsible', 'collapsed'} or nil,
		css = {width = 'unset'},
		columns = WidgetUtil.collect(
			{align = 'left'},
			Array.rep({
				align = 'center',
				css = {
					['min-width'] = '5.5rem',
					['padding-left'] = '0.125rem',
					['padding-right'] = '0.125rem',
				},
			}, perRow)
		),
		children = TableWidgets.TableBody{
			children = Array.flatMap(self.nations, function(group)
				return self:_nationRows(group, perRow)
			end),
		},
		footer = self.config.note,
	}
end

---@private
---@param group {nation: string, vehicles: WarThunderPoolVehicle[]}
---@param perRow integer
---@return VNode[]
function VehiclePoolTable:_nationRows(group, perRow)
	local rowCount = math.ceil(#group.vehicles / perRow)

	return Array.mapRange(1, rowCount, function(rowIndex)
		local vehicles = Array.sub(group.vehicles, (rowIndex - 1) * perRow + 1, rowIndex * perRow)
		local cells = Array.mapRange(1, perRow, function(column)
			local vehicle = vehicles[column]
			return TableWidgets.Cell{children = vehicle and self:_vehicleDisplay(vehicle) or nil}
		end)

		if rowIndex == 1 then
			table.insert(cells, 1, TableWidgets.CellHeader{
				rowspan = rowCount > 1 and rowCount or nil,
				children = {
					Flags.Icon{flag = group.nation, shouldLink = false},
					' ',
					Flags.CountryName{flag = group.nation},
				},
			})
		end

		return TableWidgets.Row{children = cells}
	end)
end

---@private
---@param vehicle WarThunderPoolVehicle
---@return VNode[]
function VehiclePoolTable:_vehicleDisplay(vehicle)
	return WidgetUtil.collect(
		Html.Div{children = Image{
			imageLight = vehicle.image or PLACEHOLDER_IMAGE,
			link = vehicle.pageName or '',
			size = self.config.size,
			alt = vehicle.displayName,
		}},
		Html.Div{children = vehicle.pageName
			and Link{link = vehicle.pageName, children = vehicle.displayName}
			or vehicle.displayName
		},
		self.config.showBr and vehicle.br and Html.Div{
			css = {['font-size'] = '85%'},
			children = 'BR ' .. string.format('%.1f', vehicle.br),
		} or nil
	)
end

return VehiclePoolTable
