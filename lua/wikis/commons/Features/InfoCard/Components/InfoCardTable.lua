---
-- @Liquipedia
-- page=Module:Features/InfoCard/Components/InfoCardTable
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local FnUtil = Lua.import('Module:FnUtil')

local Component = Lua.import('Module:Widget/Component')
local Slider = Lua.import('Module:Widget/Basic/Slider')
local TableWidgets = Lua.import('Module:Widget/Table2/All')

---@param props{datas: {title: string, value: string[]}[]}
---@return Renderable
local function InfoCardTable(props)
	local maxNumberOfValues = Array.max(Array.map(props.datas, function(data)
		return #data.value
	end))

	---@param level integer
	---@param data {title: string, value: string[]}
	---@return VNode
	local function makeRow(level, data)
		return TableWidgets.Row{
			children = {
				TableWidgets.CellHeader{children = data.title},
				TableWidgets.Cell{children = data.value[level]},
			}
		}
	end

	---@param level integer
	---@return VNode
	local function makeTable(level)
		return TableWidgets.Table{
			css = {
				width = '100%',
				margin = '0.5rem',
			},
			children = TableWidgets.TableBody{
				children = Array.map(props.datas, FnUtil.curry(makeRow, level))
			}
		}
	end

	if maxNumberOfValues <= 1 then
		return makeTable(1)
	end

	return Slider{
		min = 1,
		max = maxNumberOfValues,
		step = 1,
		defaultValue = 1,
		id = 'level',
		title = function(level)
			return 'Level ' .. level
		end,
		childrenAtValue = makeTable,
	}
end

return Component.component(InfoCardTable)
