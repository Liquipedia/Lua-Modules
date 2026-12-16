---
-- @Liquipedia
-- page=Module:Widget/Ratings/GraphToggle
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Icon = Lua.import('Module:Icon')

local Component = Lua.import('Module:Widget/Component')
local RatingsContexts = Lua.import('Module:Widget/Contexts/Ratings')
local Html = Lua.import('Module:Widget/Html')

--- Button that opens the GraphRow with the same index.
--- Not a cell itself, as Table2 rows only apply column settings to direct cell children.
---@param props {index: integer}
---@param context Context?
---@return VNode
local function RatingsGraphToggle(props, context)
	local id = RatingsContexts.graphId(context, props.index)
	return Html.Span {
		attributes = {
			class = 'ranking-table__toggle-graph',
			['data-ranking-table'] = 'toggle',
			['data-ranking-table-id'] = id,
			['aria-controls'] = id,
			tabindex = '1'
		},
		children = Icon.makeIcon { iconName = 'expand' }
	}
end

return Component.component(RatingsGraphToggle)
