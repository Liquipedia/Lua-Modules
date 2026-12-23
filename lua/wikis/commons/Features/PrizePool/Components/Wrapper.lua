---
-- @Liquipedia
-- page=Module:Features/PrizePool/Components/Wrapper
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Component = Lua.import('Module:Widget/Component')
local Html = Lua.import('Module:Widget/Html')
local WidgetUtil = Lua.import('Module:Widget/Util')

---@param props {summary: Renderable?, table: Renderable, adjacentContent: Renderable?, exchangeInfo: Renderable?}
---@return VNode
local function PrizePoolWrapper(props)
	return Html.Div{
		classes = {'prizepool-section-wrapper'},
		children = WidgetUtil.collect(
			props.summary,
			Html.Div{
				classes = {'prizepool-section-tables'},
				children = WidgetUtil.collect(props.table, props.adjacentContent)
			},
			props.exchangeInfo
		)
	}
end

return Component.component(PrizePoolWrapper)
