---
-- @Liquipedia
-- page=Module:MatchSummary/Ffa
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local CustomMatchSummary = {}

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Info = Lua.import('Module:Info', {loadData = true})
local Logic = Lua.import('Module:Logic')

local DisplayHelper = Lua.import('Module:MatchGroup/Display/Helper')
local MatchGroupUtil = Lua.import('Module:MatchGroup/Util/Custom')
local SummaryHelper = Lua.import('Module:MatchSummary/Base/Ffa')

local MatchSummaryWidgets = Lua.import('Module:Widget/Match/Summary/Ffa/All')
local Html = Lua.import('Module:Widget/Html')
local IconWidget = Lua.import('Module:Widget/Image/Icon/Fontawesome')
local WidgetUtil = Lua.import('Module:Widget/Util')

---@param mode string?
---@return string?
local function getModeDisplay(mode)
	if not mode then
		return nil
	end
	return Info.modes[mode:lower()]
end

---@param mode string?
---@return MatchSummaryFfaContentItem?
local function getModeItem(mode)
	local modeDisplay = getModeDisplay(mode)
	if not modeDisplay then
		return
	end
	return {
		icon = Html.I{
			classes = {'fas', 'fa-cog', 'fa-fw'},
			css = {['font-size'] = '0.875rem'},
			attributes = {title = 'Mode'},
		},
		content = Html.Span{children = modeDisplay},
	}
end

---@param comment string?
---@return MatchSummaryFfaContentItem?
local function getCommentItem(comment)
	if not comment then
		return
	end
	return {
		icon = IconWidget{iconName = 'comment', size = '0.875rem', additionalClasses = {'fa-fw'}},
		content = Html.Span{children = comment},
	}
end

---@param rawCasters {name:string, displayName: string, flag: string?}[]?
---@return MatchSummaryFfaContentItem?
local function getCasterItem(rawCasters)
	if Logic.isEmpty(rawCasters) then
		return
	end
	---@cast rawCasters -nil
	local casters = DisplayHelper.createCastersDisplay(rawCasters)
	if #casters == 0 then
		return
	end
	return {
		icon = IconWidget{
			iconName = 'casters',
			size = '0.875rem',
			additionalClasses = {'fa-fw'},
			hover = 'Caster' .. (#casters > 1 and 's' or ''),
		},
		content = Html.Span{children = Array.interleave(casters, ', ')},
	}
end

---@param match FFAMatchGroupUtilMatch
---@return VNode[]
local function matchInformation(match)
	return {
		MatchSummaryWidgets.ContentItemContainer{
			collapsible = true,
			collapsed = true,
			contentClass = 'panel-content__game-schedule',
			title = 'Match Information',
			items = WidgetUtil.collect(
				getModeItem(match.mode),
				getCasterItem(match.extradata.casters),
				getCommentItem(match.comment)
			),
		},
		MatchSummaryWidgets.Mvp(match.extradata.mvp),
	}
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
				matchInformation(match),
				SummaryHelper.standardMatch(match)
			)
		}
	}}
end

return CustomMatchSummary
