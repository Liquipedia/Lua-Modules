---
-- @Liquipedia
-- page=Module:Widget/MapList
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Map = Lua.import('Module:Map')

local Component = Lua.import('Module:Widget/Component')
local Html = Lua.import('Module:Widget/Html')
local Link = Lua.import('Module:Widget/Basic/Link')

local Ul = Html.Ul
local Li = Html.Li

---@return Renderable
local function MapList()
	local maps = Map.queryMaps{
		order = 'date desc',
		limit = 1000,
	}

	return Ul{
		children = Array.map(maps, function(map)
			return Li{
				children = Link{
					link = map.pageName,
					children = map.displayName,
				},
			}
		end)
	}
end

return Component.component(MapList)
