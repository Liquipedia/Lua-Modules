---
-- @Liquipedia
-- page=Module:Features/FactionStatistics/Components/SimplePlayerTable
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')

local Component = Lua.import('Module:Widget/Component')
local Html = Lua.import('Module:Widget/Html')
local TableWidgets = Lua.import('Module:Widget/Table2/All')
local WidgetUtil = Lua.import('Module:Widget/Util')

local MatchupDisplay = Lua.import('Module:Features/FactionStatistics/Components/MatchupDisplay')

local SUM_ABBR = Html.Abbr{title = 'Sum of', children = 'Σ'}

---@param props FactionStatisticsSimplePlayerTableProps
---@return VNode
local function SimplePlayerTable(props)
	local rows = Array.map(props.order, function(key)
		local matchupData = props.data[key]
		if not matchupData or (matchupData.w + matchupData.l == 0) then return end
		return TableWidgets.Row{
			children = WidgetUtil.collect(
				TableWidgets.Cell{children = props.display(key)},
				MatchupDisplay(matchupData)
			)
		}
	end)

	return TableWidgets.Table{
		sortable = false,
		caption = props.title,
		columns = WidgetUtil.collect(
			{align = 'left'},
			Array.rep({align = 'right'}, 4)
		),
		children = {
			TableWidgets.Row{children = {
				TableWidgets.CellHeader{children = ''},
				TableWidgets.CellHeader{children = SUM_ABBR},
				TableWidgets.CellHeader{children = 'W'},
				TableWidgets.CellHeader{children = 'L'},
				TableWidgets.CellHeader{children = '%'}
			}},
			TableWidgets.TableBody{children = rows},
		},
	}
end

return Component.component(SimplePlayerTable)
