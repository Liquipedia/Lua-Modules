---
-- @Liquipedia
-- page=Module:MatchesScheduleDisplay/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Class = Lua.import('Module:Class')
local Logic = Lua.import('Module:Logic')
local TableWidgets = Lua.import('Module:Widget/Table2/All')

local MatchesTable = Lua.import('Module:MatchesScheduleDisplay')

---@class CustomMatchesTable: MatchesTable
---@operator call(table): MatchesTable
local CustomMatchesTable = Class.new(MatchesTable)

---@return boolean
function CustomMatchesTable:showLocation()
    return Logic.readBool(self.args.showlocation)
end

---@return VNode?
function CustomMatchesTable:additionalColumns()
    return self:showLocation() and {{align = 'left'}} or {}
end

---@return VNode?
function CustomMatchesTable:additionalHeaders()
    return self:showLocation() and {TableWidgets.CellHeader{children = 'Location'}} or {}
end

---@param record match2
---@param match MatchGroupUtilMatch
---@return VNode?
function CustomMatchesTable:additionalRowCells(record, match)
	if not self:showLocation() then
        return {}
    end

    local location = (record.extradata or {}).location or ''
    return {
        TableWidgets.Cell{
            attributes = {['data-sort-value'] = location},
            children = location,
        }
    }
end

---@param args table?
---@return VNode?
function CustomMatchesTable.run(args)
    return CustomMatchesTable(args):create()
end

return Class.export(CustomMatchesTable, {exports = {'run'}})
