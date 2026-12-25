---
-- @Liquipedia
-- page=Module:Features/PrizePool/Components/ExchangeInfo
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Currency = Lua.import('Module:Currency')
local DateExt = Lua.import('Module:Date/Ext')
local Logic = Lua.import('Module:Logic')

local PrizePoolTypes = Lua.import('Module:Features/PrizePool/Types')

local Component = Lua.import('Module:Widget/Component')
local Html = Lua.import('Module:Widget/Html')

local BASE_CURRENCY = PrizePoolTypes.BASE_CURRENCY
local EXCHANGE_SUMMARY_PRECISION = 5

--- The note below the table on how converted prizes were exchanged; nothing without a rate provider.
---@param props {providerTitle: string?, timestamp: integer, rates: {currency: string, rate: number}[]}
---@return VNode?
local function PrizePoolExchangeInfo(props)
	if Logic.isEmpty(props.providerTitle) then
		return
	end

	local rates = Array.map(props.rates, function(rate)
		return Currency.display(rate.currency, 1) .. ' ≃ ' .. Currency.display(
			BASE_CURRENCY, rate.rate, {formatValue = true, formatPrecision = EXCHANGE_SUMMARY_PRECISION}
		)
	end)

	return Html.Small{children = Html.I{children = {
		'(Converted ',
		Currency.display(BASE_CURRENCY),
		' prizes are based on the ',
		Html.Abbr{title = props.providerTitle, children = 'exchange rate'},
		' on ',
		DateExt.formatTimestamp('M j, Y', props.timestamp),
		': ',
		table.concat(rates, ', '),
		')',
	}}}
end

return Component.component(PrizePoolExchangeInfo)
