---
-- @Liquipedia
-- page=Module:MatchSummary/Ffa
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local OpponentDisplay = Lua.import('Module:OpponentDisplay/Custom')
local String = Lua.import('Module:StringUtils')
local Table = Lua.import('Module:Table')

local MatchGroupUtil = Lua.import('Module:MatchGroup/Util/Custom')
local SummaryHelper = Lua.import('Module:MatchSummary/Base/Ffa')

local Html = Lua.import('Module:Widget/Html')
local IconWidget = Lua.import('Module:Widget/Image/Icon/Fontawesome')
local MatchSummaryWidgets = Lua.import('Module:Widget/Match/Summary/Ffa/All')
local WidgetUtil = Lua.import('Module:Widget/Util')

local CustomMatchSummary = {}

local MARTIAL_ARTS_MAP = 'martial arts showdown'
local PLACEMENT_BG = {'cell--gold', 'cell--silver', 'cell--bronze', 'cell--copper'}
local STATUS_ICONS = {
	up = 'standings_up',
	stayup = 'standings_stayup',
	stay = 'standings_stay',
	staydown = 'standings_staydown',
	down = 'standings_down',
	trophy = 'firstplace',
	matchpoint = 'matchpoint',
}

---@class NarakaMatchOverviewRow
---@field value fun(opponent: table, index: integer): Renderable?
---@field class? fun(opponent: table): string?

---@class NarakaMatchOverviewColumn
---@field id string
---@field class string?
---@field icon string?
---@field sortable boolean?
---@field sortType string?
---@field header {value: string, mobileValue: string?}
---@field row NarakaMatchOverviewRow
---@field sortVal {value: fun(opponent: table, index: integer): any}?
---@field show (fun(match: table): boolean)?

---@param game table
---@return boolean
local function isMartialArts(game)
	return Array.any({game.map or '', game.mapDisplayName or ''}, function(name)
		return type(name) == 'string'
			and String.trim(name):lower():gsub('_', ' ') == MARTIAL_ARTS_MAP
	end)
end

---@param opponent table
---@param index integer
---@return integer
local function getMatchRank(opponent, index)
	return opponent.placement ~= -1 and opponent.placement or index
end

---@param place integer
---@param gameOpponent table?
---@return VNode
local function renderRank(place, gameOpponent)
	local display = gameOpponent and gameOpponent.status and gameOpponent.status ~= 'S'
		and '-' or tostring(MatchSummaryWidgets.RankRange{rankStart = place})

	return Html.Fragment{children = {
		MatchSummaryWidgets.Trophy{place = place, additionalClasses = {'panel-table__cell-icon'}},
		Html.Span{
			classes = gameOpponent and {'panel-table__cell-game__text'} or nil,
			children = display,
		},
	}}
end

---@type NarakaMatchOverviewColumn[]
local MATCH_COLUMNS = {
	{
		id = 'status',
		class = 'cell--status',
		show = function(match)
			return Table.any(match.extradata.placementinfo or {}, function(_, value)
				return value.status ~= nil
			end)
		end,
		header = {value = ''},
		row = {
			class = function(opponent)
				return 'bg-' .. (opponent.advanceBg or '')
			end,
			value = function(opponent)
				local icon = STATUS_ICONS[opponent.placementStatus]
				if icon then
					return IconWidget{iconName = icon}
				end
			end,
		},
	},
	{
		id = 'rank',
		class = 'cell--rank',
		icon = 'rank',
		sortable = true,
		sortType = 'rank',
		header = {value = 'Rank'},
		sortVal = {value = getMatchRank},
		row = {
			value = function(opponent, index)
				return renderRank(getMatchRank(opponent, index))
			end,
		},
	},
	{
		id = 'opponent',
		class = 'cell--team',
		icon = 'team',
		sortable = true,
		sortType = 'team',
		header = {value = 'Participant'},
		sortVal = {value = function(opponent) return opponent.name end},
		row = {
			value = function(opponent)
				return OpponentDisplay.BlockOpponent{
					opponent = opponent,
					overflow = 'ellipsis',
					teamStyle = 'hybrid',
					showPlayerTeam = true,
				}
			end,
		},
	},
	{
		id = 'totalPoints',
		class = 'cell--total-points',
		icon = 'points',
		sortable = true,
		sortType = 'total-points',
		header = {value = 'Total Points', mobileValue = 'Pts.'},
		sortVal = {value = function(opponent) return OpponentDisplay.InlineScore(opponent) end},
		row = {value = function(opponent) return OpponentDisplay.InlineScore(opponent) end},
	},
	{
		id = 'matchPoints',
		class = 'cell--match-points',
		icon = 'matchpoint',
		sortable = true,
		sortType = 'match-points',
		show = function(match)
			return not not (match.extradata.settings or {}).matchPointThreshold
		end,
		header = {value = 'MPe Game', mobileValue = 'MPe'},
		sortVal = {value = function(opponent) return opponent.matchPointReachedIn or 999 end},
		row = {
			value = function(opponent)
				return opponent.matchPointReachedIn and 'Game ' .. opponent.matchPointReachedIn or nil
			end,
		},
	},
	{
		id = 'startingPoints',
		class = 'cell--total-points',
		show = function(match)
			return Array.any(match.opponents, function(opponent)
				return (tonumber((opponent.extradata or {}).startingpoints) or 0) ~= 0
			end)
		end,
		header = {value = 'Pre-Match Points', mobileValue = 'Pre.'},
		row = {
			value = function(opponent)
				return tonumber((opponent.extradata or {}).startingpoints) or 0
			end,
		},
	},
}

---@type NarakaMatchOverviewColumn[]
local GAME_COLUMNS = {
	{
		id = 'placement',
		class = 'panel-table__cell__game-placement',
		icon = 'placement',
		header = {value = 'P'},
		row = {
			class = function(opponent) return PLACEMENT_BG[opponent.placement] end,
			value = function(opponent) return renderRank(opponent.placement, opponent) end,
		},
	},
	{
		id = 'kills',
		class = 'panel-table__cell__game-kills',
		icon = 'kills',
		header = {value = 'K'},
		row = {value = function(opponent) return (opponent.scoreBreakdown or {}).kills end},
	},
	{
		id = 'points',
		class = 'panel-table__cell__game-total-points',
		icon = 'points',
		header = {value = 'Pts.'},
		row = {value = function(opponent) return opponent.score end},
	},
}

---@param match table
---@param game table
---@return NarakaMatchOverviewColumn[]
local function getGameColumns(match, game)
	-- Martial Arts Showdown always displays placement only, even without showGameDetails.
	if isMartialArts(game) then
		return {GAME_COLUMNS[1]}
	end

	local showDetails = (match.extradata.settings or {}).showGameDetails
	return Array.filter(GAME_COLUMNS, function(column)
		if column.id == 'placement' then
			return not not showDetails
		elseif column.id == 'kills' then
			return showDetails ~= false
				and Table.any(match.extradata.placementinfo or {}, function(_, value)
					return value.killPoints ~= nil
				end)
		end
		return not showDetails
	end)
end

---@param column NarakaMatchOverviewColumn
---@return VNode
local function renderColumnHeader(column)
	return MatchSummaryWidgets.TableHeaderCell{
		class = column.class,
		icon = column.icon,
		mobileValue = column.header.mobileValue,
		sortable = column.sortable,
		sortType = column.sortType,
		value = column.header.value,
	}
end

---@param column NarakaMatchOverviewColumn
---@param opponent table
---@param index integer
---@return VNode
local function renderColumnCell(column, opponent, index)
	return MatchSummaryWidgets.TableRowCell{
		class = (column.class or '') .. ' ' .. (column.row.class and column.row.class(opponent) or ''),
		sortable = column.sortable,
		sortType = column.sortType,
		sortValue = column.sortVal and column.sortVal.value(opponent, index) or nil,
		value = column.row.value(opponent, index),
	}
end

---@param match table
---@return VNode
local function renderMatchOverview(match)
	local matchColumns = Array.filter(MATCH_COLUMNS, function(column)
		return not column.show or column.show(match)
	end)
	local columnsByGame = Array.map(match.games, function(game)
		return getGameColumns(match, game)
	end)
	local differentDates = Array.any(match.games, function(game)
		return game.date ~= match.date
	end)

	local headers = Array.map(matchColumns, renderColumnHeader)
	table.insert(headers, Html.Div{
		classes = {'panel-table__cell', 'cell--game-container-nav-holder'},
		attributes = {['data-js-battle-royale'] = 'game-nav-holder'},
		children = Html.Div{
			classes = {'panel-table__cell', 'cell--game-container'},
			attributes = {['data-js-battle-royale'] = 'game-container'},
			children = Array.map(match.games, function(game, gameIndex)
				return Html.Div{
					classes = {'panel-table__cell', 'cell--game'},
					children = {
						Html.Div{
							classes = {'panel-table__cell__game-head'},
							children = {
								Html.Div{
									classes = {'panel-table__cell__game-title'},
									children = {
										MatchSummaryWidgets.CountdownIcon{
											game = game,
											additionalClasses = {'panel-table__cell-icon'},
										},
										Html.Span{classes = {'panel-table__cell-text'}, children = 'Game ' .. gameIndex},
									},
								},
								differentDates and MatchSummaryWidgets.GameCountdown{game = game} or nil,
							},
						},
						Html.Div{
							classes = {'panel-table__cell__game-details'},
							children = Array.map(columnsByGame[gameIndex], renderColumnHeader),
						},
					},
				}
			end),
		},
	})

	local rows = Array.map(match.opponents, function(opponent, index)
		local cells = Array.map(matchColumns, function(column)
			return renderColumnCell(column, opponent, index)
		end)
		table.insert(cells, Html.Div{
			classes = {'panel-table__cell', 'cell--game-container'},
			attributes = {['data-js-battle-royale'] = 'game-container'},
			children = Array.map(opponent.games, function(gameOpponent, gameIndex)
				return Html.Div{
					classes = {'panel-table__cell', 'cell--game'},
					children = Array.map(columnsByGame[gameIndex], function(column)
						return renderColumnCell(column, gameOpponent, index)
					end),
				}
			end),
		})
		return MatchSummaryWidgets.TableRow{children = cells}
	end)

	return MatchSummaryWidgets.Table{children = Array.append(
		{MatchSummaryWidgets.TableHeader{children = headers}}, unpack(rows)
	)}
end

---@param props {bracketId: string, matchId: string}
---@return Renderable
function CustomMatchSummary.getByMatchId(props)
	local match = MatchGroupUtil.fetchMatchForBracketDisplay(props.bracketId, props.matchId)
	---@cast match FFAMatchGroupUtilMatch

	SummaryHelper.updateMatchOpponents(match)
	local scoringData = SummaryHelper.createScoringData(match)

	return Html.Fragment{children = {
		MatchSummaryWidgets.Header{matchId = match.matchId, games = match.games},
		MatchSummaryWidgets.Tab{
			matchId = match.matchId,
			idx = 0,
			children = WidgetUtil.collect(
				MatchSummaryWidgets.GamesSchedule{match = match},
				MatchSummaryWidgets.PointsDistribution{scores = scoringData},
				MatchSummaryWidgets.MatchInformation(match),
				renderMatchOverview(match)
			),
		},
	}}
end

return CustomMatchSummary
