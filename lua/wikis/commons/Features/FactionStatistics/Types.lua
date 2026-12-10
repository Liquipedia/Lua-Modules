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
