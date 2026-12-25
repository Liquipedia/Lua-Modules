---
-- @Liquipedia
-- page=Module:Features/MapVetoStats/Components/Cell
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Logic = Lua.import('Module:Logic')
local MathUtil = Lua.import('Module:MathUtil')

local Html = Lua.import('Module:Widget/Html')
local TableWidgets = Lua.import('Module:Widget/Table2/All')
local WidgetUtil = Lua.import('Module:Widget/Util')

local Record = Lua.import('Module:Features/MapVetoStats/Lib/Record')
local Types = Lua.import('Module:Features/MapVetoStats/Types')

local DASH = '–'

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
--- A plain Table2 cell (not wrapped in Component.component), so the row applies the column settings to it.
---@param mapStats MapVetoStatsMap?
---@return Renderable
local function MapVetoStatsCell(mapStats)
	if not mapStats or Record.gamesPlayed(mapStats.total) == 0 then
		return TableWidgets.Cell{
			attributes = {['data-sort-value'] = -1},
			children = Html.Span{css = {opacity = '0.4'}, children = DASH},
		}
	end

	local total = mapStats.total
	local rate = Record.winRate(total)
	local percentage = MathUtil.formatPercentage(rate)

	local splitTypes = Array.filter(Types.PICK_TYPES, function(pickType)
		return Record.gamesPlayed(mapStats[pickType.key]) > 0
	end)
	-- own / opp on one line, the decider on its own line below
	local pickSplit, deciderSplit = {}, {}
	Array.forEach(splitTypes, function(pickType)
		local label = pickType.short .. ' ' .. Record.format(mapStats[pickType.key])
		table.insert(pickType.key == 'decider' and deciderSplit or pickSplit, label)
	end)
	local tooltip = Array.map(splitTypes, function(pickType)
		return Record.format(mapStats[pickType.key]) .. ' ' .. pickType.long
	end)

	return TableWidgets.Cell{
		classes = {total.wins > total.losses and 'bg-win' or total.wins < total.losses and 'bg-down' or 'bg-draw'},
		attributes = {
			['data-sort-value'] = rate * 1000 + Record.gamesPlayed(total),
			title = Record.format(total) .. ' (' .. percentage .. '): ' .. table.concat(tooltip, ', '),
		},
		children = WidgetUtil.collect(
			Html.Div{children = {
				Html.B{children = Record.format(total)},
				Html.Span{css = {['font-size'] = '85%', opacity = '0.8'}, children = ' (' .. percentage .. ')'},
			}},
			smallLine(pickSplit),
			smallLine(deciderSplit)
		),
	}
end

return MapVetoStatsCell
