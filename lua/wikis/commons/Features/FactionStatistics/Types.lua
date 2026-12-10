---
-- @Liquipedia
-- page=Module:Features/FactionStatistics/Types
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

---@class FactionStatisticsMapData
---@field map string
---@field mapDisplayName? string
---@field total integer
---@field vs table<string, {w: integer, l: integer}>
---@field mirrors table<string, integer>

---@class FactionStatisticsMapMatchUps
---@field vs string[]
---@field mirrors string[]

---@class FactionStatisticsSimplePlayerTableProps
---@field order string[]
---@field data table<string, {w: integer, l: integer}>
---@field display fun(string): Renderable
---@field title string

---@class FactionStatisticsPlayerMapTableProps
---@field data table<string, table<string, {w: integer, l: integer}>>
---@field order string[]
