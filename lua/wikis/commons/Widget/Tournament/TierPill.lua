---
-- @Liquipedia
-- page=Module:Widget/Tournament/TierPill
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Tier = Lua.import('Module:Tier/Utils')

local Component = Lua.import('Module:Widget/Component')
local Html = Lua.import('Module:Widget/Html')
local WidgetUtil = Lua.import('Module:Widget/Util')

---@class TournamentTierPillProps
---@field tournament StandardTournament

local TIER_CLASSES = {
	[1] = 'tier1',
	[2] = 'tier2',
	[3] = 'tier3',
	[4] = 'tier4',
	[5] = 'tier5',
}

---@param props TournamentTierPillProps
---@return VNode?
local function TournamentTierPill(props)
	local tournament = props.tournament
	if not tournament then
		return
	end

	local tierShort, tierTypeShort = Tier.toShortName(tournament.liquipediaTier, tournament.liquipediaTierType)
	local tierClass = TIER_CLASSES[Tier.toIdentifier(tournament.liquipediaTier)] or 'misc'

	return Html.Span{
		classes = {'tournament-tier-badge'},
		children = WidgetUtil.collect(
			tierShort and Html.Span{
				classes = {'tournament-tier-badge__chip', 'tournament-tier-badge__chip--' .. tierClass},
				children = tierShort,
			} or nil,
			Html.Span{
				classes = WidgetUtil.collect(
					'tournament-tier-badge__text',
					tierTypeShort and 'tournament-tier-badge__text--type' or nil
				),
				children = tierTypeShort or 'Tier',
			}
		),
	}
end

return Component.component(TournamentTierPill)
