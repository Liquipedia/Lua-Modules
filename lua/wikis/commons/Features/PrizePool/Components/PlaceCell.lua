---
-- @Liquipedia
-- page=Module:Features/PrizePool/Components/PlaceCell
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Html = Lua.import('Module:Widget/Html')
local TableWidgets = Lua.import('Module:Widget/Table2/All')

--- A plain function rather than a component: the table row reads the cell's rowspan.
---@param props {placeDisplay: string?, badgeClass: string?, rowspan: integer}
---@return VNode
return function(props)
	local content = props.badgeClass
		and Html.Span{classes = {'prizepooltable-badge', props.badgeClass}, children = props.placeDisplay}
		or props.placeDisplay

	return TableWidgets.Cell{
		children = {content},
		classes = {'prizepooltable-place'},
		rowspan = props.rowspan,
	}
end
