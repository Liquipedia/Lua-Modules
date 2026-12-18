---
-- @Liquipedia
-- page=Module:Features/FactionStatistics/Controller
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Arguments = Lua.import('Module:Arguments')
local Array = Lua.import('Module:Array')
local Faction = Lua.import('Module:Faction')
local FnUtil = Lua.import('Module:FnUtil')
local Logic = Lua.import('Module:Logic')
local Opponent = Lua.import('Module:Opponent/Custom')
local Page = Lua.import('Module:Page')
local String = Lua.import('Module:StringUtils')

local Box = Lua.import('Module:Widget/Basic/Box')
local Html = Lua.import('Module:Widget/Html')

local MapStatisticsApi = Lua.import('Module:Features/FactionStatistics/Api/Maps')
local MapStatisticsUtil = Lua.import('Module:Features/FactionStatistics/Lib/Maps')
local MapTable = Lua.import('Module:Features/FactionStatistics/Components/MapTable')

local PlayerStatisticsApi = Lua.import('Module:Features/FactionStatistics/Api/Players')
local PlayerStatisticsUtil = Lua.import('Module:Features/FactionStatistics/Lib/Players')
local SimplePlayerTable = Lua.import('Module:Features/FactionStatistics/Components/SimplePlayerTable')
local PlayerMapTable = Lua.import('Module:Features/FactionStatistics/Components/PlayerMapTable')

local Controller = {}

---@param frame Frame
---@return VNode?
function Controller.mapsStats(frame)
	local args = Arguments.getArgs(frame)
	args.map1 = args.map1 or args.map
	args.tournament1 = args.tournament1 or args.tournament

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
---@return Renderable
function Controller.playerStats(frame)
	local args = Arguments.getArgs(frame)

	assert(args.player, 'No player specified')
	local player = Page.pageifyLink(args.player) --[[@as string]]

	local versus
	if Logic.isNotEmpty(args.versus) then
		versus = Page.pageifyLink(args.versus)
	end

	---@type FactionStatisticsPlayerStatsDatas
	local datas = {
		matchIds = {},
		byFaction = PlayerStatisticsUtil.newEmptyFactionData(),
		byType = {online = {w = 0, l = 0}, offline = {w = 0, l = 0}},
		byBestof = {},
		byOpponentType = {},
		byMap = {total = PlayerStatisticsUtil.newEmptyFactionData()},
	}

	PlayerStatisticsApi.getMatchData{
		conditions = PlayerStatisticsApi.getMatchConditions(args, player, versus),
		process = FnUtil.curry(PlayerStatisticsUtil.processMatch, {
			player = player,
			datas = datas,
		})
	}

	if Logic.isEmpty(datas.matchIds) then
		return 'No data found'
	end

	PlayerStatisticsApi.getMapData{
		conditions = PlayerStatisticsApi.getMapConditions(datas.matchIds, player, versus),
		process = FnUtil.curry(PlayerStatisticsUtil.processGame, {
			player = player,
			byMap = datas.byMap,


		}),
	}

	return Box{
		paddingBottom = '1rem',
		children = {
			Controller._matchesPerFaction(datas.byFaction),
			Controller._matchesPerType(datas.byType),
			Controller._matchesPerOpponentType(datas.byOpponentType),
			Controller._matchesPerBestof(datas.byBestof),
			PlayerMapTable{
				data = datas.byMap,
				order = PlayerStatisticsUtil.getFactionOrder(),
			},
		},
	}
end

---@private
---@param data table<string, {w: integer, l: integer}>
---@return Renderable
function Controller._matchesPerFaction(data)
	local display = function(key)
		return {
			'vs. ',
			key == 'total' and 'All' or Faction.Icon{faction = key},
		}
	end

	return SimplePlayerTable{
		data = data,
		display = display,
		order = PlayerStatisticsUtil.getFactionOrder(),
		title = 'Matches per Faction'
	}
end


---@private
---@param data {online: {w: integer, l: integer}, offline: {w: integer, l: integer}}
---@return Renderable
function Controller._matchesPerType(data)
	local order = {'offline', 'online'}
	return SimplePlayerTable{
		data = data,
		display = String.upperCaseFirst,
		order = order,
		title = 'Matches per Environment'
	}
end

---@private
---@param data table<OpponentType, {w: integer, l: integer}>
---@return Renderable
function Controller._matchesPerOpponentType(data)
	local order = {
		Opponent.solo,
		Opponent.team,
		Opponent.duo,
		Opponent.trio,
		Opponent.quad,
	}
	return SimplePlayerTable{
		data = data,
		display = String.upperCaseFirst,
		order = order,
		title = 'Matches per Opponent-Type'
	}
end

---@private
---@param data table<string, {w: integer, l: integer}>
---@return Renderable
function Controller._matchesPerBestof(data)
	local display = function(key)
		if key == '-1' then
			return 'Unknown'
		end
		return Html.Abbr{title = 'Best of ' .. key, children = 'Bo' .. key}
	end
	local order = Array.extractKeys(data)
	Array.sortInPlaceBy(order, tonumber, function(a, b)
		return b == -1 or (a ~= -1 and a < b)
	end)
	return SimplePlayerTable{
		data = data,
		display = display,
		order = order,
		title = 'Matches per Bestof'
	}
end

return Controller
