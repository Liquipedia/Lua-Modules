---
-- @Liquipedia
-- page=Module:Infobox/Map/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Class = Lua.import('Module:Class')

local Injector = Lua.import('Module:Widget/Injector')
local Map = Lua.import('Module:Infobox/Map')

local Widgets = Lua.import('Module:Widget/All')
local Cell = Widgets.Cell

---@class PUBGMapInfobox: MapInfobox
local CustomMap = Class.new(Map)
---@class PUBGMapInfoboxWidgetInjector: WidgetInjector
---@field caller PUBGMapInfobox
local CustomInjector = Class.new(Injector)

---@param frame Frame
---@return VNode
function CustomMap.run(frame)
	local map = CustomMap(frame)
	map:setWidgetInjector(CustomInjector(map))

	return map:createInfobox()
end

---@param widgetId string
---@param widgets Renderable[]
---@return Renderable[]
function CustomInjector:parse(widgetId, widgets)
	local args = self.caller.args

	if widgetId == 'custom' then
		table.insert(widgets, Cell{name = 'Versions', children = {args.versions}})
	end

	return widgets
end

return CustomMap
