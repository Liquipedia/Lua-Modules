---
-- @Liquipedia
-- page=Module:Features/InfoCard/Components/DataDisplay
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Component = Lua.import('Module:Widget/Component')
local Html = Lua.import('Module:Widget/Html')
local WidgetUtil = Lua.import('Module:Widget/Util')

---@param props {items: Renderable[], info: (Renderable|Renderable[]), inline: boolean?}
---@return VNode
local function DataDisplay(props)
	return Html.Div{
		css = {padding = '0.125rem 0.5rem'},
		children = WidgetUtil.collect(
			Html.B{children = props.info},
			props.inline and '&nbsp;' or Html.Br{},
			props.items
		)
	}
end

return Component.component(DataDisplay)
