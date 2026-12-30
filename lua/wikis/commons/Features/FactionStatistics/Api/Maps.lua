---
-- @Liquipedia
-- page=Module:Features/FactionStatistics/Api/Maps
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local DateExt = Lua.import('Module:Date/Ext')
local Game = Lua.import('Module:Game')
local Logic = Lua.import('Module:Logic')
local Lpdb = Lua.import('Module:Lpdb')
local Operator = Lua.import('Module:Operator')
local Page = Lua.import('Module:Page')

local Condition = Lua.import('Module:Condition')
local ConditionTree = Condition.Tree
local ConditionNode = Condition.Node
local Comparator = Condition.Comparator
local BooleanOperator = Condition.BooleanOperator
local ColumnName = Condition.ColumnName
local ConditionUtil = Condition.Util

local MapStatisticsApi = {}

---@param args table
---@return string
function MapStatisticsApi.buildConditions(args)
	local conditions = ConditionTree(BooleanOperator.all):add{
		ConditionNode(ColumnName('status'), Comparator.eq, ''),
		ConditionNode(ColumnName('mode'), Comparator.eq, '1v1'),
	}

	local startDate = DateExt.readTimestamp(args.sdate)
	if startDate then
		conditions:add(ConditionNode(ColumnName('date'), Comparator.ge, startDate))
	end
	local endDate = DateExt.readTimestamp(args.edate)
	if endDate then
		conditions:add(ConditionNode(ColumnName('date'), Comparator.le, endDate))
	end

	---@type string[]
	local maps = Logic.nilIfEmpty(Array.mapIndexes(function(index)
			return Logic.nilIfEmpty(args['map' .. index])
		end))
		or args.mode == 'mapStats' and {mw.title.getCurrentTitle().text}
		or {}

	maps = Array.filter(maps, function(map) return map ~= 'TBD' end)
	conditions:add(ConditionUtil.anyOf(ColumnName('map'), maps))

	local parents = Array.mapIndexes(function(index)
		return Logic.nilIfEmpty(args['parent' .. index])
	end)
	conditions:add(ConditionUtil.anyOf(ColumnName('parent'), Array.map(parents, Page.pageifyLink)))

	local tournaments = Array.map(MapStatisticsApi._getTournaments(args), Page.pageifyLink)
	conditions:add(ConditionUtil.anyOf(ColumnName('pagename'), tournaments))

	local game = Game.toIdentifier{game = args.game, useDefault = false}
	if game then
		conditions:add(ConditionNode(ColumnName('game'), Comparator.eq, game))
	end

	return tostring(conditions)
end

---@private
---@param args table
---@return string[]
function MapStatisticsApi._getTournaments(args)
	---@param series string?
	---@return string[]?
	local fromSeries = function(series)
		if Logic.isEmpty(series) then
			return
		end
		local tournaments = mw.ext.LiquipediaDB.lpdb('tournament', {
			conditions = tostring(ConditionNode(ColumnName('seriespage'), Comparator.eq, Page.pageifyLink(series))),
			query = 'pagename',
			limit = 5000
		})
		return Array.map(tournaments, Operator.property('pagename'))
	end

	local tournaments = Array.mapIndexes(function(index)
		return Logic.nilIfEmpty(args['tournament' .. index])
	end)

	return Logic.emptyOr(
		tournaments,
		fromSeries(args.series),
		args.mode == 'tournamentStats' and Logic.isEmpty(args.parent1) and {mw.title.getCurrentTitle().text} or {}
	) --[[@as string[] ]]
end

---@private
---@param mapData FactionStatisticsMapData
function MapStatisticsApi.store(mapData)
	if Lpdb.isStorageDisabled() or mapData.map == 'Unknown' then
		return
	end

	local ratios = {}
	for key, winData in pairs(mapData.vs) do
		local factions = Array.parseCommaSeparatedString(key)
		local total = winData.w + winData.l
		local ratio = total ~= 0 and (winData.w / total) or nil
		ratios[factions[1] .. factions[2]] = ratio
		ratios[factions[2] .. factions[1]] = ratio and (1 - ratio) or nil
	end

	local dataPoint = Lpdb.DataPoint:new{
		objectname = 'map_winrates_' .. mapData.map,
		type = 'map_winrates',
		name = mapData.map,
		extradata = ratios,
	}
	dataPoint:save()
end

---@param props {conditions: string, process: fun(gameData: match2game)}
---@return FactionStatisticsMapData[]?
function MapStatisticsApi.fetch(props)
	Lpdb.executeMassQuery('match2game', {
		conditions = props.conditions,
		query = 'map, extradata, opponents, winner',
	}, props.process)
end

return MapStatisticsApi
