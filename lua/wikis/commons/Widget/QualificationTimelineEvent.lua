---
-- @Liquipedia
-- page=Module:Widget/QualificationTimelineEvent
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local MatchGroupUtil = Lua.import('Module:MatchGroup/Util/Custom')
local String = Lua.import('Module:StringUtils')
local Table = Lua.import('Module:Table')

local Condition = Lua.import('Module:Condition')
local ConditionNode = Condition.Node
local Comparator = Condition.Comparator
local ColumnName = Condition.ColumnName

local Component = Lua.import('Module:Widget/Component')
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
function QualificationTimelineEvent._buildMatchOverview(matchData)
	return Html.Div{
		children = {
			MatchCountdown{match = matchData},
			MatchTournamentBar{match = matchData},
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
			classes = {'bg-' .. backgroundClass},
			children = String.convertWikiListToHtmlList(resultText)
		})
	end
	if Table.isEmpty(results) then
		return
	end
	return Html.Div{children = results}
end

---@param props table
---@return VNode
function QualificationTimelineEvent.render(props)
	local match = QualificationTimelineEvent.parseMatch(
		props.id, props.matchid
	)

	return Html.Div{
		classes = {'wikitable', 'infobox_matches_content', 'wikitable-striped'},
		children = WidgetUtil.collect(
			MatchHeader{
				match = match,
				teamStyle = 'dynamic'
			},
			QualificationTimelineEvent._buildMatchOverview(match),
			QualificationTimelineEvent._buildResults(props),
			MatchButtonBar{
				match = match,
				variant = 'primary',
			}
		)
	}
end

return Component.component(QualificationTimelineEvent.render)
