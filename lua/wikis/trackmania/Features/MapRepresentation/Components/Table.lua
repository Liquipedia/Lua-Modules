---
-- @Liquipedia
-- page=Module:Features/MapRepresentation/Components/Table
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local MathUtil = Lua.import('Module:MathUtil')

local Component = Lua.import('Module:Widget/Component')
local Html = Lua.import('Module:Widget/Html')
local TableWidgets = Lua.import('Module:Widget/Table2/All')

---@param props MapRepresentationTableProps
---@return VNode
local function MapRepresentationTable(props)
	local rows = Array.map(props.maps, function(map)
		return TableWidgets.Row{children = {
			TableWidgets.Cell{children = map.rank},
			TableWidgets.Cell{children = map.name},
			TableWidgets.Cell{
				attributes = {['data-sort-value'] = map.percent},
				children = string.format('%d (%s)', map.count, MathUtil.formatPercentage(map.percent / 100)),
			},
		}}
	end)

	Array.appendWith(rows, TableWidgets.Row{
		classes = {'sortbottom'},
		children = {
			TableWidgets.Cell{},
			TableWidgets.Cell{children = 'Total'},
			TableWidgets.Cell{children = props.total},
		},
	})

	return Html.Div{classes = {'table-responsive'}, children = {
		TableWidgets.Table{
			sortable = true,
			columns = {
				{align = 'left'},
				{align = 'left'},
				{align = 'right', sortType = 'number', css = {['padding-left'] = '0.75em'}},
			},
			children = {
				TableWidgets.TableHeader{children = {
					TableWidgets.CellHeader{children = '#'},
					TableWidgets.CellHeader{children = 'Map'},
					TableWidgets.CellHeader{children = 'Representation'},
				}},
				TableWidgets.TableBody{children = rows},
			},
		},
	}}
end

return Component.component(MapRepresentationTable)
