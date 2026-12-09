---
-- @Liquipedia
-- page=Module:Features/InfoCard/Components/Description
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Logic = Lua.import('Module:Logic')

local Component = Lua.import('Module:Widget/Component')
local Html = Lua.import('Module:Widget/Html')

local DataFields = Lua.import('Module:Features/InfoCard/Components/DataFields')

---@param props{description: string?, dataFields: {items: Renderable[], info: (Renderable|Renderable[])}[]?,
---dataFieldBreaksLine: boolean?}
---@return Renderable?
local function Description(props)
	if Logic.isEmpty(props.dataFields) then
		return props.description
	end

	return Html.Div{
		css = {
			flex = '1 1 auto',
		},
		children = {
			DataFields{dataFields = props.dataFields, dataFieldBreaksLine = props.dataFieldBreaksLine},
			Html.Hr{},
			Html.Div{
				--padding-top:6px; border-top-width:1px; border-top-style:solid;
				css = {

				},
				children = props.description,
			}
		},
	}
end

return Component.component(Description)
