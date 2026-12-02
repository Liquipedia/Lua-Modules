---
-- @Liquipedia
-- page=Module:Widget/QualificationTimelineEvent
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local MatchGroupUtil = Lua.import('Module:MatchGroup/Util/Custom')
local Logic = Lua.import('Module:Logic')
local String = Lua.import('Module:StringUtils')
local Table = Lua.import('Module:Table')

local Condition = Lua.import('Module:Condition')
local ConditionNode = Condition.Node
local Comparator = Condition.Comparator
local ColumnName = Condition.ColumnName

local Component = Lua.import('Module:Widget/Component')
local GeneralCollapsible = Lua.import('Module:Widget/GeneralCollapsible/Default')
local Html = Lua.import('Module:Widget/Html')
local MatchButtonBar = Lua.import('Module:Widget/Match/ButtonBar')
local MatchCountdown = Lua.import('Module:Widget/Match/Countdown')
local MatchHeader = Lua.import('Module:Widget/Match/Header')
local MatchTournamentBar = Lua.import('Module:Widget/Match/TournamentBar')
local WidgetUtil = Lua.import('Module:Widget/Util')

---@class QualificationTimelineEvent: Widget
---@operator call(table): QualificationTimelineEvent
---@field matchData MatchGroupUtilMatch
local QualificationTimelineEvent = {}

---@param bracketId string
---@param matchId string
---@return MatchGroupUtilMatch
function QualificationTimelineEvent.parseMatch(bracketId, matchId)
	assert(bracketId, 'Missing bracket ID')
	assert(matchId, 'Missing match ID')

	local fullMatchId = bracketId .. '_' .. MatchGroupUtil.matchIdFromKey(matchId)

	local matchData = mw.ext.LiquipediaDB.lpdb('match2', {
		conditions = tostring(ConditionNode(ColumnName('match2id'), Comparator.eq, fullMatchId)),
		limit = 1
	})[1]

	assert(matchData, 'Match bracketId= ' .. bracketId .. ' matchId=' .. matchId .. ' not found')

	return MatchGroupUtil.matchFromRecord(matchData)
end

---@private
---@param matchData MatchGroupUtilMatch
---@return VNode
function QualificationTimelineEvent._buildHeader(matchData)
	return Html.Div{
		classes = {'qualification-timeline-event__header'},
		children = {
			MatchCountdown{match = matchData},
			MatchHeader{
				match = matchData,
				teamStyle = 'dynamic'
			},
		}
	}
end

---@private
---@param props table
---@return VNode?
function QualificationTimelineEvent._buildResults(props)
	---@type VNode[]
	local results = {}
	for key, _, index in Table.iter.pairsByPrefix(props, 'bg', {requireIndex = false}) do
		local backgroundClass = props[key]
		local resultText = props['result' .. index]
		if index == 1 and not resultText then
			resultText = props['result']
		end
		if not resultText then
			break
		end
		table.insert(results, Html.Div{
			classes = {'qualification-timeline-event__result'},
			attributes = {['data-result-type'] = backgroundClass},
			children = String.convertWikiListToHtmlList(resultText)
		})
	end
	if Table.isEmpty(results) then
		return
	end
	return Html.Div{
		classes = {'qualification-timeline-event__results'},
		children = results,
	}
end

---@private
---@param explanation Renderable|Renderable[]?
---@return VNode?
function QualificationTimelineEvent._buildExplanation(explanation)
	if Logic.isEmpty(explanation) then
		return
	end
	return GeneralCollapsible{
		classes = {'qualification-timeline-event__explanation'},
		title = 'Show explanation',
		shouldCollapse = true,
		children = explanation,
	}
end

---@param props table
---@return VNode
function QualificationTimelineEvent.render(props)
	local match = QualificationTimelineEvent.parseMatch(
		props.id, props.matchid
	)

	return Html.Div{
		classes = {'qualification-timeline-event'},
		children = WidgetUtil.collect(
			QualificationTimelineEvent._buildHeader(match),
			Html.Div{
				classes = {'qualification-timeline-event__tournament'},
				children = MatchTournamentBar{match = match},
			},
			QualificationTimelineEvent._buildResults(props),
			QualificationTimelineEvent._buildExplanation(props.explanation),
			MatchButtonBar{
				match = match,
				variant = 'primary',
			}
		)
	}
end

return Component.component(QualificationTimelineEvent.render)
