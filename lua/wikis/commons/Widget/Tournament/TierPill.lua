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
local Label = Lua.import('Module:Widget/Basic/Label')
local WidgetUtil = Lua.import('Module:Widget/Util')

---@class TournamentTierPillProps
---@field tournament StandardTournament

---@param props TournamentTierPillProps
---@return VNode?
local function TournamentTierPill(props)
	local tournament = props.tournament
	if not tournament then
		return
	end

	local tierShort, tierTypeShort = Tier.toShortName(tournament.liquipediaTier, tournament.liquipediaTierType)
	local tierIdentifier = Tier.toIdentifier(tournament.liquipediaTier)
	local isNumberedTier = type(tierIdentifier) == 'number' and tierIdentifier >= 1 and tierIdentifier <= 5

	return Html.Span{
		classes = {'tournament-tier-badge'},
		children = WidgetUtil.collect(
			tierShort and Label{
				labelScheme = 'tier',
				labelScale = 0.8,
				attributes = {['data-tier'] = isNumberedTier and tostring(tierIdentifier) or 'misc'},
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
