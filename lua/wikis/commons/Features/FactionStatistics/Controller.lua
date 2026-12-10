---
-- @Liquipedia
-- page=Module:Features/FactionStatistics/Controller
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Arguments = Lua.import('Module:Arguments')
local Array = Lua.import('Module:Array')
local FnUtil = Lua.import('Module:FnUtil')
local Logic = Lua.import('Module:Logic')

local MapStatisticsApi = Lua.import('Module:Features/FactionStatistics/Api/Maps')
local MapStatisticsUtil = Lua.import('Module:Features/FactionStatistics/Lib/Maps')
local MapTable = Lua.import('Module:Features/FactionStatistics/Components/MapTable')

local Controller = {}

---@param frame Frame
---@return VNode?
function Controller.mapsStats(frame)
	local args = Arguments.getArgs(frame)

	local matchUps = MapStatisticsUtil.matchUps()

	---@type table<string, FactionStatisticsMapData?>
	local data = {total = MapStatisticsUtil.makeInitialMapData(matchUps)}

	MapStatisticsApi.fetch{
		conditions = MapStatisticsApi.buildConditions(args),
		process = FnUtil.curry(MapStatisticsUtil.process, {
			data = data,
			matchUps = matchUps,
		}),
	}

	local showUnknown = Logic.nilOr(Logic.readBoolOrNil(args.unknown), true)
	local mapsData = MapStatisticsUtil.toFormattedData(data, showUnknown)

	if Logic.isEmpty(mapsData) then
		return
	end
	---@cast mapsData -nil

	if args.mode == 'mapStats' then
		Array.forEach(mapsData, MapStatisticsApi.store)
	end

	return MapTable{
		matchUps = matchUps,
		mapsData = mapsData,
	}
end


---@param frame Frame
---@return VNode
function Controller.playerStats(frame)
	--todo
end

return Controller
