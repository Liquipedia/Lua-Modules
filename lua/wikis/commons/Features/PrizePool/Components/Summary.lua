---
-- @Liquipedia
-- page=Module:Features/PrizePool/Components/Summary
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Abbreviation = Lua.import('Module:Abbreviation')
local Currency = Lua.import('Module:Currency')

local PrizePoolTypes = Lua.import('Module:Features/PrizePool/Types')

local Component = Lua.import('Module:Widget/Component')
local Html = Lua.import('Module:Widget/Html')

local BASE_CURRENCY = PrizePoolTypes.BASE_CURRENCY

--- The total prize money above the table; unset amounts show as TBA.
---@param props {baseMoney: string?, localMoney: string?, localCurrency: string?}
---@return VNode
local function PrizePoolSummary(props)
	local tba = Abbreviation.make{text = 'TBA', title = 'To Be Announced'}
	local baseMoneyDisplay = Currency.display(BASE_CURRENCY, props.baseMoney or tba, {formatValue = true})

	local displayText = {baseMoneyDisplay}

	local localCurrency = props.localCurrency
	if localCurrency and localCurrency:upper() ~= BASE_CURRENCY then
		local localMoneyDisplay = Currency.display(localCurrency, props.localMoney or tba, {formatValue = true})

		table.insert(displayText, 1, localMoneyDisplay)
		table.insert(displayText, 2,' (≃ ')
		table.insert(displayText, ')')
	end

	table.insert(displayText, ' are spread among the participants as seen below:')
	table.insert(displayText, '<br>')

	return Html.Span{children = {table.concat(displayText)}}
end

return Component.component(PrizePoolSummary)
