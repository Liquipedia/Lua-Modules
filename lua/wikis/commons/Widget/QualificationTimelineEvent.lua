---
-- @Liquipedia
-- page=Module:Widget/QualificationTimelineEvent
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Class = Lua.import('Module:Class')
local Countdown = Lua.import('Module:Countdown')
local DateExt = Lua.import('Module:Date/Ext')
local Info = Lua.import('Module:Info', {loadData = true})
local LeagueIcon = Lua.import('Module:LeagueIcon')
local MatchGroupUtil = Lua.import('Module:MatchGroup/Util/Custom')
local OpponentDisplay = Lua.import('Module:OpponentDisplay/Custom')
local String = Lua.import('Module:StringUtils')
local Table = Lua.import('Module:Table')
local Tournament = Lua.import('Module:Tournament')

local Condition = Lua.import('Module:Condition')
local ConditionNode = Condition.Node
local Comparator = Condition.Comparator
local ColumnName = Condition.ColumnName

local Widget = Lua.import('Module:Widget')
local HtmlWidgets = Lua.import('Module:Widget/Html/All')
local Div = HtmlWidgets.Div
local Link = Lua.import('Module:Widget/Basic/Link')
local MatchPageButton = Lua.import('Module:Widget/Match/PageButton')
local Span = HtmlWidgets.Span
local Td = HtmlWidgets.Td
local Tr = HtmlWidgets.Tr
local WidgetUtil = Lua.import('Module:Widget/Util')

---@class QualificationTimelineEvent: Widget
---@operator call(table): QualificationTimelineEvent
---@field matchData MatchGroupUtilMatch
local QualificationTimelineEvent = Class.new(Widget,
	---@param self self
	---@param input table
	function (self, input)
		local bracketId = input.id
		local matchId = input.matchid
		assert(bracketId, 'Missing bracket ID')
		assert(matchId, 'Missing match ID')

		local fullMatchId = bracketId .. '_' .. MatchGroupUtil.matchIdFromKey(matchId)

		local matchData = MatchGroupUtil.matchFromRecord(mw.ext.LiquipediaDB.lpdb('match2', {
			conditions = tostring(ConditionNode(ColumnName('match2id'), Comparator.eq, fullMatchId)),
			limit = 1
		})[1])

		assert(matchData, 'Match bracketId= ' .. bracketId .. ' matchId=' .. matchId .. ' not found')

		self.matchData = matchData
	end
)

---@private
---@param opponent standardOpponent
---@param isWinner boolean
---@return string|Widget
function QualificationTimelineEvent._buildInlineScore(opponent, isWinner)
	local inlineScore = OpponentDisplay.InlineScore(opponent)
	if isWinner then
		return HtmlWidgets.B{children = inlineScore}
	end
	return inlineScore
end

---@private
---@return Widget
function QualificationTimelineEvent:_buildHeader()
	local opponents = self.matchData.opponents
	local matchWinner = self.matchData.winner
	return Tr{children = {
		Td{
			classes = {'team-left'},
			css = matchWinner == 1 and {['font-weight'] = 'bold'} or nil,
			children = {
				Span{
					classes = {'mobile-hide'},
					children = OpponentDisplay.InlineOpponent{
						flip = true,
						opponent = opponents[1]
					}
				},
				Span{
					classes = {'mobile-only'},
					children = OpponentDisplay.InlineOpponent{
						flip = true,
						opponent = opponents[1],
						teamStyle = 'short'
					}
				}
			}
		},
		Td{
			classes = {'versus'},
			css = {
				width = '50px',
				['white-space'] = 'nowrap'
			},
			children = {
				QualificationTimelineEvent._buildInlineScore(opponents[1], matchWinner == 1),
				' : ',
				QualificationTimelineEvent._buildInlineScore(opponents[2], matchWinner == 2),
			}
		},
		Td{
			classes = {'team-right'},
			css = matchWinner == 2 and {['font-weight'] = 'bold'} or nil,
			children = {
				Span{
					classes = {'mobile-hide'},
					children = OpponentDisplay.InlineOpponent{
						opponent = opponents[2]
					}
				},
				Span{
					classes = {'mobile-only'},
					children = OpponentDisplay.InlineOpponent{
						opponent = opponents[2],
						teamStyle = 'short'
					}
				}
			}
		},
	}}
end

---@private
---@return Widget
function QualificationTimelineEvent:_buildMatchOverview()
	local matchData = self.matchData
	local tournament = Tournament.partialTournamentFromMatch(matchData)
	local tournamentLink = mw.title.makeTitle(0, matchData.pageName, matchData.section).fullText

	return Tr{children = {
		Td{
			classes = {'match-filler'},
			attributes = {colspan = 3},
			children = {
				Div{
					css = {
						height = '20px',
						['margin-top'] = '3px',
						float = 'left',
						['vertical-align'] = 'middle'
					},
					children = Countdown.create(Table.merge(
						{
							date = DateExt.toCountdownArg(matchData.timestamp, matchData.timezoneId),
							timestamp = matchData.timestamp,
							finished = matchData.finished,
							rawdatetime = true,
						},
						matchData.stream
					))
				},
				Div{
					css = {
						float = 'right',
						['white-space'] = 'nowrap'
					},
					children = {
						Span{
							css = {
								float = 'right',
								['vertical-aligh'] = 'middle',
							},
							children = LeagueIcon.display{
								icon = tournament.icon,
								iconDark = tournament.iconDark,
								link = tournamentLink,
								name = tournament.displayName,
								options = { noTemplate = true }
							}
						},
						'&nbsp;',
						Div{
							css = {
								overflow = 'hidden',
								['text-overflow'] = 'ellipsis',
								width = 'calc(100%-10px)',
								['vertical-align'] = 'middle',
								['white-space'] = 'nowrap',
								height = '20px',
								['margin-top'] = '3px'
							},
							children = Link{
								link = tournamentLink,
								children = HtmlWidgets.Span{
									children = (matchData.section ~= 'Results' and #matchData.opponents <= 2 and {
										tournament.displayName,
										' - ',
										matchData.section
									} or {
										tournament.displayName
									})
								}
							}
						}
					}
				}
			}
		}
	}}
end

---@private
---@return Widget?
function QualificationTimelineEvent:_buildMatchPageButton()
	if not Info.config.match2.matchPage then
		return
	end
	return Tr{children = {
		Td{
			css = {
				['text-align'] = 'center'
			},
			attributes = {colspan = 3},
			children = MatchPageButton{match = self.matchData}
		}
	}}
end

---@private
---@return Widget[]
function QualificationTimelineEvent:_buildResults()
	---@type Widget[]
	local results = {}
	for key, _, index in Table.iter.pairsByPrefix(self.props, 'bg', {requireIndex = false}) do
		local backgroundClass = self.props[key]
		local resultText = self.props['result' .. index]
		if index == 1 and not resultText then
			resultText = self.props['result']
		end
		if not resultText then
			break
		end
		table.insert(results, Tr{children = Td{
			classes = {'bg-' .. backgroundClass},
			attributes = {colspan = 3},
			children = String.convertWikiListToHtmlList(resultText)
		}})
	end
	return results
end

---@return Widget
function QualificationTimelineEvent:render()
	return HtmlWidgets.Table{
		classes = {'wikitable', 'infobox_matches_content', 'wikitable-striped'},
		css = {
			['max-width'] = '1050px',
			['margin-left'] = 0,
			border = '1px'
		},
		children = WidgetUtil.collect(
			self:_buildHeader(),
			self:_buildMatchOverview(),
			self:_buildMatchPageButton(),
			self:_buildResults()
		)
	}
end

return QualificationTimelineEvent
