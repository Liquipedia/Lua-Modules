---
-- @Liquipedia
-- page=Module:Widget/Match/Summary/Ffa/PointsDistribution
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')

local Component = Lua.import('Module:Widget/Component')
local Html = Lua.import('Module:Widget/Html')
local ContentItemContainer = Lua.import('Module:Widget/Match/Summary/Ffa/ContentItemContainer')
local Trophy = Lua.import('Module:Widget/Match/Summary/Ffa/Trophy')
local RankRange = Lua.import('Module:Widget/Match/Summary/Ffa/RankRange')

---@param props {scores: {rangeStart: integer?, rangeEnd: integer?, placementScore: number, killScore: number?}[]}
---@return VNode?
local function MatchSummaryFfaPointsDistribution(props)
	assert(props.scores, 'No scores provided')

	local hasKillPoints = Array.any(props.scores, function(slot)
		return slot.killScore ~= nil
	end)

	local hasPlacementScore = Array.any(props.scores, function(slot)
		return slot.placementScore ~= 0
	end)

	if not hasKillPoints and not hasPlacementScore then
		return nil
	end

	local function createItem(icon, title, placementPoints, killPoints)
		local function suffixPoints(score)
			return score .. ' ' .. 'point' .. (score ~= 1 and 's' or '')
		end
		local contentDisplay = {
			Html.Span{children = suffixPoints(placementPoints)},
			hasKillPoints and Html.Span{children = suffixPoints(killPoints)} or nil,
		}
		return {icon = icon, title = title, content = contentDisplay}
	end

	local header = {title = 'Placement', content = {
		Html.Span{children = Html.B{children = 'Placement Points'}},
		hasKillPoints and Html.Span{children = Html.B{children = 'Points per Kill'}} or nil,
	}}

	local placementItems = Array.map(props.scores, function(slot)
		local title = RankRange{rankStart = slot.rangeStart, rankEnd = slot.rangeEnd}
		local icon = Trophy{place = slot.rangeStart}

		return createItem(icon, title, slot.placementScore, slot.killScore)
	end)

	table.insert(placementItems, 1, header)

	return ContentItemContainer{collapsed = true, collapsible = true, title = 'Points Distribution',
		contentClass = 'panel-content__points-distribution',
		items = placementItems
	}
end

return Component.component(MatchSummaryFfaPointsDistribution)
