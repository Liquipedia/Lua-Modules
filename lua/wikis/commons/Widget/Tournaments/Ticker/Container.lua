---
-- @Liquipedia
-- page=Module:Widget/Tournaments/Ticker/Container
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Component = Lua.import('Module:Widget/Component')
local Html = Lua.import('Module:Widget/Html')

---@class TournamentsTickerContainerProps
---@field children Renderable|Renderable[]

-- Provides the shared column grid that ticker list items lay themselves out in.
---@param props TournamentsTickerContainerProps
---@return VNode
local function TournamentsTickerContainer(props)
	return Html.Div{
		classes = {'tournaments-ticker'},
		children = Html.Div{
			classes = {'tournaments-ticker__grid'},
			children = props.children,
		},
	}
end

return Component.component(TournamentsTickerContainer)
