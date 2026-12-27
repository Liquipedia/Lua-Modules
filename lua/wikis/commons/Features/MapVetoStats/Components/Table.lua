---
-- @Liquipedia
-- page=Module:Features/MapVetoStats/Components/Table
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Logic = Lua.import('Module:Logic')
local MathUtil = Lua.import('Module:MathUtil')
local OpponentDisplay = Lua.import('Module:OpponentDisplay/Custom')

local Component = Lua.import('Module:Widget/Component')
local Html = Lua.import('Module:Widget/Html')
local Link = Lua.import('Module:Widget/Basic/Link')
local TableWidgets = Lua.import('Module:Widget/Table2/All')
local WidgetUtil = Lua.import('Module:Widget/Util')

local DASH = '–'

---@param parts string[]
---@return Renderable?
local function smallLine(parts)
	if Logic.isEmpty(parts) then
		return nil
	end
	return Html.Div{
		css = {['font-size'] = '75%', opacity = '0.85'},
		children = table.concat(parts, ' · '),
	}
end

--- One cell: wins-losses and win rate on a map, then the own / opponent / decider split.
--- Returns the Table2 cell directly, so the row applies the column settings to it.
---@param cell MapVetoStatsCellData?
---@return Renderable
local function mapCell(cell)
	if not cell then
		return TableWidgets.Cell{
			attributes = {['data-sort-value'] = -1},
			children = Html.Span{css = {opacity = '0.4'}, children = DASH},
		}
	end

	local percentage = MathUtil.formatPercentage(cell.winRate)

	-- own / opp on one line, the decider on its own line below
	local pickSplit, deciderSplit = {}, {}
	Array.forEach(cell.splits, function(split)
		table.insert(split.isDecider and deciderSplit or pickSplit, split.short .. ' ' .. split.record)
	end)
	local tooltip = Array.map(cell.splits, function(split)
		return split.record .. ' ' .. split.long
	end)

	return TableWidgets.Cell{
		classes = {cell.wins > cell.losses and 'bg-win' or cell.wins < cell.losses and 'bg-down' or 'bg-draw'},
		attributes = {
			['data-sort-value'] = cell.winRate * 1000 + cell.gamesPlayed,
			title = cell.record .. ' (' .. percentage .. '): ' .. table.concat(tooltip, ', '),
		},
		children = WidgetUtil.collect(
			Html.Div{children = {
				Html.B{children = cell.record},
				Html.Span{css = {['font-size'] = '85%', opacity = '0.8'}, children = ' (' .. percentage .. ')'},
			}},
			smallLine(pickSplit),
			smallLine(deciderSplit)
		),
	}
end

--- One row per opponent, one column per map.
---@param props MapVetoStatsTableData
---@return Renderable
local MapVetoStatsTable = function(props)
	return TableWidgets.Table{
		sortable = true,
		columns = WidgetUtil.collect(
			{align = 'left'},
			Array.map(props.maps, function()
				return {align = 'center'}
			end)
		),
		children = {
			TableWidgets.TableHeader{children = {
				TableWidgets.Row{children = WidgetUtil.collect(
					TableWidgets.CellHeader{children = 'Opponent'},
					Array.map(props.maps, function(map)
						return TableWidgets.CellHeader{children = Link{link = map, children = map}}
					end)
				)},
			}},
			TableWidgets.TableBody{children = Array.map(props.rows, function(row)
				return TableWidgets.Row{children = WidgetUtil.collect(
					TableWidgets.Cell{children = OpponentDisplay.InlineOpponent{opponent = row.opponent}},
					Array.map(props.maps, function(map)
						return mapCell(row.cells[map])
					end)
				)}
			end)},
		},
	}
end

return Component.component(MapVetoStatsTable)
