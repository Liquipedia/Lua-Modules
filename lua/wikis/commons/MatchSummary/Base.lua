---
-- @Liquipedia
-- page=Module:MatchSummary/Base
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Abbreviation = Lua.import('Module:Abbreviation')
local Array = Lua.import('Module:Array')
local FnUtil = Lua.import('Module:FnUtil')
local Logic = Lua.import('Module:Logic')
local Map = Lua.import('Module:Map')
local Table = Lua.import('Module:Table')
local VodLink = Lua.import('Module:VodLink')

local MatchGroupUtil = Lua.import('Module:MatchGroup/Util/Custom')
local DisplayHelper = Lua.import('Module:MatchGroup/Display/Helper')
local DropdownContainer = Lua.import('Module:Widget/Basic/Dropdown/Container')
local DropdownItem = Lua.import('Module:Widget/Basic/Dropdown/Item')
local Html = Lua.import('Module:Widget/Html')
local MatchSummaryWidgets = Lua.import('Module:Widget/Match/Summary/All')
local MatchHeader = Lua.import('Module:Widget/Match/Header')
local MatchCountdown = Lua.import('Module:Widget/Match/Countdown')
local MatchButtonBar = Lua.import('Module:Widget/Match/ButtonBar')
local WidgetUtil = Lua.import('Module:Widget/Util')

local TBD = Abbreviation.make{text = 'TBD', title = 'To Be Determined'}

---@class CustomMatchSummaryInterface
---@field createBody? fun(match: MatchGroupUtilMatch): Renderable|Renderable[] @deprecated
---@field createGames? fun(match: MatchGroupUtilMatch): Renderable|Renderable[] @deprecated (but better than createBody)
---@field createGame? fun(game: table, gameIndex: integer): Renderable|Renderable[] @deprecated
---@field GameRow? Component<MatchSummaryGameRowProps>
---@field buildGameRowProps? fun(
---match: MatchGroupUtilMatch, game: MatchGroupUtilGame, gameIndex: integer): T: MatchSummaryGameRowProps
---@field GameDetail? fun(game: MatchGroupUtilGame, index: integer): Renderable?
---@field gameFilter? fun(game: MatchGroupUtilGame): boolean
---@field buildCharacterBanData? fun(games: MatchGroupUtilGame[], maxNumberOfBans?: integer): table[]
---@field createFooter? fun(match: MatchGroupUtilMatch): Renderable|Renderable[]

---@class MatchSummaryOptions
---@field teamStyle? teamStyle
---@field width? string|fun(match: MatchGroupUtilMatch): string?
---@field noScore? boolean
---@field maxBans? integer
---@field showDetail? fun(match: MatchGroupUtilMatch): boolean
---@field mapVetoPreprocessOptions {game: string?, emptyMapDisplay: string?, useLpdb: boolean?}?

---@class MatchSummary
local MatchSummary = {}

---Default header function
---@param match MatchGroupUtilMatch
---@param options MatchSummaryOptions?
---@return VNode
function MatchSummary.createHeader(match, options)
	options = options or {}

	return Html.Fragment{
		children = {
			MatchCountdown{
				match = match,
			},
			MatchHeader{
				match = match,
				teamStyle = options.teamStyle or 'dynamic',
			}
		}
	}
end

-- Default body function
---@param match MatchGroupUtilMatch
---@param CustomMatchSummary CustomMatchSummaryInterface
---@param options MatchSummaryOptions?
---@return Renderable[]
function MatchSummary.createDefaultBody(match, CustomMatchSummary, options)
	options = options or {}

	local buildCharacterBanData = CustomMatchSummary.buildCharacterBanData or MatchSummary.buildCharacterBanData
	local characterBansData = buildCharacterBanData(match.games, options.maxBans or 0)

	local createGames = CustomMatchSummary.createGames
	local createGame = CustomMatchSummary.createGame
	local GameRow = CustomMatchSummary.GameRow
	local GameDetail = CustomMatchSummary.GameDetail

	local nodes
	if GameRow then
		local sets = match.submatches or {}

		local gameFilterFunction = CustomMatchSummary.gameFilter or function() return true end
		---@type fun(game: MatchGroupUtilGame, gameIndex: integer): MatchSummaryGameRowProps
		local gameRowPropsFunction = CustomMatchSummary.buildGameRowProps and FnUtil.curry(
			CustomMatchSummary.buildGameRowProps, match
		) or function (game, gameIndex)
			return {
				game = game,
				gameIndex = gameIndex,
			}
		end

		-- With one set for all matches, or one game per set, it's redundant to show set level info.
		if #sets > 1 and #sets < #match.games then
			nodes = Array.map(sets, function(set)
				return MatchSummaryWidgets.GamesContainer{
					gamesSectionName = set.header or ('Set ' .. set.subgroup),
					gamesSectionResult = MatchSummaryWidgets.SetHeader{
						set = Table.merge(set, {games = Array.filter(set.games, gameFilterFunction)}),
					},
					children = Array.map(set.games, function(game, gameIndex)
						if not gameFilterFunction(game) then
							return
						end
						return GameRow(gameRowPropsFunction(game, gameIndex))
					end)
				}
			end)
		else
			nodes = MatchSummaryWidgets.GamesContainer{
				children = Array.map(match.games, function(game, gameIndex)
					if not gameFilterFunction(game) then
						return
					end
					return GameRow(gameRowPropsFunction(game, gameIndex))
				end)
			}
		end
	elseif createGames then
		nodes = createGames(match)
	elseif createGame then
		nodes = Array.map(match.games, createGame)
	end

	nodes = MatchSummary._createBodyWithDetail(match, nodes, GameDetail, options, CustomMatchSummary.gameFilter)

	return WidgetUtil.collect(
		nodes,
		MatchSummaryWidgets.Mvp(match.extradata.mvp),
		MatchSummaryWidgets.MapVeto(MatchSummary.preProcessMapVeto(
			match.extradata.mapveto, options.mapVetoPreprocessOptions or {game = match.game}
		)),
		MatchSummaryWidgets.CharacterBanTable{bans = characterBansData, date = match.date}
	)
end

---@private
---@param match MatchGroupUtilMatch
---@param overview? Renderable|Renderable[]
---@param gameDetail? fun(game: MatchGroupUtilGame, index: integer): Renderable?
---@param options MatchSummaryOptions
---@param gameFilter? fun(game: MatchGroupUtilGame): boolean
---@return Renderable|Renderable[]?
function MatchSummary._createBodyWithDetail(match, overview, gameDetail, options, gameFilter)
	if gameDetail == nil then
		return overview
	end

	local showDetail = options.showDetail or function () return true end

	if not showDetail(match) then
		return overview
	end

	---@type VNode[]
	local dropdownLabels = {
		Html.Div{
			attributes = {['data-toggle-area-content'] = 1},
			children = 'Overview',
		}
	}
	---@type VNode[]
	local dropdownItems = {
		DropdownItem{
			classes = {'toggle-area-button'},
			attributes = {['data-toggle-area-btn'] = 1},
			children = 'Overview'
		}
	}

	---@type VNode[]
	local children = {
		Html.Div{
			attributes = {['data-toggle-area-content'] = 1},
			children = overview,
		},
	}

	Array.forEach(match.games, function (game, index)
		if gameFilter and not gameFilter(game) then
			return
		end
		local gameDetailDisplay = gameDetail(game, index)
		if gameDetailDisplay == nil then
			return
		end

		table.insert(dropdownLabels, Html.Div{
			attributes = {['data-toggle-area-content'] = index + 1},
			children = {'Game ', index},
		})

		table.insert(dropdownItems, DropdownItem{
			classes = {'toggle-area-button'},
			attributes = {['data-toggle-area-btn'] = index + 1},
			children = {'Game ', index}
		})

		table.insert(children, Html.Div{
			attributes = {['data-toggle-area-content'] = index + 1},
			children = gameDetailDisplay,
		})
	end)

	if #children == 1 then
		return overview
	end

	return Html.Div{
		classes = {'brkts-popup-game-detail-container', 'toggle-area', 'toggle-area-1'},
		attributes = {['data-toggle-area'] = 1},
		children = WidgetUtil.collect(
			Html.Div{
				classes = {'brkts-popup-game-detail-container-header'},
				children = {
					Html.B{
						children = 'Game details'
					},
					DropdownContainer{
						alignRight = true,
						variant = 'inline',
						label = dropdownLabels,
						children = dropdownItems
					}
				}
			},
			children
		)
	}
end

---Default footer function
---@param match MatchGroupUtilMatch
---@return Renderable
function MatchSummary.createDefaultFooter(match)
	return MatchSummaryWidgets.Footer{children = WidgetUtil.collect(
		MatchSummary.makeVodDisplay(match.vod, match.games),
		DisplayHelper.makeLinksDisplay(match.links)
	)}
end

---@param matchVod string?
---@param games MatchGroupUtilGame[]
---@return Renderable[]
function MatchSummary.makeVodDisplay(matchVod, games)
	local vods = {}
	if matchVod then
		table.insert(vods, VodLink.display{
			vod = matchVod,
		})
	end

	Array.forEach(games, function(game, gameIndex)
		if not game.vod then
			return
		end
		table.insert(vods, VodLink.display{
			gamenum = gameIndex,
			vod = game.vod,
		})
	end)

	return vods
end

---Default createMatch function for usage in Custom MatchSummary
---@param matchData MatchGroupUtilMatch?
---@param CustomMatchSummary CustomMatchSummaryInterface
---@param options MatchSummaryOptions?
---@return VNode?
function MatchSummary.createMatch(matchData, CustomMatchSummary, options)
	if not matchData then
		return
	end

	local createBody = CustomMatchSummary.createBody or MatchSummary.createDefaultBody
	local createFooter = CustomMatchSummary.createFooter or MatchSummary.createDefaultFooter

	return Html.Fragment{children = WidgetUtil.collect(
		MatchSummary.createHeader(matchData, options),
		MatchSummaryWidgets.Body{
			children = WidgetUtil.collect(
				createBody(matchData, CustomMatchSummary, options),
				Html.Fragment{
					children = {
						MatchSummaryWidgets.Casters{casters = matchData.extradata.casters},
						MatchSummaryWidgets.MatchComment{
							children = WidgetUtil.collect(
								matchData.comment,
								DisplayHelper.createSubstitutesComment(matchData)
							)
						}
					}
				},
				createFooter(matchData)
			)
		},
		MatchButtonBar{match = matchData, showVods = false, variant = 'primary'} -- Vods are in the footer currently
	)}
end

---Default getByMatchId function for usage in Custom MatchSummary
---@param CustomMatchSummary CustomMatchSummaryInterface
---@param args table
---@param options MatchSummaryOptions?
---@return VNode
function MatchSummary.defaultGetByMatchId(CustomMatchSummary, args, options)
	assert(
		(
			type(CustomMatchSummary.createBody) == 'function' or
			type(CustomMatchSummary.createGame) == 'function' or
			type(CustomMatchSummary.createGames) == 'function' or
			CustomMatchSummary.GameRow
		),
		'One of createBody or createGame or createGames or GameRow must be implemented in Module:MatchSummary'
	)

	options = options or {}

	local match, bracketResetMatch = MatchGroupUtil.fetchMatchForBracketDisplay(
		args.bracketId, args.matchId)

	---@type (fun(match: MatchGroupUtilMatch):string?)|string|integer?
	local width = args.width or options.width or (args.config or {}).width
	if type(width) == 'function' then
		width = width(match)
	elseif Logic.isNumeric(width) then
		width = width .. 'px'
	end

	return MatchSummaryWidgets.Container{
		classes = args.classes,
		width = width,
		createMatch = function(matchData)
			return MatchSummary.createMatch(matchData, CustomMatchSummary, options)
		end,
		match = match,
		resetMatch = bracketResetMatch,
	}
end

---@param mapVetoes table
---@param options {game: string?, emptyMapDisplay: string?, useLpdb: boolean?}?
---@return MapVetoProps?
function MatchSummary.preProcessMapVeto(mapVetoes, options)
	if Logic.isEmpty(mapVetoes) then
		return
	end

	options = options or {}

	---@param map string?
	---@return {name: string, link: string?}
	local mapInputToDisplay = FnUtil.memoize(function(map)
		if Logic.isEmpty(map) then
			return {name = options.emptyMapDisplay or TBD}
		end
		---@cast map -nil
		if options.useLpdb then
			local mapData = Map.getMapByName(map)
			if mapData then
				return {name = mapData.displayName, link = mapData.pageName}
			end
			return {name = map}
		end
		if options.game then
			return {name = map, link = map .. '/' .. options.game}
		end
		return {name = map, link = map}
	end)

	return {
		firstVeto = tonumber(mapVetoes[1].vetostart),
		vetoFormat = mapVetoes[1].format,
		vetoRounds = Array.map(mapVetoes, function(vetoRound)
			return {
				type = vetoRound.type,
				map1 = mapInputToDisplay(vetoRound.team1 or vetoRound.decider),
				map2 = mapInputToDisplay(vetoRound.team2),
			}
		end)
	}
end

---@param games table[]
---@param maxNumberOfBans integer
---@return {[1]: string[], [2]: string[], start: integer?, label: string?}[]
function MatchSummary.buildCharacterBanData(games, maxNumberOfBans)
	return Array.map(games, function(game)
		local extradata = game.extradata or {}
		return {
			MatchSummary.buildCharacterList(extradata, 'team1ban', maxNumberOfBans),
			MatchSummary.buildCharacterList(extradata, 'team2ban', maxNumberOfBans),
			start = extradata.banstart,
		}
	end)
end

---@param data table
---@param prefix string
---@param maxNumberOfCharacters integer
---@return string[]
function MatchSummary.buildCharacterList(data, prefix, maxNumberOfCharacters)
	return Array.mapRange(1, maxNumberOfCharacters, function(index)
		return data[prefix .. index]
	end)
end

return MatchSummary
