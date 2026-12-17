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

local Component = Lua.import('Module:Widget/Component')
local Html = Lua.import('Module:Widget/Html')
local TableWidgets = Lua.import('Module:Widget/Table2/All')
local WidgetUtil = Lua.import('Module:Widget/Util')

local DASH = '&#045;'

-- Alignment for the fixed (non-prize) columns; prize columns carry their own alignment.
local PLACE_COLUMN_ALIGN = 'center'
local OPPONENT_COLUMN_ALIGN = 'left'

local TableCell = TableWidgets.Cell
local TableCellHeader = TableWidgets.CellHeader
local TableRow = TableWidgets.Row

---@param align ('left'|'right'|'center')?
---@return VNode<Table2CellProps>
local function emptyCell(align)
	return TableCell{children = {DASH}, align = align}
end

---@param cell VNode
---@param toggleIndex integer?
local function tagCurrencyColumn(cell, toggleIndex)
	if not toggleIndex then
		return
	end
	cell.props.attributes = cell.props.attributes or {}
	cell.props.attributes['data-toggle-area-content'] = toggleIndex
end

---@param isAward boolean?
---@param columns PrizePoolTableColumn[]
---@return VNode
local function headerRow(isAward, columns)
	local children = {
		TableCellHeader{children = {isAward and 'Award' or 'Place'}, align = PLACE_COLUMN_ALIGN},
		TableCellHeader{children = {'Participant'}, classes = {'prizepooltable-col-team'}, align = OPPONENT_COLUMN_ALIGN},
	}

	local previousOfType = {}
	for _, column in ipairs(columns) do
		local prize = column.prize
		if not column.mergeDisplayColumns or not previousOfType[prize.type] then
			local cell = column.headerDisplay(prize.data)
			cell.props.align = cell.props.align or column.align
			tagCurrencyColumn(cell, column.toggleIndex)
			table.insert(children, cell)
			previousOfType[prize.type] = cell
		end
	end

	return TableRow{classes = {'prizepooltable-header'}, children = children}
end

---@param columns PrizePoolTableColumn[]
---@param rewards table<string, any>
---@return VNode[]
local function opponentPrizeCells(columns, rewards)
	local previousOfPrizeType = {}
	local prizeCells = Array.map(columns, function(column)
		local prize = column.prize
		local reward = rewards[prize.id]
		local cell = reward and column.rowDisplay(prize.data, reward) or TableCell{}
		cell.props.align = cell.props.align or column.align
		tagCurrencyColumn(cell, column.toggleIndex)

		local lastCellOfType = previousOfPrizeType[prize.type]
		if lastCellOfType and column.mergeDisplayColumns then
			if Logic.isNotEmpty(lastCellOfType.props.children) and Logic.isNotEmpty(cell.props.children) then
				table.insert(lastCellOfType.props.children, Html.Hr{css = {width = '100%'}})
			end
			Array.extendWith(lastCellOfType.props.children, cell.props.children)
			return nil
		end

		previousOfPrizeType[prize.type] = cell
		return cell
	end)

	return Array.map(prizeCells, function(cell)
		---@cast cell -nil
		if Logic.isNotEmpty(cell.props.children) then
			return cell
		end
		-- Keep the currency toggle attribute so the empty cell hides with its column.
		local emptyPrizeCell = emptyCell(cell.props.align)
		emptyPrizeCell.props.attributes = cell.props.attributes
		return emptyPrizeCell
	end)
end

---@param columns PrizePoolTableColumn[]
---@param placement PrizePoolTablePlacement
---@return VNode[]
local function placementRows(columns, placement)
	local opponents = placement.opponents

	-- prizeMatrix[opponentIndex] = {cell, …} in display column order
	local prizeMatrix = Array.map(opponents, function(opponent)
		return opponentPrizeCells(columns, opponent.rewards)
	end)

	-- Vertically merge consecutive equal prize cells per column: the first cell of
	-- each run spans the run, the rest are dropped (tracked by cell identity).
	local numCols = prizeMatrix[1] and #prizeMatrix[1] or 0
	local omittedCells = {}
	for col = 1, numCols do
		local columnCells = Array.map(prizeMatrix, function(row) return row[col] end)
		local runs = Array.groupAdjacentBy(columnCells, function(cell)
			return cell.props.children
		end, Table.deepEquals)
		Array.forEach(runs, function(run)
			if #run <= 1 then
				return
			end
			run[1].props.rowspan = #run
			Array.forEach(Array.sub(run, 2), function(cell)
				omittedCells[cell] = true
			end)
		end)
	end

	return Array.map(opponents, function(opponent, opponentIndex)
		local opponentCell = TableCell{
			children = {OpponentDisplay.BlockOpponent{
				opponent = opponent.opponentData,
				showPlayerTeam = true,
			}},
			classes = {'prizepooltable-col-team'},
			align = OPPONENT_COLUMN_ALIGN,
			nowrap = false,
		}
		local prizeCells = Array.filter(prizeMatrix[opponentIndex], function(cell)
			return not omittedCells[cell]
		end)

		return TableRow{
			children = WidgetUtil.collect(
				opponentIndex == 1 and placement.placeCell or nil,
				opponentCell,
				prizeCells
			),
			classes = {placement.backgroundClass},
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
	return TableWidgets.Table{
		classes = {'prizepool-table-wrapper'},
		tableClasses = {
			'prizepooltable',
			'prizepooltable-' .. (props.isAward and 'award' or 'placement'),
		},
		collapseAfter = props.collapseAfter,
		expandText = props.collapseText and props.collapseText.opentext or nil,
		collapseText = props.collapseText and props.collapseText.closetext or nil,
		children = {
			TableWidgets.TableHeader{children = {headerRow(props.isAward, props.columns)}},
			TableWidgets.TableBody{children = Array.flatMap(props.placements, function(placement)
				return placementRows(props.columns, placement)
			end)},
		},
	}
end

return Component.component(PrizePoolTable)
