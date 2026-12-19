---
-- @Liquipedia
-- page=Module:Features/FactionStatistics/Components/PlayerMapTable
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Faction = Lua.import('Module:Faction')
local Table = Lua.import('Module:Table')

local Component = Lua.import('Module:Widget/Component')
local Link = Lua.import('Module:Widget/Basic/Link')
local Html = Lua.import('Module:Widget/Html')
local TableWidgets = Lua.import('Module:Widget/Table2/All')
local WidgetUtil = Lua.import('Module:Widget/Util')

local MatchupDisplay = Lua.import('Module:Features/FactionStatistics/Components/MatchupDisplay')

local SUM_ABBR = Html.Abbr{title = 'Sum of', children = 'Σ'}

---@param props FactionStatisticsPlayerMapTableProps
---@return Renderable
local function PlayerMapTable(props)
	local data = props.data
	local factionOrder = Array.filter(props.order, function (key)
		local factionData = data.total[key]
		return factionData.w + factionData.l > 0
	end)

	---@param key string
	---@return Renderable
	local factionHeader = function(key)
		local display = key == 'total' and 'vs. All' or {
			'vs. ',
			Faction.Icon{faction = key},
		}
		return TableWidgets.CellHeader{children = display, colspan = 4, align = 'center'}
	end

	local header = {
		TableWidgets.Row{
			children = WidgetUtil.collect(
				TableWidgets.CellHeader{children = 'Maps', rowspan = 2, align = 'center'},
				Array.map(factionOrder, factionHeader)
			)
		},
		TableWidgets.Row{
			children = WidgetUtil.collect(Array.rep({
				TableWidgets.CellHeader{children = SUM_ABBR},
				TableWidgets.CellHeader{children = 'W'},
				TableWidgets.CellHeader{children = 'L'},
				TableWidgets.CellHeader{children = '%'}
			}, #factionOrder)),
		},
	}

	---@param rowData table<string, {w: integer, l: integer}>
	---@param mapDisplay Renderable
	---@return Renderable
	local makeRow = function(rowData, mapDisplay)
		return TableWidgets.Row{
			children = WidgetUtil.collect(
				TableWidgets.Cell{children = mapDisplay},
				Array.flatMap(factionOrder, function(key)
					return MatchupDisplay(rowData[key])
				end)
			)
		}
	end

	local rows = {makeRow(Table.extract(data, 'total'), 'Overall')}
	for map, rowData in Table.iter.spairs(data) do
		table.insert(rows, makeRow(rowData, Link{link = map}))
	end

	return TableWidgets.Table{
		sortable = false,
		caption = 'Map statistics',
		columns = WidgetUtil.collect(
			{align = 'left'},
			Array.rep({align = 'right'}, 4 * #factionOrder)
		),
		children = WidgetUtil.collect(
			header,
			TableWidgets.TableBody{children = rows}
		),
	}
end

return Component.component(PlayerMapTable)
