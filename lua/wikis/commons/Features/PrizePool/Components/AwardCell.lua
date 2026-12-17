---
-- @Liquipedia
-- page=Module:Features/PrizePool/Components/AwardCell
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')

local ReferenceTag = Lua.import('Module:Widget/ReferenceTag')
local TableWidgets = Lua.import('Module:Widget/Table2/All')
local WidgetUtil = Lua.import('Module:Widget/Util')

--- A plain function rather than a component: the table row reads the cell's rowspan.
---@param props {award: string, references: {name: string?, content: string}[]?, rowspan: integer}
---@return VNode
return function(props)
	local frame = mw.getCurrentFrame()

	return TableWidgets.Cell{
		children = WidgetUtil.collect(props.award, Array.map(props.references or {}, function(reference)
			return ReferenceTag{frame = frame, name = reference.name, children = reference.content}
		end)),
		classes = {'prizepooltable-place'},
		rowspan = props.rowspan,
	}
end
