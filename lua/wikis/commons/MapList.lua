---
-- @Liquipedia
-- page=Module:MapList
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Map = Lua.import('Module:Map')

local Link = Lua.import('Module:Widget/Basic/Link')
local ListWidgets = Lua.import('Module:Widget/List')

local MapList = {}

---@return VNode
function MapList.run(frame)
	local maps = Map.queryMaps{
		order = 'date desc',
		limit = 1000,
	}

	return ListWidgets.Unordered{
		children = Array.map(maps, function(map)
			return Link{
				link = map.pageName,
				children = map.displayName,
			}
		end)
	}
end

return MapList
