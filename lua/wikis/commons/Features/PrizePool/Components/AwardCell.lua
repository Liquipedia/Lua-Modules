---
-- @Liquipedia
-- page=Module:Features/PrizePool/Components/AwardCell
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Logic = Lua.import('Module:Logic')

local ReferenceTag = Lua.import('Module:Widget/ReferenceTag')
local TableWidgets = Lua.import('Module:Widget/Table2/All')

--- A plain function rather than a component: the table row reads the cell's rowspan.
---@param props {award: string, references: {name: string?, content: string}[]?, rowspan: integer}
---@return VNode
return function(props)
	---@type Renderable|Renderable[]
	local children = props.award
	if Logic.isNotEmpty(props.references) then
		local frame = mw.getCurrentFrame()
		children = Array.extend(props.award, Array.map(props.references, function(reference)
			return ReferenceTag{frame = frame, name = reference.name, children = reference.content}
		end))
	end

	return TableWidgets.Cell{
		children = children,
		classes = {'prizepooltable-place'},
		rowspan = props.rowspan,
	}
end
