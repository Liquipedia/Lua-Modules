---
-- @Liquipedia
-- page=Module:PrizePool/Placement/Base
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Class = Lua.import('Module:Class')
local Json = Lua.import('Module:Json')
local Table = Lua.import('Module:Table')

local Opponent = Lua.import('Module:Opponent/Custom')

local PageContext = Lua.import('Module:Features/PrizePool/Api/PageContext')
local ParseInput = Lua.import('Module:Features/PrizePool/Lib/ParseInput')
local Place = Lua.import('Module:Features/PrizePool/Lib/Place')
local PrizeMoney = Lua.import('Module:Features/PrizePool/Lib/PrizeMoney')
local PrizePoolTypes = Lua.import('Module:Features/PrizePool/Types')
local PrizeType = PrizePoolTypes.PrizeType

local BASE_CURRENCY = PrizePoolTypes.BASE_CURRENCY
local RAW_PLAYER_SHARE_KEY = 'playerShareInput'

--- A BasePlacement is a set of opponents who all share the same final place/award in the tournament.
--- Its input is generally a table created by `Template:Slot`.
--- It has a range from placeStart to placeEnd (e.g. 5 to 8) or a slotSize (count) or an award.
--- @class BasePlacement
--- @operator call(...): BasePlacement
--- @field parent BasePrizePool
--- @field count integer
--- @field opponents BasePlacementOpponent[]
--- @field placeStart integer? set by placement slots
--- @field placeEnd integer? set by placement slots
--- @field award string? set by award slots
--- @field _view PrizePoolSlotView?
--- @field _opponentViews table<BasePlacementOpponent, PrizePoolOpponentView>?
local BasePlacement = Class.new(function(self, ...) self:init(...) end)

--- @param args table Input information
--- @param parent BasePrizePool The PrizePool this BasePlacement is part of
--- @return self
function BasePlacement:init(args, parent)
	self.args = Table.deepCopy(args)
	self.parent = parent
	self.prizeTypes = parent.prizeTypes
	self.date = self.args.date or parent.date
	self.hasBaseCurrency = false

	self.prizeRewards = self:_readPrizeRewards(self.args)

	return self
end

--- Parse the input for available rewards of prizes, for instance how much money a team would win.
--- This also checks if the BasePlacement instance has a dollar reward and assigns a variable if so.
---@param args table
---@return table
function BasePlacement:_readPrizeRewards(args)
	local rewards = {}

	-- Loop through all prizes that have been defined in the header
	Array.forEach(self.parent.prizes, function (prize)
		local prizeData = self.prizeTypes[prize.type]
		local fieldName = prizeData.row
		if not fieldName then
			return
		end

		local prizeIndex = prize.index
		local reward = args[fieldName .. prizeIndex]
		if prizeIndex == 1 then
			reward = reward or args[fieldName]
		end
		if not reward then
			return
		end

		rewards[prize.id] = prizeData.rowParse(self, reward, args, prizeIndex)
	end)

	-- Special case for Base Currency, as it's not defined in the header.
	local baseType = self.prizeTypes[PrizeType.BASE_CURRENCY]
	if baseType.row and args[baseType.row] then
		self.hasBaseCurrency = true
		rewards[PrizeType.BASE_CURRENCY .. 1] = baseType.rowParse(self, args[baseType.row], args, 1)
	end

	-- Raw player share is captured here (not as a prize) because the per-currency
	-- PLAYER_SHARE / CLUB_SHARE prizes are added after placements are parsed. It is
	-- entered in the pool's input currency and converted later in _setSharesFromPlayerShare.
	local playerShareType = self.prizeTypes[PrizeType.PLAYER_SHARE]
	if self.parent.options.playerShare and args[playerShareType.row] then
		rewards[RAW_PLAYER_SHARE_KEY] = playerShareType.rowParse(self, args[playerShareType.row], args, 1)
	end

	return rewards
end

---@param args table
---@return BasePlacementOpponent[]
function BasePlacement:parseOpponents(args)
	return Array.mapIndexes(function(opponentIndex)
		local opponentInput = Json.parseIfString(args[opponentIndex])
		local opponent = {opponentData = {}, prizeRewards = {}, additionalData = {}}
		if not opponentInput then
			if Place.shouldAddTbdOpponent(opponentIndex, self.count, self.parent.options.fillPlaceRange) then
				opponent.opponentData = Opponent.tbd(self.parent.opponentType)
			else
				return
			end
		else
			-- Set the date
			if not ParseInput.isValidDate(opponentInput.date) then
				opponentInput.date = self.date
			end

			-- Parse Opponent Data
			if opponentInput.type then
				self.parent:assertOpponentStructType(opponentInput)
			else
				opponentInput.type = self.parent.opponentType
			end
			opponent.opponentData = self:parseOpponentArgs(opponentInput, opponentInput.date)

			opponent.prizeRewards = self:_readPrizeRewards(opponentInput)
			opponent.additionalData = self:readAdditionalData(opponentInput)

			-- Set date
			opponent.date = opponentInput.date
		end
		return opponent
	end)
end

---@protected
---@param args table
function BasePlacement:readAdditionalData(args)
	error('Function readAdditionalData needs to be implemented by child class of `PrizePool/Placement/Base`')
end

---@param input table|string?
---@param date string|number?
---@return standardOpponent
function BasePlacement:parseOpponentArgs(input, date)
	-- Allow for lua-table, json-table and just raw string input
	local opponentArgs = Json.parseIfTable(input) or (type(input) == 'table' and input or {input})
	opponentArgs.type = opponentArgs.type or self.parent.opponentType
	assert(Opponent.isType(opponentArgs.type), 'Invalid type')

	local opponentData
	if type(opponentArgs[1]) == 'table' and opponentArgs[1].isAlreadyParsed then
		opponentData = opponentArgs[1] ---@type standardOpponent
	elseif type(opponentArgs[1]) ~= 'table' then
		opponentData = Opponent.readOpponentArgs(opponentArgs)
	end

	if not opponentData or (Opponent.isTbd(opponentData) and opponentData.type ~= Opponent.literal) then
		opponentData = Table.deepMergeInto(Opponent.tbd(opponentArgs.type), opponentData or {})
	end

	return Opponent.resolve(opponentData, date, {syncPlayer = self.parent.options.syncPlayers, overwritePageVars = true})
end

--- The active special status (DQ, DNF, …) of the slot; slots without special statuses have none.
---@return string? statusName
---@return PrizePoolSpecialStatus? status
function BasePlacement:getActiveStatus()
	return nil
end

--- A read-only view of the slot, for the wiki's customization.
---@return PrizePoolSlotView
function BasePlacement:view()
	if not self._view then
		self._view = {
			args = self.args,
			placeStart = self.placeStart,
			placeEnd = self.placeEnd,
			award = self.award,
			specialStatus = (self:getActiveStatus()),
			opponents = Array.map(self.opponents, function(opponent) return self:opponentView(opponent) end),
		}
	end
	return self._view
end

--- A read-only view of an opponent in the slot, for the wiki's customization.
---@param opponent BasePlacementOpponent
---@return PrizePoolOpponentView
function BasePlacement:opponentView(opponent)
	self._opponentViews = self._opponentViews or {}
	if not self._opponentViews[opponent] then
		self._opponentViews[opponent] = {
			opponentData = opponent.opponentData,
			additionalData = opponent.additionalData or {},
			date = opponent.date,
			reward = function(prizeId) return self:getPrizeRewardForOpponent(opponent, prizeId) end,
		}
	end
	return self._opponentViews[opponent]
end

---@param opponent BasePlacementOpponent
---@param prize string
---@return string|number|boolean?
function BasePlacement:getPrizeRewardForOpponent(opponent, prize)
	return PrizeMoney.reward(opponent.prizeRewards, self.prizeRewards, prize)
end

--- Sets each opponent's base currency reward from its local currency rewards, unless entered.
---@param localPrizes BasePrizePoolPrize[]
function BasePlacement:_setBaseFromRewards(localPrizes)
	Array.forEach(self.opponents, function(opponent)
		local baseReward, converted = PrizeMoney.baseFromLocal(
			opponent.prizeRewards, self.prizeRewards, localPrizes,
			function(prize, amount)
				return self.prizeTypes[prize.type].convertToBaseCurrency(
					prize.data, amount, opponent.date, self.parent.options.currencyRatePerOpponent
				)
			end
		)
		if converted then
			self.parent.usedAutoConvertedCurrency = true
		end
		if baseReward then
			opponent.prizeRewards[PrizeType.BASE_CURRENCY .. 1] = baseReward
		end
	end)
end

--- Sets each opponent's player and club share rewards per currency from the raw player share input.
---@param entries PrizePoolShareEntry[]
---@param inputCode string
---@param localData table?
function BasePlacement:_setSharesFromPlayerShare(entries, inputCode, localData)
	Array.forEach(self.opponents, function(opponent)
		local playerShare = PrizeMoney.reward(opponent.prizeRewards, self.prizeRewards, RAW_PLAYER_SHARE_KEY)
		if not playerShare then
			return
		end

		local convertToBase = localData and function(amount)
			return self.prizeTypes[PrizeType.LOCAL_CURRENCY].convertToBaseCurrency(
				localData, amount, opponent.date, self.parent.options.currencyRatePerOpponent)
		end or nil

		local shares = PrizeMoney.shares(
			opponent.prizeRewards, self.prizeRewards, playerShare, entries, inputCode, convertToBase
		)
		for prizeId, value in pairs(shares) do
			opponent.prizeRewards[prizeId] = value
		end
	end)
end

--- Sets each opponent's money reward from its percentage of the prize pool, unless money is entered.
---@param hasLocalCurrency boolean
function BasePlacement:_calculateFromPercentage(hasLocalCurrency)
	local prizePoolVariable = self.parent.options.prizePoolVariable
	local prizePoolMoney = tonumber(PageContext.prizePoolAmount(
		prizePoolVariable,
		hasLocalCurrency and PrizePoolTypes.LOCAL_CURRENCY_VARIABLE_SUFFIX or BASE_CURRENCY:lower()
	)) or 0

	Array.forEach(self.opponents, function(opponent)
		local money = PrizeMoney.fromPercentage(opponent.prizeRewards, self.prizeRewards, prizePoolMoney)
		if money then
			opponent.prizeRewards[(hasLocalCurrency and PrizeType.LOCAL_CURRENCY or PrizeType.BASE_CURRENCY) .. 1] = money
		end
	end)
end

return BasePlacement
