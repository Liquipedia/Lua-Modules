---
-- @Liquipedia
-- page=Module:Widget/Contexts/Ratings
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')
local Context = Lua.import('Module:Widget/ComponentContext')

local RatingsContexts = {
	---@type ContextDef<string?>
	TableId = Context.create(nil),
}

--- Id linking a GraphToggle to its GraphRow, unique on the page
---@param context Context?
---@param index integer
---@return string
function RatingsContexts.graphId(context, index)
	local tableId = Context.read(context, RatingsContexts.TableId)
	return tableId and (tableId .. '-' .. index) or tostring(index)
end

return RatingsContexts
