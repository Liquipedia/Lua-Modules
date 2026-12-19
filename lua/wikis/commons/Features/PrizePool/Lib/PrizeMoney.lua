---
-- @Liquipedia
-- page=Module:Features/PrizePool/Lib/PrizeMoney
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')

local PrizePoolTypes = Lua.import('Module:Features/PrizePool/Types')

local BASE_CURRENCY = PrizePoolTypes.BASE_CURRENCY
local PrizeType = PrizePoolTypes.PrizeType

---@class PrizePoolShareEntry
---@field shareIndex integer
---@field code string
---@field totalKey string prize id holding the total in this currency

local PrizeMoney = {}

--- An opponent's reward for a prize, falling back to the slot's.
---@param opponentRewards table
---@param slotRewards table
---@param prizeId string
---@return any
function PrizeMoney.reward(opponentRewards, slotRewards, prizeId)
	return opponentRewards[prizeId] or slotRewards[prizeId]
end

--- Compares the sort value of two prize entries.
---@param prizeTypes table<string, {sortOrder: number}>
---@param x BasePrizePoolPrize
---@param y BasePrizePoolPrize
---@return boolean
function PrizeMoney.comparePrizes(prizeTypes, x, y)
	local sortX = prizeTypes[x.type].sortOrder
	local sortY = prizeTypes[y.type].sortOrder
	return sortX == sortY and x.index < y.index or sortX < sortY
end

--- The currency of a money prize, nil for other prizes.
---@param prize BasePrizePoolPrize
---@return string?
function PrizeMoney.currencyCode(prize)
	if prize.type == PrizeType.BASE_CURRENCY then
		return BASE_CURRENCY
	elseif prize.type == PrizeType.LOCAL_CURRENCY
		or prize.type == PrizeType.PLAYER_SHARE
		or prize.type == PrizeType.CLUB_SHARE then
		return prize.data.currency
	end
	return nil
end

--- Ordered, distinct currency codes used by the money prizes.
---@param prizes BasePrizePoolPrize[]
---@return string[]
function PrizeMoney.currencies(prizes)
	local currencies = {}
	local seen = {}
	for _, prize in ipairs(prizes) do
		local code = PrizeMoney.currencyCode(prize)
		if code and not seen[code] then
			seen[code] = true
			table.insert(currencies, code)
		end
	end
	return currencies
end

--- Whether the prize pool has a base currency reward: entered in a slot, derived from a percentage,
--- or converted from a local currency.
---@param placements {hasBaseCurrency: boolean?, hasPercentage: boolean?}[]
---@param prizes BasePrizePoolPrize[]
---@param autoExchange boolean
---@return boolean
function PrizeMoney.hasBaseCurrency(placements, prizes, autoExchange)
	return (Array.any(placements, function (placement)
		return placement.hasBaseCurrency or placement.hasPercentage or false
	end)) or (autoExchange and Array.any(prizes, function (prize)
		return prize.type == PrizeType.LOCAL_CURRENCY
	end))
end

--- The currencies the player share is split in: the base currency, then the pool's input currency
--- (its first local currency). Further local currencies are not split, as the player share is entered
--- in the input currency only.
---@param prizes BasePrizePoolPrize[]
---@return PrizePoolShareEntry[] entries
---@return string inputCode currency the player share is entered in
---@return table? localData currency data of the input currency, if it is not the base currency
function PrizeMoney.sharePlan(prizes)
	local localPrizes = Array.filter(prizes, function(prize)
		return prize.type == PrizeType.LOCAL_CURRENCY
	end)
	Array.sortInPlaceBy(localPrizes, function(prize) return prize.index end)
	local inputPrize = localPrizes[1]

	local entries = {{shareIndex = 1, code = BASE_CURRENCY, totalKey = PrizeType.BASE_CURRENCY .. 1}}
	if inputPrize then
		table.insert(entries, {shareIndex = 2, code = inputPrize.data.currency, totalKey = inputPrize.id})
	end

	return entries, inputPrize and inputPrize.data.currency or BASE_CURRENCY, inputPrize and inputPrize.data or nil
end

--- The money reward derived from a percentage of the prize pool, nil when money is entered or
--- there is no percentage.
---@param opponentRewards table
---@param slotRewards table
---@param prizePoolMoney number
---@return number?
function PrizeMoney.fromPercentage(opponentRewards, slotRewards, prizePoolMoney)
	local function reward(prizeId)
		return PrizeMoney.reward(opponentRewards, slotRewards, prizeId)
	end

	if reward(PrizeType.BASE_CURRENCY .. 1) or reward(PrizeType.LOCAL_CURRENCY .. 1)
		or (reward(PrizeType.PERCENTAGE .. 1) or 0) == 0 then
		return
	end

	return prizePoolMoney * reward(PrizeType.PERCENTAGE .. 1) / 100
end

--- The base currency reward converted from the local currency rewards, nil when it is entered.
---@param opponentRewards table
---@param slotRewards table
---@param localPrizes BasePrizePoolPrize[]
---@param convert fun(prize: BasePrizePoolPrize, amount: number): number
---@return number? baseReward
---@return boolean converted whether any local reward was converted
function PrizeMoney.baseFromLocal(opponentRewards, slotRewards, localPrizes, convert)
	if PrizeMoney.reward(opponentRewards, slotRewards, PrizeType.BASE_CURRENCY .. 1) then
		return nil, false
	end

	local baseReward = 0
	local converted = false
	Array.forEach(localPrizes, function(prize)
		local localMoney = PrizeMoney.reward(opponentRewards, slotRewards, prize.id)

		if not localMoney or localMoney <= 0 then
			return
		end

		baseReward = baseReward + convert(prize, localMoney)
		converted = true
	end)

	return baseReward, converted
end

--- The player and club share rewards per prize id: the player gets the raw player share in the
--- input currency, or converted from it into the base currency; the club gets the rest of the total.
--- Currencies without a positive total are skipped.
---@param opponentRewards table
---@param slotRewards table
---@param playerShare number raw player share in the input currency
---@param entries PrizePoolShareEntry[]
---@param inputCode string
---@param convertToBase (fun(amount: number): number)?
---@return table<string, number>
function PrizeMoney.shares(opponentRewards, slotRewards, playerShare, entries, inputCode, convertToBase)
	local shares = {}

	Array.forEach(entries, function(entry)
		local total = tonumber(PrizeMoney.reward(opponentRewards, slotRewards, entry.totalKey))
		if not total or total <= 0 then
			return
		end

		local player
		if entry.code == inputCode then
			player = playerShare
		elseif entry.code == BASE_CURRENCY and convertToBase then
			player = convertToBase(playerShare)
		end
		if not player then
			return
		end

		shares[PrizeType.PLAYER_SHARE .. entry.shareIndex] = player
		shares[PrizeType.CLUB_SHARE .. entry.shareIndex] = total - player
	end)

	return shares
end

return PrizeMoney
