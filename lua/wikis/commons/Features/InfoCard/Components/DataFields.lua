---
-- @Liquipedia
-- page=Module:Features/InfoCard/Components/DataFields
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Logic = Lua.import('Module:Logic')

local Component = Lua.import('Module:Widget/Component')
local Html = Lua.import('Module:Widget/Html')
local WidgetUtil = Lua.import('Module:Widget/Util')

---@param props{dataFields: {items: Renderable[], info: (Renderable|Renderable[])}[], dataFieldBreaksLine: boolean?}
---@return Renderable[]?
local function DataFields(props)
	if Logic.isEmpty(props.dataFields) then
		return
	end

	return Html.Div{
		css = {
			display = 'flex',
			['flex-wrap'] = 'wrap',
			['column-gap'] = '1rem',
			['row-gap'] = '0.125rem',
			['font-size'] = '0.9em',
			['margin-bottom'] = '0.25rem',
		},
		children = Array.map(props.dataFields, function(dataField)
			return Html.Div{
				children = WidgetUtil.collect(
					Html.B{children = dataField.info},
					props.dataFieldBreaksLine and Html.Br{} or '&nbsp;',
					dataField.items
				)
			}
		end)
	}
end

return Component.component(DataFields)
