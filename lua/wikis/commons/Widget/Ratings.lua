---
-- @Liquipedia
-- page=Module:Widget/Ratings
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Component = Lua.import('Module:Widget/Component')
local Html = Lua.import('Module:Widget/Html')
local ErrorBoundary = Lua.import('Module:Widget/ErrorBoundary')
local RatingsList = Lua.import('Module:Widget/Ratings/List')

local defaultProps = {
	teamLimit = 20,
	storageType = 'lpdb',
	showGraph = true,
	isSmallerVersion = false,
}

---@param props {teamLimit: integer?, storageType: string?, dataPage: string?, getRankings: RatingsDisplayGetRankings?,
---showGraph: boolean?, isSmallerVersion: boolean?, dataProviderLogo: string?, rankingsPage: string?}
---@return VNode
local function Ratings(props)
	return Html.Div {
		attributes = {
			class = 'ranking-table__wrapper',
		},
		children = {
			ErrorBoundary {
				children = {
					RatingsList {
						teamLimit = props.teamLimit,
						storageType = props.storageType,
						dataPage = props.dataPage,
						getRankings = props.getRankings,
						showGraph = props.showGraph,
						isSmallerVersion = props.isSmallerVersion,
						dataProviderLogo = props.dataProviderLogo,
						rankingsPage = props.rankingsPage,
					},
				},
				fallback = function()
					return Html.Div{children = 'Error loading ratings'}
				end,
			},
		},
	}
end

return Component.component(Ratings, defaultProps)
