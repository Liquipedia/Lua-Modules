---
-- @Liquipedia
-- page=Module:Widget/Tournament/TierLabel
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local String = Lua.import('Module:StringUtils')
local Table = Lua.import('Module:Table')
local Tier = Lua.import('Module:Tier/Utils')

local Component = Lua.import('Module:Widget/Component')
local Label = Lua.import('Module:Widget/Basic/Label')

---@class TournamentTierLabelProps
---@field tier string|integer?
---@field labelScale number?
---@field attributes table<string, string>?

---@param props TournamentTierLabelProps
---@return VNode?
local function TournamentTierLabel(props)
	local tierShort = Tier.toShortName(props.tier)
	if String.isEmpty(tierShort) then
		return
	end
	local identifier = Tier.toIdentifier(props.tier)
	local isNumberedTier = type(identifier) == 'number' and identifier >= 1 and identifier <= 5
	return Label{
		labelScheme = 'tier',
		labelScale = props.labelScale,
		attributes = Table.merge(props.attributes, {['data-tier'] = isNumberedTier and tostring(identifier) or 'misc'}),
		children = tierShort,
	}
end

return Component.component(TournamentTierLabel)
