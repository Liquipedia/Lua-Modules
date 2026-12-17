---
-- @Liquipedia
-- page=Module:Features/PrizePool/Components/Summary
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Currency = Lua.import('Module:Currency')

local PrizePoolTypes = Lua.import('Module:Features/PrizePool/Types')

local Component = Lua.import('Module:Widget/Component')
local Html = Lua.import('Module:Widget/Html')
local WidgetUtil = Lua.import('Module:Widget/Util')

local BASE_CURRENCY = PrizePoolTypes.BASE_CURRENCY

--- The total prize money above the table; unset amounts show as TBA.
---@param props {baseMoney: string?, localMoney: string?, localCurrency: string?}
---@return VNode
local function PrizePoolSummary(props)
	-- a string: Currency.display concatenates the value
	local tba = tostring(Html.Abbr{title = 'To Be Announced', children = 'TBA'})
	local baseMoneyDisplay = Currency.display(BASE_CURRENCY, props.baseMoney or tba, {formatValue = true})

	local localCurrency = props.localCurrency
	local money = {baseMoneyDisplay}
	if localCurrency and localCurrency:upper() ~= BASE_CURRENCY then
		local localMoneyDisplay = Currency.display(localCurrency, props.localMoney or tba, {formatValue = true})
		money = {localMoneyDisplay, ' (≃ ', baseMoneyDisplay, ')'}
	end

	return Html.Span{children = WidgetUtil.collect(
		money,
		' are spread among the participants as seen below:',
		Html.Br{}
	)}
end

return Component.component(PrizePoolSummary)
