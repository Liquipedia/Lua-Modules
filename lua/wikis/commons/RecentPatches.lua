---
-- @Liquipedia
-- page=Module:RecentPatches
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Arguments = Lua.import('Module:Arguments')
local Array = Lua.import('Module:Array')

local Link = Lua.import('Module:Widget/Basic/Link')
local ListWidgets = Lua.import('Module:Widget/List')
local Patch = Lua.import('Module:Patch')
local WidgetUtil = Lua.import('Module:Widget/Util')

local RecentPatches = {}

---@param frame Frame
---@return VNode
function RecentPatches.run(frame)
	local args = Arguments.getArgs(frame)
	local patches = Patch.queryPatches{
		order = 'date desc',
		limit = args.limit or 5
	}

	return ListWidgets.Unordered{
		children = Array.map(patches, function(patch, patchIndex)
			return WidgetUtil.collect(
				Link{
					link = patch.pageName,
					children = {patch.displayName},
				},
				patchIndex == 1 and ' (latest)' or nil
			)
		end)
	}
end

return RecentPatches
