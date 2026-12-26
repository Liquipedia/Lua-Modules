---
-- @Liquipedia
-- page=Module:Features/FactionStatistics/Components/MapTable
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Faction = Lua.import('Module:Faction')
local FnUtil = Lua.import('Module:FnUtil')
local Logic = Lua.import('Module:Logic')
local MathUtil = Lua.import('Module:MathUtil')

local Component = Lua.import('Module:Widget/Component')
local Link = Lua.import('Module:Widget/Basic/Link')
local Html = Lua.import('Module:Widget/Html')
local TableWidgets = Lua.import('Module:Widget/Table2/All')
local WidgetUtil = Lua.import('Module:Widget/Util')

local MatchupDisplay = Lua.import('Module:Features/FactionStatistics/Components/MatchupDisplay')
local Types = Lua.import('Module:Features/FactionStatistics/Types')

local NUMBER_OF_ABBR = Html.Abbr{title = 'Number of', children = '#'}
local SUM_ABBR = Html.Abbr{title = 'Sum of', children = 'Σ'}

---@param matchUps FactionStatisticsMapMatchUps
---@return VNode
local function header(matchUps)
	---@param key string
	---@return VNode
	local makeFactionHeader = function(key)
		local factions = Array.parseCommaSeparatedString(key)

		return TableWidgets.CellHeader{
			colspan = 4,
			align = 'center',
			children = {
				Faction.Icon{faction = factions[1]},
				' vs. ',
				Faction.Icon{faction = factions[2]},
			},
		}
	end

	---@param key string
	---@return VNode[]
	local makeMatchUpHeader = function(key)
		local factions = Array.parseCommaSeparatedString(key)
		return {
			TableWidgets.CellHeader{children = SUM_ABBR},
			TableWidgets.CellHeader{children = Faction.Icon{faction = factions[1]}},
			TableWidgets.CellHeader{children = Faction.Icon{faction = factions[2]}},
			TableWidgets.CellHeader{
				children = {
					Faction.Icon{faction = factions[1]},
					'%'
				}
			},
		}
	end

	return TableWidgets.TableHeader{
		children = {
			TableWidgets.Row{
				children = WidgetUtil.collect(
					TableWidgets.CellHeader{children = '', colspan = 2},
					Array.map(matchUps.vs, makeFactionHeader),
					TableWidgets.CellHeader{children = 'Mirrors', align = 'center', colspan = #matchUps.mirrors}
				)
			},
			TableWidgets.Row{
				children = WidgetUtil.collect(
					TableWidgets.CellHeader{children = 'Map'},
					TableWidgets.CellHeader{children = NUMBER_OF_ABBR},
					Array.flatMap(matchUps.vs, makeMatchUpHeader),
					Array.map(matchUps.mirrors, function(faction)
						return TableWidgets.CellHeader{children = Faction.Icon{faction = faction}}
					end)
				)
			}
		},
	}
end

---@param matchUps FactionStatisticsMapMatchUps
---@param mapData FactionStatisticsMapData
---@return VNode?
local function row(matchUps, mapData)
	if Logic.isEmpty(mapData) then
		return
	end

	---@return Renderable[]|Renderable
	local makeMapCell = function()
		if mapData.map == Types.DEFAULT_MAP_NAME then
			return Types.DEFAULT_MAP_NAME
		end
		if mapData.map == 'total' then
			return {
				'Total Sum (',
				SUM_ABBR,
				')'
			}
		end
		return Link{link = mapData.map, children = mapData.mapDisplayName}
	end

	return TableWidgets.Row{
		-- sortbottom keeps the total below the sorted rows
		classes = mapData.map == 'total' and {'sortbottom'} or nil,
		children = WidgetUtil.collect(
			TableWidgets.Cell{
				children = makeMapCell()
			},
			TableWidgets.Cell{children = MathUtil.dashIfZero(mapData.total)},
			Array.flatMap(matchUps.vs, function(key)
				return MatchupDisplay(mapData.vs[key])
			end),
			Array.map(matchUps.mirrors, function(faction)
				return TableWidgets.Cell{children = MathUtil.dashIfZero(mapData.mirrors[faction])}
			end)
		)
	}
end

---@param props {matchUps: FactionStatisticsMapMatchUps, mapsData: FactionStatisticsMapData}
---@return VNode
local function MapTable(props)
	local matchUps = props.matchUps

	return TableWidgets.Table{
		sortable = true,
		columns = WidgetUtil.collect(
			{align = 'left'},
			Array.rep({align = 'right'}, 1 + 4 * #matchUps.vs + #matchUps.mirrors)
		),
		children = {
			header(matchUps),
			TableWidgets.TableBody{
				children = Array.map(props.mapsData, FnUtil.curry(row, matchUps))
			}
		}
	}
end

return Component.component(MapTable)
