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

---@class FactionStatisticsPlayerStatsDatas
---@field matchIds string[]
---@field byFaction table<string, {w: integer, l: integer}>
---@field byType {online: {w: integer, l: integer}, offline: {w: integer, l: integer}}
---@field byBestof table<string, {w: integer, l: integer}>
---@field byOpponentType table<OpponentType, {w: integer, l: integer}>
---@field byMap table<string, table<string, {w: integer, l: integer}>>

return {
	DEFAULT_TIERS = {1, 2},
	DEFAULT_TIER_TYPE = 'Unset',
	DEFAULT_MAP_NAME = 'Unknown',
}
