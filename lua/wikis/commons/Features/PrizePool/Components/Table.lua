---
-- @Liquipedia
-- page=Module:Features/PrizePool/Components/Table
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Logic = Lua.import('Module:Logic')
local Table = Lua.import('Module:Table')

local OpponentDisplay = Lua.import('Module:OpponentDisplay/Custom')
local PlacementInfo = Lua.import('Module:Placement')

local Component = Lua.import('Module:Widget/Component')
local Html = Lua.import('Module:Widget/Html')
local TableWidgets = Lua.import('Module:Widget/Table2/All')
local WidgetUtil = Lua.import('Module:Widget/Util')

local DASH = '&#045;'

local OPPONENT_COLUMN_INDEX = 2
local FIRST_PRIZE_COLUMN_INDEX = 3

local TableCell = TableWidgets.Cell
local TableCellHeader = TableWidgets.CellHeader
local TableRow = TableWidgets.Row

---@class PrizePoolDisplayColumn
---@field columns PrizePoolTableColumn[] prize columns shown in this table column
---@field columnIndex integer

--- Groups the prize columns into table columns: prize types that merge their columns share one.
---@param columns PrizePoolTableColumn[]
---@return PrizePoolDisplayColumn[]
local function displayColumns(columns)
	local result = {}
	local mergedByType = {}
	for _, column in ipairs(columns) do
		local prizeType = column.prize.type
		if column.mergeDisplayColumns and mergedByType[prizeType] then
			table.insert(mergedByType[prizeType].columns, column)
		else
			local displayColumn = {columns = {column}, columnIndex = FIRST_PRIZE_COLUMN_INDEX + #result}
			table.insert(result, displayColumn)
			if column.mergeDisplayColumns then
				mergedByType[prizeType] = displayColumn
			end
		end
	end
	return result
end

--- Column definitions of the table: alignment and currency toggle area of the prize columns.
---@param prizeColumns PrizePoolDisplayColumn[]
---@return Table2ColumnDef[]
local function columnDefinitions(prizeColumns)
	return Array.extend(
		{{}, {align = 'left'}},
		Array.map(prizeColumns, function(displayColumn)
			local column = displayColumn.columns[1]
			return {
				align = column.align,
				attributes = column.toggleIndex and {['data-toggle-area-content'] = column.toggleIndex} or nil,
			}
		end)
	)
end

---@param isAward boolean?
---@param prizeColumns PrizePoolDisplayColumn[]
---@return VNode
local function headerRow(isAward, prizeColumns)
	return TableRow{classes = {'prizepooltable-header'}, children = WidgetUtil.collect(
		TableCellHeader{children = isAward and 'Award' or 'Place', align = 'center'},
		TableCellHeader{children = 'Participant'},
		Array.map(prizeColumns, function(displayColumn)
			local column = displayColumn.columns[1]
			return column.headerDisplay(column.prize.data)
		end)
	)}
end

--- The content of an opponent's cell in a table column, joining merged prize columns with a line.
---@param displayColumn PrizePoolDisplayColumn
---@param rewards table<string, any>
---@return Renderable[]
local function prizeCellContent(displayColumn, rewards)
	local content = {}
	for _, column in ipairs(displayColumn.columns) do
		local reward = rewards[column.prize.id]
		local cellContent = reward and column.rowDisplay(column.prize.data, reward) or {}
		if Logic.isNotEmpty(content) and Logic.isNotEmpty(cellContent) then
			table.insert(content, Html.Hr{css = {width = '100%'}})
		end
		Array.extendWith(content, cellContent)
	end
	return Logic.isNotEmpty(content) and content or {DASH}
end

--- The row background of a placement's place or special status; award tables have none.
---@param isAward boolean?
---@param placement PrizePoolTablePlacement
---@return string?
local function backgroundClass(isAward, placement)
	if isAward then
		return nil
	end
	local statusName = placement.statusName
	return PlacementInfo.getBgClass{placement = statusName and statusName:lower() or placement.placeStart}
end

---@param isAward boolean?
---@param prizeColumns PrizePoolDisplayColumn[]
---@param placement PrizePoolTablePlacement
---@return VNode[]
local function placementRows(isAward, prizeColumns, placement)
	local opponents = placement.opponents

	-- Cells of each table column, one per opponent; consecutive equal cells merge into the first,
	-- which spans them.
	local cellsByColumn = Array.map(prizeColumns, function(displayColumn)
		local contents = Array.map(opponents, function(opponent)
			return prizeCellContent(displayColumn, opponent.rewards)
		end)
		local cells = {}
		local opponentIndex = 1
		Array.forEach(Array.groupAdjacentBy(contents, function(content) return content end, Table.deepEquals),
			function(run)
				cells[opponentIndex] = TableCell{
					children = run[1],
					columnIndex = displayColumn.columnIndex,
					rowspan = #run > 1 and #run or nil,
				}
				opponentIndex = opponentIndex + #run
			end
		)
		return cells
	end)

	return Array.map(opponents, function(opponent, opponentIndex)
		return TableRow{
			children = WidgetUtil.collect(
				opponentIndex == 1 and placement.placeCell or nil,
				TableCell{
					children = OpponentDisplay.BlockOpponent{
						opponent = opponent.opponentData,
						showPlayerTeam = true,
					},
					classes = {'prizepooltable-col-team'},
					columnIndex = OPPONENT_COLUMN_INDEX,
					nowrap = false,
				},
				Array.map(cellsByColumn, function(cells) return cells[opponentIndex] end)
			),
			classes = {backgroundClass(isAward, placement)},
		}
	end)
end

---@class PrizePoolTableProps
---@field isAward boolean?
---@field columns PrizePoolTableColumn[]
---@field placements PrizePoolTablePlacement[]
---@field collapseAfter integer? number of rows shown above the collapse toggle
---@field collapseText {opentext: string, closetext: string}?

---@param props PrizePoolTableProps
---@return VNode
local function PrizePoolTable(props)
	local prizeColumns = displayColumns(props.columns)

	return TableWidgets.Table{
		classes = {'prizepool-table-wrapper'},
		tableClasses = {
			'prizepooltable',
			'prizepooltable-' .. (props.isAward and 'award' or 'placement'),
		},
		columns = columnDefinitions(prizeColumns),
		collapseAfter = props.collapseAfter,
		expandText = props.collapseText and props.collapseText.opentext or nil,
		collapseText = props.collapseText and props.collapseText.closetext or nil,
		children = {
			TableWidgets.TableHeader{children = {headerRow(props.isAward, prizeColumns)}},
			TableWidgets.TableBody{children = Array.flatMap(props.placements, function(placement)
				return placementRows(props.isAward, prizeColumns, placement)
			end)},
		},
	}
end

return Component.component(PrizePoolTable)
