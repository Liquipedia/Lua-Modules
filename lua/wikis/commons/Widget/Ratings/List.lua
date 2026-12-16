---
-- @Liquipedia
-- page=Module:Widget/Ratings/List
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Flags = Lua.import('Module:Flags')
local Icon = Lua.import('Module:Icon')
local Logic = Lua.import('Module:Logic')
local MathUtil = Lua.import('Module:MathUtil')

local OpponentDisplay = Lua.import('Module:OpponentDisplay/Custom')
local RatingsStorageFactory = Lua.import('Module:Ratings/Storage/Factory')
local RatingsStorageUtil = Lua.import('Module:Ratings/Storage/Util')

local Component = Lua.import('Module:Widget/Component')
local WidgetUtil = Lua.import('Module:Widget/Util')
local PlacementChange = Lua.import('Module:Widget/Standings/PlacementChange')
local RatingsGraphRow = Lua.import('Module:Widget/Ratings/GraphRow')
local RatingsGraphToggle = Lua.import('Module:Widget/Ratings/GraphToggle')
local RatingsTable = Lua.import('Module:Widget/Ratings/Table')
local TableWidgets = Lua.import('Module:Widget/Table2/All')

local DEFAULT_DATA_PROVIDER_LOGOS = {
	extension = 'SAP_logo.svg',
}

local defaultProps = {
	teamLimit = 20,
}

---@param props {teamLimit: integer?, showGraph: boolean?, isSmallerVersion: boolean?, storageType: string?,
---dataPage: string?, getRankings: RatingsDisplayGetRankings?, dataProviderLogo: string?, rankingsPage: string?}
---@return VNode
local function RatingsList(props)
	local teamLimit = tonumber(props.teamLimit) or defaultProps.teamLimit
	local showGraph = Logic.readBool(props.showGraph)
	local isSmallerVersion = Logic.readBool(props.isSmallerVersion)

	local getRankings = RatingsStorageFactory.createGetRankings {
		storageType = props.storageType,
		dataPage = props.dataPage,
		getRankings = props.getRankings,
	}
	local teams = Array.map(getRankings(teamLimit), RatingsStorageUtil.toTeamEntry)

	local anyTeam = teams[1]

	local columns = {
		{ align = 'right' },
		{ align = 'left' },
		{ align = 'left' },
		{ align = 'right' },
		{ align = 'left' },
		{ align = 'center' },
	}

	local headerCells = WidgetUtil.collect(
		TableWidgets.CellHeader { attributes = { ['data-ranking-table-cell'] = 'rank' }, children = 'Rank' },
		TableWidgets.CellHeader { attributes = { ['data-ranking-table-cell'] = 'change' }, children = '+/-' },
		TableWidgets.CellHeader { attributes = { ['data-ranking-table-cell'] = 'team' }, children = 'Team' },
		TableWidgets.CellHeader { attributes = { ['data-ranking-table-cell'] = 'rating' }, children = 'Points' },
		TableWidgets.CellHeader { attributes = { ['data-ranking-table-cell'] = 'region' }, children = 'Region' },
		showGraph and TableWidgets.CellHeader {
			attributes = { ['data-ranking-table-cell'] = 'graph' },
			children = Icon.makeIcon { iconName = 'chart' }
		} or nil
	)

	local teamRows = Array.map(teams, function(team, index)
		local changeText = (not team.change and 'NEW') or PlacementChange { change = team.change }

		local rowClasses = {}
		local isEven = team.rank % 2 == 0
		if isEven then
			table.insert(rowClasses, 'ranking-table__row--even')
		end
		if team.rank > 5 and isSmallerVersion then
			table.insert(rowClasses, 'ranking-table__row--overfive')
		end

		local teamRow = TableWidgets.Row {
			children = WidgetUtil.collect(
				TableWidgets.Cell { attributes = { ['data-ranking-table-cell'] = 'rank' }, children = team.rank },
				TableWidgets.Cell { attributes = { ['data-ranking-table-cell'] = 'change' }, children = changeText },
				TableWidgets.Cell {
					attributes = { ['data-ranking-table-cell'] = 'team' },
					children = OpponentDisplay.BlockOpponent { opponent = team.opponent, teamStyle = 'hybrid' }
				},
				TableWidgets.Cell {
					attributes = { ['data-ranking-table-cell'] = 'rating' },
					children = MathUtil.round(team.rating)
				},
				TableWidgets.Cell {
					attributes = { ['data-ranking-table-cell'] = 'region' },
					children = Flags.Icon { flag = team.region } .. Flags.CountryName { flag = team.region }
				},
				showGraph and TableWidgets.Cell {
					attributes = {
						class = 'ranking-table__toggle-graph-cell',
						['data-ranking-table-cell'] = 'graph'
					},
					children = RatingsGraphToggle { index = index }
				} or nil
			),
			classes = rowClasses,
		}

		return {
			teamRow,
			showGraph and RatingsGraphRow { entry = team, index = index, defaultMaxY = teamLimit, colspan = #columns } or nil,
		}
	end)

	return RatingsTable {
		columns = columns,
		headerCells = headerCells,
		rows = Array.flatten(teamRows),
		lastUpdated = anyTeam.progression[#anyTeam.progression].date,
		dataProviderLogo = props.dataProviderLogo or DEFAULT_DATA_PROVIDER_LOGOS[props.storageType],
		isSmallerVersion = isSmallerVersion,
		rankingsPage = props.rankingsPage,
	}
end

return Component.component(RatingsList, defaultProps)
