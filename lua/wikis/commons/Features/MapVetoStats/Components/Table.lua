---
-- @Liquipedia
-- page=Module:Features/MapVetoStats/Components/Table
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Opponent = Lua.import('Module:Opponent/Custom')
local OpponentDisplay = Lua.import('Module:OpponentDisplay/Custom')
local Set = Lua.import('Module:Set')

local Component = Lua.import('Module:Widget/Component')
local Link = Lua.import('Module:Widget/Basic/Link')
local TableWidgets = Lua.import('Module:Widget/Table2/All')
local WidgetUtil = Lua.import('Module:Widget/Util')

local MapVetoStatsCell = Lua.import('Module:Features/MapVetoStats/Components/Cell')
local Record = Lua.import('Module:Features/MapVetoStats/Lib/Record')

---@param entry MapVetoStatsOpponent
---@return MapVetoStatsRecord
local function totalRecord(entry)
	local total = Record.new()
	for _, mapStats in pairs(entry.maps) do
		total.wins = total.wins + mapStats.total.wins
		total.draws = total.draws + mapStats.total.draws
		total.losses = total.losses + mapStats.total.losses
	end
	return total
end

--- Every map at least one opponent played, in alphabetical order.
---@param opponents MapVetoStatsOpponent[]
---@return string[]
local function playedMaps(opponents)
	local maps = Set()
	for _, entry in ipairs(opponents) do
		for map, mapStats in pairs(entry.maps) do
			if Record.gamesPlayed(mapStats.total) > 0 then
				maps:add(map)
			end
		end
	end
	local sortedMaps = maps:toArray()
	table.sort(sortedMaps)
	return sortedMaps
end

--- One row per opponent, one column per map.
---@param props {opponents: MapVetoStatsOpponent[]}
---@return Renderable
local MapVetoStatsTable = function(props)
	local sortKeys = {}
	Array.forEach(props.opponents, function(entry)
		sortKeys[entry] = {total = totalRecord(entry), name = Opponent.toName(entry.opponent)}
	end)
	local entries = Array.copy(props.opponents)
	table.sort(entries, function(a, b)
		local keyA, keyB = sortKeys[a], sortKeys[b]
		if keyA.total.wins ~= keyB.total.wins then
			return keyA.total.wins > keyB.total.wins
		end
		if keyA.total.losses ~= keyB.total.losses then
			return keyA.total.losses < keyB.total.losses
		end
		return keyA.name < keyB.name
	end)
	local maps = playedMaps(props.opponents)

	return TableWidgets.Table{
		sortable = true,
		columns = WidgetUtil.collect(
			{align = 'left'},
			Array.map(maps, function()
				return {align = 'center'}
			end)
		),
		children = {
			TableWidgets.TableHeader{children = {
				TableWidgets.Row{children = WidgetUtil.collect(
					TableWidgets.CellHeader{children = 'Opponent'},
					Array.map(maps, function(map)
						return TableWidgets.CellHeader{children = Link{link = map, children = map}}
					end)
				)},
			}},
			TableWidgets.TableBody{children = Array.map(entries, function(entry)
				return TableWidgets.Row{children = WidgetUtil.collect(
					TableWidgets.Cell{children = OpponentDisplay.InlineOpponent{opponent = entry.opponent}},
					Array.map(maps, function(map)
						return MapVetoStatsCell(entry.maps[map])
					end)
				)}
			end)},
		},
	}
end

return Component.component(MapVetoStatsTable)
