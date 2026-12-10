---
-- @Liquipedia
-- page=Module:MatchFormatTable
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Arguments = Lua.import('Module:Arguments')
local Table = Lua.import('Module:Table')

local TableWidgets = Lua.import('Module:Widget/Table2/All')

local MatchFormatTable = {}

---@param frame Frame|table
---@return VNode
function MatchFormatTable.run(frame)
	local args = Arguments.getArgs(frame)

	local headerCells, modeCells, bestofCells = {}, {}, {}
	for _, mode, setIndex in Table.iter.pairsByPrefix(args, 'setMode') do
		local bestof = assert(args['setBestof' .. setIndex], '|setBestof' .. setIndex .. '= not specified')
		table.insert(headerCells, TableWidgets.CellHeader{children = 'Set ' .. setIndex})
		table.insert(modeCells, TableWidgets.Cell{children = mode})
		table.insert(bestofCells, TableWidgets.Cell{children = 'Best of ' .. bestof})
	end

	return TableWidgets.Table{
		title = assert(args.title, '|title= not specified'),
		children = {
			TableWidgets.TableHeader{
				children = TableWidgets.Row{children = headerCells}
			},
			TableWidgets.TableBody{
				children = {
					TableWidgets.Row{children = modeCells},
					TableWidgets.Row{children = bestofCells},
				},
			},
		}
	}
end

return MatchFormatTable
