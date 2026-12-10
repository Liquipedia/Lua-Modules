---
-- @Liquipedia
-- page=Module:Features/QualificationTimelineEvent/Components/Event
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Logic = Lua.import('Module:Logic')
local String = Lua.import('Module:StringUtils')

local Component = Lua.import('Module:Widget/Component')
local GeneralCollapsible = Lua.import('Module:Widget/GeneralCollapsible/Default')
local Html = Lua.import('Module:Widget/Html')
local MatchButtonBar = Lua.import('Module:Widget/Match/ButtonBar')
local MatchCountdown = Lua.import('Module:Widget/Match/Countdown')
local MatchHeader = Lua.import('Module:Widget/Match/Header')
local MatchTournamentBar = Lua.import('Module:Widget/Match/TournamentBar')
local WidgetUtil = Lua.import('Module:Widget/Util')

---@param match MatchGroupUtilMatch
---@return VNode
local function buildHeader(match)
	return Html.Div{
		classes = {'qualification-timeline-event__header'},
		children = {
			MatchCountdown{match = match},
			MatchHeader{
				match = match,
				teamStyle = 'dynamic'
			},
		}
	}
end

---@param results QualificationTimelineEventResult[]
---@return VNode?
local function buildResults(results)
	if Logic.isEmpty(results) then
		return
	end
	return Html.Div{
		classes = {'qualification-timeline-event__results'},
		children = Array.map(results, function(result)
			return Html.Div{
				classes = {'qualification-timeline-event__result'},
				attributes = {['data-result-type'] = result.type},
				children = String.convertWikiListToHtmlList(result.text)
			}
		end),
	}
end

---@param explanation Renderable|Renderable[]?
---@return VNode?
local function buildExplanation(explanation)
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

---@param props {match: MatchGroupUtilMatch, results: QualificationTimelineEventResult[],
---explanation: Renderable|Renderable[]?}
---@return VNode
local function QualificationTimelineEvent(props)
	local match = props.match

	return Html.Div{
		classes = {'qualification-timeline-event'},
		children = WidgetUtil.collect(
			buildHeader(match),
			Html.Div{
				classes = {'qualification-timeline-event__tournament'},
				children = MatchTournamentBar{match = match},
			},
			buildResults(props.results),
			buildExplanation(props.explanation),
			MatchButtonBar{
				match = match,
				variant = 'primary',
			}
		)
	}
end

return Component.component(QualificationTimelineEvent)
