---
-- @Liquipedia
-- page=Module:Features/PrizePool/Components/CurrencySwitch
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Currency = Lua.import('Module:Currency')

local PrizePoolTypes = Lua.import('Module:Features/PrizePool/Types')

local Component = Lua.import('Module:Widget/Component')
local Html = Lua.import('Module:Widget/Html')
local SwitchPill = Lua.import('Module:Widget/ContentSwitch/Pill')
local WidgetUtil = Lua.import('Module:Widget/Util')

local BASE_CURRENCY = PrizePoolTypes.BASE_CURRENCY

--- Wraps the table in a switch between its currencies; the money columns carry the matching toggle index.
---@param props {currencies: string[], switchGroupId: integer, children: Renderable|Renderable[]}
---@return VNode
local function PrizePoolCurrencySwitch(props)
	local currencies = props.currencies

	-- Default to the first local (non-base) currency; fall back to 1 if somehow all are USD.
	local defaultActive = math.max(Array.indexOf(currencies, function(code) return code ~= BASE_CURRENCY end), 1)

	return Html.Div{
		classes = {'prizepool-currency-switch', 'toggle-area', 'toggle-area-' .. defaultActive},
		attributes = {['data-toggle-area'] = defaultActive},
		children = WidgetUtil.collect(
			SwitchPill{
				switchGroup = 'prize-pool-currency-' .. props.switchGroupId,
				storeValue = false,
				defaultActive = defaultActive,
				size = 'extrasmall',
				variant = 'generic',
				tabs = Array.map(currencies, function(code)
					return {label = Currency.display(code), value = code:lower()}
				end),
			},
			props.children
		),
	}
end

return Component.component(PrizePoolCurrencySwitch)
