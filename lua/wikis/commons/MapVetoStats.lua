---
-- @Liquipedia
-- page=Module:MapVetoStats
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Arguments = Lua.import('Module:Arguments')
local Array = Lua.import('Module:Array')
local Logic = Lua.import('Module:Logic')
local Lpdb = Lua.import('Module:Lpdb')
local MathUtil = Lua.import('Module:MathUtil')
local Opponent = Lua.import('Module:Opponent/Custom')
local OpponentDisplay = Lua.import('Module:OpponentDisplay/Custom')
local Set = Lua.import('Module:Set')
local Table = Lua.import('Module:Table')
local TournamentStructure = Lua.import('Module:TournamentStructure')

local Component = Lua.import('Module:Widget/Component')
local Html = Lua.import('Module:Widget/Html')
local Link = Lua.import('Module:Widget/Basic/Link')
local TableWidgets = Lua.import('Module:Widget/Table2/All')
local WidgetUtil = Lua.import('Module:Widget/Util')

---@class MapVetoStatsRecord
---@field wins integer
---@field losses integer
---@field draws integer

---@class MapVetoStatsMap
---@field total MapVetoStatsRecord
---@field ownPick MapVetoStatsRecord
---@field opponentPick MapVetoStatsRecord
---@field decider MapVetoStatsRecord

---@class MapVetoStatsOpponent
---@field opponent standardOpponent
---@field maps table<string, MapVetoStatsMap>

local MapVetoStats = {}

local DASH = '–'
local DRAW_WINNER = 0

local PICK_TYPES = {
	{key = 'ownPick', short = 'own', long = 'on own pick'},
	{key = 'opponentPick', short = 'opp', long = 'on opponent pick'},
	{key = 'decider', short = 'dec', long = 'as decider'},
}

---@param frame Frame
---@return Renderable
function MapVetoStats.run(frame)
	local args = Arguments.getArgs(frame)
	local opponents = MapVetoStats.collect(args)

	if Table.isEmpty(opponents) then
		return Html.I{children = 'No map veto data found for this tournament.'}
	end

	return MapVetoStats.Overview{opponents = opponents}
end

-- Data

---@return MapVetoStatsRecord
local function newRecord()
	return {wins = 0, draws = 0, losses = 0}
end

---@param record MapVetoStatsRecord
---@return integer
local function gamesPlayed(record)
	return record.wins + record.draws + record.losses
end

---@param entry MapVetoStatsOpponent
---@param map string
---@return MapVetoStatsMap
local function getMap(entry, map)
	if not entry.maps[map] then
		entry.maps[map] = {
			total = newRecord(),
			ownPick = newRecord(),
			opponentPick = newRecord(),
			decider = newRecord(),
		}
	end
	return entry.maps[map]
end

---@param args table
---@return MapVetoStatsOpponent[]
function MapVetoStats.collect(args)
	local spec = TournamentStructure.readMatchGroupsSpec(args) or TournamentStructure.currentPageSpec()

	---@type MapVetoStatsOpponent[]
	local opponents = {}

	---@param record table?
	---@return MapVetoStatsOpponent?
	local function getOpponent(record)
		if not record then
			return
		end
		local opponent = Opponent.fromMatch2Record(record)
		if Opponent.isTbd(opponent) then
			return
		end
		local entry = Array.find(opponents, function(existing)
			return Opponent.same(existing.opponent, opponent)
		end)
		if not entry then
			entry = {opponent = opponent, maps = {}}
			table.insert(opponents, entry)
		end
		return entry
	end

	Lpdb.executeMassQuery('match2', {
		conditions = tostring(TournamentStructure.getMatch2Filter(spec)),
		query = 'extradata, match2opponents, match2games',
		order = 'date asc',
	}, function(match)
		local vetoes = (match.extradata or {}).mapveto
		if type(vetoes) ~= 'table' or Logic.isEmpty(vetoes) then
			return
		end
		local pickedBy = MapVetoStats._getPickers(vetoes)

		Array.forEach(match.match2opponents or {}, function(record, opponentIndex)
			local entry = getOpponent(record)
			if entry then
				MapVetoStats._addGames(entry, match.match2games or {}, opponentIndex, pickedBy)
			end
		end)
	end)

	return opponents
end

--- Returns, for each map of the veto, the opponent (1 or 2) who picked it, or 'decider'.
---@param vetoes table[]
---@return table<string, integer|'decider'>
function MapVetoStats._getPickers(vetoes)
	local pickedBy = {}
	Array.forEach(vetoes, function(veto)
		if veto.type == 'decider' and Logic.isNotEmpty(veto.decider) then
			pickedBy[veto.decider] = 'decider'
		elseif veto.type == 'pick' then
			Array.forEach({1, 2}, function(opponentIndex)
				local map = veto['team' .. opponentIndex]
				if Logic.isNotEmpty(map) then
					pickedBy[map] = opponentIndex
				end
			end)
		end
	end)
	return pickedBy
end

---@param entry MapVetoStatsOpponent
---@param games table[]
---@param opponentIndex integer
---@param pickedBy table<string, integer|'decider'>
function MapVetoStats._addGames(entry, games, opponentIndex, pickedBy)
	Array.forEach(games, function(game)
		local winner = tonumber(game.winner)
		if Logic.isEmpty(game.map) or (winner ~= DRAW_WINNER and winner ~= 1 and winner ~= 2) then
			return
		end

		local result = winner == DRAW_WINNER and 'draws' or winner == opponentIndex and 'wins' or 'losses'
		local picker = pickedBy[game.map]
		local pickType
		if picker == 'decider' then
			pickType = 'decider'
		elseif picker then
			pickType = picker == opponentIndex and 'ownPick' or 'opponentPick'
		end

		local mapStats = getMap(entry, game.map)
		mapStats.total[result] = mapStats.total[result] + 1
		-- a map missing from the veto only counts in the total
		if pickType then
			mapStats[pickType][result] = mapStats[pickType][result] + 1
		end
	end)
end

-- Display

---@param record MapVetoStatsRecord
---@return string
local function formatRecord(record)
	if record.draws > 0 then
		return record.wins .. '-' .. record.draws .. '-' .. record.losses
	end
	return record.wins .. '-' .. record.losses
end

---@param record MapVetoStatsRecord
---@return number # between 0 and 1
local function winRate(record)
	return record.wins / gamesPlayed(record)
end

---@param entry MapVetoStatsOpponent
---@return MapVetoStatsRecord
local function totalRecord(entry)
	local total = newRecord()
	for _, mapStats in pairs(entry.maps) do
		total.wins = total.wins + mapStats.total.wins
		total.losses = total.losses + mapStats.total.losses
		total.draws = total.draws + mapStats.total.draws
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
			if gamesPlayed(mapStats.total) > 0 then
				maps:add(map)
			end
		end
	end
	local sortedMaps = maps:toArray()
	table.sort(sortedMaps)
	return sortedMaps
end

---@param parts string[]
---@return Renderable?
local function smallLine(parts)
	if Logic.isEmpty(parts) then
		return nil
	end
	return Html.Div{
		css = {['font-size'] = '75%', opacity = '0.85'},
		children = table.concat(parts, ' · '),
	}
end

--- One cell: wins-losses and win rate on a map, then the own / opponent / decider split.
--- A plain Table2 cell (not wrapped in its own component), so the row applies the column settings to it.
---@param mapStats MapVetoStatsMap?
---@return Renderable
function MapVetoStats._mapCell(mapStats)
	if not mapStats or gamesPlayed(mapStats.total) == 0 then
		return TableWidgets.Cell{
			attributes = {['data-sort-value'] = -1},
			children = Html.Span{css = {opacity = '0.4'}, children = DASH},
		}
	end

	local total = mapStats.total
	local rate = winRate(total)
	local percentage = MathUtil.formatPercentage(rate)

	local splitTypes = Array.filter(PICK_TYPES, function(pickType)
		return gamesPlayed(mapStats[pickType.key]) > 0
	end)
	-- own / opp on one line, the decider on its own line below
	local pickSplit, deciderSplit = {}, {}
	Array.forEach(splitTypes, function(pickType)
		local label = pickType.short .. ' ' .. formatRecord(mapStats[pickType.key])
		table.insert(pickType.key == 'decider' and deciderSplit or pickSplit, label)
	end)
	local tooltip = Array.map(splitTypes, function(pickType)
		return formatRecord(mapStats[pickType.key]) .. ' ' .. pickType.long
	end)

	return TableWidgets.Cell{
		classes = {total.wins > total.losses and 'bg-win' or total.wins < total.losses and 'bg-down' or 'bg-draw'},
		attributes = {
			['data-sort-value'] = rate * 1000 + gamesPlayed(total),
			title = formatRecord(total) .. ' (' .. percentage .. '): ' .. table.concat(tooltip, ', '),
		},
		children = WidgetUtil.collect(
			Html.Div{children = {
				Html.B{children = formatRecord(total)},
				Html.Span{css = {['font-size'] = '85%', opacity = '0.8'}, children = ' (' .. percentage .. ')'},
			}},
			smallLine(pickSplit),
			smallLine(deciderSplit)
		),
	}
end

--- One row per opponent, one column per map.
---@param props {opponents: MapVetoStatsOpponent[]}
---@return Renderable
local function Overview(props)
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
						return MapVetoStats._mapCell(entry.maps[map])
					end)
				)}
			end)},
		},
	}
end
MapVetoStats.Overview = Component.component(Overview)

return MapVetoStats
