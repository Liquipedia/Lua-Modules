---
-- @Liquipedia
-- page=Module:Features/PrizePool/Api/PageContext
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Variables = Lua.import('Module:Variables')

--- The page variables the prize pool reads, set by the infobox and earlier modules on the page.
local PageContext = {}

---@return string?
function PageContext.lpdbPrefix()
	return Variables.varDefault('lpdb_prefix')
end

--- A manually set exchange rate of a currency.
---@param currencyCode string
---@return string?
function PageContext.exchangeRate(currencyCode)
	return Variables.varDefault('exchangerate_' .. currencyCode)
end

--- The total prize pool in a currency, e.g. `tournament_prizepoolusd`.
---@param prizePoolVariable string prefix of the prize pool variables
---@param currencySuffix string
---@return string?
function PageContext.prizePoolAmount(prizePoolVariable, currencySuffix)
	return Variables.varDefault(prizePoolVariable .. currencySuffix)
end

---@return string?
function PageContext.tournamentCurrency()
	return Variables.varDefault('tournament_currency')
end

--- Who provides the exchange rates of the tournament.
---@return string?
function PageContext.exchangeRateProvider()
	return Variables.varDefault('tournament_currency_text')
end

--- Counts the prize pools with a currency switch on the page and returns this one's id.
---@return integer
function PageContext.nextCurrencySwitchGroupId()
	local switchGroupId = (tonumber(Variables.varDefault('prizePoolCurrencySwitchGroupId')) or 0) + 1
	Variables.varDefine('prizePoolCurrencySwitchGroupId', switchGroupId)
	return switchGroupId
end

return PageContext
