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
local TierLabel = Lua.import('Module:Widget/Tournament/TierLabel')
local WidgetUtil = Lua.import('Module:Widget/Util')

---@class TournamentTierPillProps
---@field tournament StandardTournament

---@param props TournamentTierPillProps
---@return VNode
local function TournamentTierPill(props)
	local tournament = props.tournament
	local _, tierTypeShort = Tier.toShortName(tournament.liquipediaTier, tournament.liquipediaTierType)

	return Html.Span{
		classes = {'tournament-tier-badge'},
		children = WidgetUtil.collect(
			TierLabel{tier = tournament.liquipediaTier, labelScale = 0.8},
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
