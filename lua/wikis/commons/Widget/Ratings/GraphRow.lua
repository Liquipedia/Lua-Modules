---
-- @Liquipedia
-- page=Module:Widget/Ratings/GraphRow
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Date = Lua.import('Module:Date/Ext')
local Logic = Lua.import('Module:Logic')
local Operator = Lua.import('Module:Operator')

local Component = Lua.import('Module:Widget/Component')
local RatingsContexts = Lua.import('Module:Widget/Contexts/Ratings')
local Html = Lua.import('Module:Widget/Html')
local ContentSwitch = Lua.import('Module:Widget/ContentSwitch')
local TableWidgets = Lua.import('Module:Widget/Table2/All')

local GRAPH_VIEW_RANK = 'rank'
local GRAPH_VIEW_POINTS = 'points'
local GRAPH_COLOR_RANK = '#EE6666'
local GRAPH_COLOR_POINTS = '#2F80ED'

---@alias AxisBoundsFn fun(progression: RatingsProgression, defaultMaxY: integer): number, number

---@param progression RatingsProgression
---@return number
---@return number
local function pointsAxisBounds(progression)
	local points = Array.filter(Array.map(progression, Operator.property('rating')), Logic.isNotEmpty)
	local minPoints = Array.min(points) or 0
	local maxPoints = Array.max(points) or minPoints
	local roundedMinPoints = math.max(0, math.floor(minPoints))
	local roundedMaxPoints = math.ceil(maxPoints)

	if roundedMinPoints == roundedMaxPoints then
		return math.max(0, roundedMinPoints - 1), roundedMaxPoints + 1
	end

	return roundedMinPoints, roundedMaxPoints
end

---@param progression RatingsProgression
---@param defaultMaxY integer
---@return number
---@return number
local function rankAxisBounds(progression, defaultMaxY)
	local worstRank = Array.max(Array.map(progression, Operator.property('rank'))) or defaultMaxY
	return 1, math.max(worstRank, defaultMaxY)
end

---@param progression RatingsProgression
---@param graphView string
---@return (number|string)[]
local function makeGraphSeriesData(progression, graphView)
	return Array.map(progression, function(progress)
		local value = graphView == GRAPH_VIEW_POINTS and progress.rating or progress.rank
		return value or ''
	end)
end

---@param entry RatingsEntry
---@param defaultMaxY integer
---@param graphView string
---@param getAxisBounds AxisBoundsFn
---@return string
local function makeChart(entry, defaultMaxY, graphView, getAxisBounds)
	local progression = Array.sortBy(entry.progression, Operator.property('date'))
	local axisMin, axisMax = getAxisBounds(progression, defaultMaxY)
	local axisName = graphView == GRAPH_VIEW_POINTS and 'Points' or 'Rank'
	local graphColor = graphView == GRAPH_VIEW_POINTS and GRAPH_COLOR_POINTS or GRAPH_COLOR_RANK

	local dates = Array.map(Array.map(progression, Operator.property('date')), function(isoDate)
		return os.date('%b %d', os.time(Date.parseIsoDate(isoDate)))
	end)

	return mw.ext.Charts.chart {
		xAxis = {
			name = 'Date',
			nameLocation = 'middle',
			type = 'category',
			data = dates,
		},
		yAxis = {
			name = axisName,
			nameLocation = 'middle',
			nameRotate = 90,
			type = 'value',
			inverse = graphView == GRAPH_VIEW_RANK,
			min = axisMin,
			max = axisMax,
		},
		tooltip = {
			trigger = 'axis',
		},
		grid = {
			show = true,
		},
		size = {
			height = 250,
			pwidth = 100,
		},
		series = {
			{
				data = makeGraphSeriesData(progression, graphView),
				type = 'line',
				name = axisName,
				symbolSize = 8,
				color = graphColor,
				itemStyle = {
					color = graphColor,
					borderColor = '#FFFFFF',
					borderWidth = 2,
				},
			}
		}
	}
end

--- Hidden row with the rank and points graphs of an entry, opened by the GraphToggle with the same index
---@param props {entry: RatingsEntry, index: integer, defaultMaxY: integer, colspan: integer}
---@param context Context?
---@return VNode
local function RatingsGraphRow(props, context)
	local entry = props.entry
	local id = RatingsContexts.graphId(context, props.index)
	return TableWidgets.Row {
		children = TableWidgets.Cell {
			attributes = {
				colspan = tostring(props.colspan),
				['data-ranking-table-cell'] = 'graph'
			},
			children = Html.Div {
				children = {
					Html.Div {
						classes = { 'ranking-table__graph-switch' },
						children = ContentSwitch {
							switchGroup = 'ratings-graph-view-' .. id,
							storeValue = false,
							defaultActive = 1,
							css = { display = 'flex', ['justify-self'] = 'center' },
							tabs = {
								{
									label = 'Rank',
									value = GRAPH_VIEW_RANK,
									content = Logic.tryOrElseLog(
										function()
											return makeChart(entry, props.defaultMaxY, GRAPH_VIEW_RANK, rankAxisBounds)
										end,
										function() return 'Failed to make rank graph' end
									)
								},
								{
									label = 'Points',
									value = GRAPH_VIEW_POINTS,
									content = Logic.tryOrElseLog(
										function()
											return makeChart(entry, props.defaultMaxY, GRAPH_VIEW_POINTS, pointsAxisBounds)
										end,
										function() return 'Failed to make points graph' end
									)
								},
							},
						},
					}
				}
			},
			classes = { 'ranking-table__graph-row-container' }
		},
		classes = { 'ranking-table__graph-row d-none' },
		attributes = {
			['data-ranking-table'] = 'graph-row',
			['aria-expanded'] = 'false',
			['data-ranking-table-id'] = id
		},
	}
end

return Component.component(RatingsGraphRow)
