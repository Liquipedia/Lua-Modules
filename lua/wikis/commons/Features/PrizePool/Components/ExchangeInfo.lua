---
-- @Liquipedia
-- page=Module:Features/PrizePool/Components/ExchangeInfo
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Abbreviation = Lua.import('Module:Abbreviation')
local Array = Lua.import('Module:Array')
local Currency = Lua.import('Module:Currency')
local DateExt = Lua.import('Module:Date/Ext')

local PrizePoolTypes = Lua.import('Module:Features/PrizePool/Types')

local Component = Lua.import('Module:Widget/Component')

local BASE_CURRENCY = PrizePoolTypes.BASE_CURRENCY
local EXCHANGE_SUMMARY_PRECISION = 5

--- The note below the table on how converted prizes were exchanged; nothing without a rate provider.
---@param props {providerTitle: string?, timestamp: integer, rates: {currency: string, rate: number}[]}
---@return string?
local function PrizePoolExchangeInfo(props)
	local currencyText = Currency.display(BASE_CURRENCY)
	local exchangeProvider = Abbreviation.make{text = 'exchange rate', title = props.providerTitle}

	if not exchangeProvider then
		return
	end

	local exchangeDateText = DateExt.formatTimestamp('M j, Y', props.timestamp)

	local wrapper = mw.html.create('small')

	wrapper:wikitext('<i>(')
	wrapper:wikitext('Converted ' .. currencyText .. ' prizes are ')
	wrapper:wikitext('based on the ' .. exchangeProvider ..' on ' .. exchangeDateText .. ': ')
	wrapper:wikitext(table.concat(Array.map(props.rates, function(rate)
		return Currency.display(rate.currency, 1) .. ' ≃ ' .. Currency.display(
			BASE_CURRENCY, rate.rate, {formatValue = true, formatPrecision = EXCHANGE_SUMMARY_PRECISION}
		)
	end), ', '))
	wrapper:wikitext(')</i>')

	return tostring(wrapper)
end

return Component.component(PrizePoolExchangeInfo)
