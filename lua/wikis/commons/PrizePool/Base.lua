---
-- @Liquipedia
-- page=Module:PrizePool/Base
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Class = Lua.import('Module:Class')
local DateExt = Lua.import('Module:Date/Ext')
local Json = Lua.import('Module:Json')
local Logic = Lua.import('Module:Logic')
local Lpdb = Lua.import('Module:Lpdb')
local MathUtil = Lua.import('Module:MathUtil')
local PageVariableNamespace = Lua.import('Module:PageVariableNamespace')
local String = Lua.import('Module:StringUtils')
local Table = Lua.import('Module:Table')
local Tournament = Lua.import('Module:Tournament')
local Variables = Lua.import('Module:Variables')

local Currency = Lua.import('Module:Currency')
local LpdbInjector = Lua.import('Module:Lpdb/Injector')

local Opponent = Lua.import('Module:Opponent/Custom')

local PrizePoolTypes = Lua.import('Module:Features/PrizePool/Types')
local PrizeType = PrizePoolTypes.PrizeType

local CurrencySwitch = Lua.import('Module:Features/PrizePool/Components/CurrencySwitch')
local ExchangeInfo = Lua.import('Module:Features/PrizePool/Components/ExchangeInfo')
local PrizeCells = Lua.import('Module:Features/PrizePool/Components/PrizeCells')
local PrizePoolTable = Lua.import('Module:Features/PrizePool/Components/Table')
local Summary = Lua.import('Module:Features/PrizePool/Components/Summary')
local Wrapper = Lua.import('Module:Features/PrizePool/Components/Wrapper')

local WidgetUtil = Lua.import('Module:Widget/Util')

local pageVars = PageVariableNamespace('PrizePool')

--- @class BasePrizePool
--- @operator call(...): BasePrizePool
--- @field options table
--- @field _lpdbInjector LpdbInjector?
local BasePrizePool = Class.new(function(self, ...) self:init(...) end)

local BASE_CURRENCY = PrizePoolTypes.BASE_CURRENCY

BasePrizePool.config = {
	showBaseCurrency = {
		default = false
	},
	playerShare = {
		default = false,
		read = function(args)
			return Logic.readBoolOrNil(args.playershare)
		end
	},
	autoExchange = {
		default = true,
		read = function(args)
			return Logic.readBoolOrNil(args.autoexchange or args.autousd)
		end
	},
	prizeSummary = {
		default = true,
		read = function(args)
			return Logic.readBoolOrNil(args.prizesummary)
		end
	},
	exchangeInfo = {
		default = true,
		read = function(args)
			return Logic.readBoolOrNil(args.exchangeinfo)
		end
	},
	collapseAfter = {
		default = 4,
		read = function(args)
			return MathUtil.toInteger(args.collapseafter or args.cutafter)
		end
	},
	hideafter = {
		default = math.huge,
		read = function(args)
			local hideAfter = MathUtil.toInteger(args.hideafter)
			local collapseAfter = MathUtil.toInteger(args.collapseafter or args.cutafter) or 4
			if not hideAfter then
				return
			end
			return math.max(collapseAfter, hideAfter)
		end
	},
	storeLpdb = {
		default = true,
		read = function(args)
			return Logic.nilOr(
				Logic.readBoolOrNil(args.storelpdb),
				Lpdb.isStorageEnabled()
			)
		end
	},
	resolveRedirect = {
		default = false,
		read = function(args)
			return Logic.readBoolOrNil(args.resolveRedirect)
		end
	},
	syncPlayers = {
		default = true,
		read = function(args)
			return Logic.readBoolOrNil(args.syncPlayers)
		end
	},
	currencyRatePerOpponent = {
		default = false,
		read = function(args)
			return Logic.readBoolOrNil(args.currencyrateperopponent)
		end
	},
	currencyRoundPrecision = {
		default = 2,
		read = function(args)
			return tonumber(args.currencyroundprecision)
		end
	},
	lpdbPrefix = {
		default = '',
		read = function(args)
			return args.lpdb_prefix or Variables.varDefault('lpdb_prefix')
		end
	},
	fillPlaceRange = {
		default = true,
		read = function(args)
			return Logic.readBoolOrNil(args.fillPlaceRange)
		end
	},
	-- Prefix of the wiki variables holding the prize pool; `usd`/`local` is appended
	prizePoolVariable = {
		default = 'tournament_prizepool',
		read = function(args)
			return String.nilIfEmpty(args.prizepoolvar)
		end
	},
}

BasePrizePool.prizeTypes = {
	[PrizeType.BASE_CURRENCY] = {
		sortOrder = 10,
		align = 'right',

		headerDisplay = PrizeCells[PrizeType.BASE_CURRENCY].header,

		row = BASE_CURRENCY:lower() .. 'prize',
		rowParse = function (placement, input, context, index)
			return BasePrizePool._parseInteger(input)
		end,
		rowDisplay = PrizeCells[PrizeType.BASE_CURRENCY].content,
	},
	[PrizeType.LOCAL_CURRENCY] = {
		sortOrder = 20,
		align = 'right',

		header = 'localcurrency',
		headerParse = function (prizePool, input, context, index)
			local currencyData = Currency.raw(input)
			if not currencyData then
				error(input .. ' could not be parsed as a currency, has it been added to [[Module:Currency/Data]]?')
			end

			local currencyRate = Currency.getExchangeRate{
				currency = currencyData.code,
				currencyRate = Variables.varDefault('exchangerate_' .. currencyData.code),
				date = prizePool.date,
				setVariables = true,
			}

			return {
				currency = currencyData.code, rate = currencyRate or 0,
				roundPrecision = prizePool.options.currencyRoundPrecision,
			}
		end,
		headerDisplay = PrizeCells[PrizeType.LOCAL_CURRENCY].header,

		row = 'localprize',
		rowParse = function (placement, input, context, index)
			return BasePrizePool._parseInteger(input)
		end,
		rowDisplay = PrizeCells[PrizeType.LOCAL_CURRENCY].content,

		convertToBaseCurrency = function (headerData, data, date, perOpponent)
			local rate = headerData.rate

			if perOpponent then
				rate = Currency.getExchangeRate{
					currency = headerData.currency,
					date = date,
				} or rate
			end

			return (tonumber(data) or 0) * rate
		end,
	},
	[PrizeType.PERCENTAGE] = {
		sortOrder = 30,
		align = 'right',

		header = 'percentage',
		headerParse = function (prizePool, input, context, index)
			assert(index == 1, 'Percentage only supports index 1')
			return {title = 'Percentage'}
		end,
		headerDisplay = PrizeCells[PrizeType.PERCENTAGE].header,

		row = 'percentage',
		rowParse = function (placement, input, context, index)
			local value = BasePrizePool._parseInteger(input)
			if value then
				placement.hasPercentage = true
			end

			return value
		end,
		rowDisplay = PrizeCells[PrizeType.PERCENTAGE].content,
	},
	[PrizeType.QUALIFIES] = {
		sortOrder = 40,
		align = 'left',

		header = 'qualifies',
		headerParse = function (prizePool, input, context, index)
			-- Automatically retrieve information from the Tournament
			local tournamentData = Tournament.getTournament(input) or {}
			local prefix = 'qualifies' .. index
			return {
				link = tournamentData.pageName or input:gsub(' ', '_'),
				title = Logic.emptyOr(
					context[prefix .. 'name'],
					tournamentData.displayName,
					input:gsub('_', ' '):gsub('/', ' ')
				),
				icon = tournamentData.icon or context[prefix .. 'icon'],
				iconDark = tournamentData.iconDark or context[prefix .. 'icondark']
			}
		end,
		headerDisplay = PrizeCells[PrizeType.QUALIFIES].header,

		row = 'qualified',
		rowParse = function (placement, input, context, index)
			return Logic.readBool(input)
		end,
		rowDisplay = PrizeCells[PrizeType.QUALIFIES].content,

		mergeDisplayColumns = true,
	},
	[PrizeType.POINTS] = {
		sortOrder = 50,
		align = 'right',

		header = 'points',
		headerParse = function (prizePool, input, context, index)
			local pointsData = Table.copy(Lua.import('Module:Points/data', {loadData = true})[input] or {})
			pointsData.title = pointsData.title or 'Points'

			-- Manual overrides
			local prefix = 'points' .. index
			pointsData.link = context[prefix .. 'link'] or pointsData.link

			return pointsData
		end,
		headerDisplay = PrizeCells[PrizeType.POINTS].header,

		row = 'points',
		rowParse = function (placement, input, context, index)
			return BasePrizePool._parseInteger(input)
		end,
		rowDisplay = PrizeCells[PrizeType.POINTS].content,
	},
	[PrizeType.PLAYER_SHARE] = {
		sortOrder = 22,
		align = 'right',

		headerDisplay = PrizeCells[PrizeType.PLAYER_SHARE].header,

		--- The player share is a single pool-input-currency value; the per-currency
		--- PLAYER_SHARE columns are derived from it later in _setSharesFromPlayerShare.
		row = 'playershare',
		rowParse = function (placement, input, context, index)
			return BasePrizePool._parseInteger(input)
		end,
		rowDisplay = PrizeCells[PrizeType.PLAYER_SHARE].content,
	},
	[PrizeType.CLUB_SHARE] = {
		sortOrder = 24,
		align = 'right',

		headerDisplay = PrizeCells[PrizeType.CLUB_SHARE].header,
		rowDisplay = PrizeCells[PrizeType.CLUB_SHARE].content,
	},
	[PrizeType.FREETEXT] = {
		sortOrder = 60,
		align = 'left',

		header = 'freetext',
		headerParse = function (prizePool, input, context, index)
			return {title = input}
		end,
		headerDisplay = PrizeCells[PrizeType.FREETEXT].header,

		row = 'freetext',
		rowParse = function (placement, input, context, index)
			return input
		end,
		rowDisplay = PrizeCells[PrizeType.FREETEXT].content,
	}
}

---@param args table
---@return self
function BasePrizePool:init(args)
	self.args = self:_parseArgs(args)

	self.pagename = mw.title.getCurrentTitle().text
	self.date = DateExt.getContextualDateOrNow()
	self.opponentType = self.args.type

	self.options = {}
	self.prizes = {}
	self.placements = {}

	self.usedAutoConvertedCurrency = false

	self.adjacentContent = Logic.emptyOr(args.adjacentContent)

	return self
end

---@param args table
---@return table
function BasePrizePool:_parseArgs(args)
	local parsedArgs = Table.deepCopy(args)
	local typeStruct = Json.parseIfString(args.type)

	self:assertOpponentStructType(typeStruct)

	parsedArgs.type = typeStruct.type

	return parsedArgs
end

---@return self
function BasePrizePool:create()
	self.options = self:_readConfig(self.args)
	self.prizes = self:_readPrizes(self.args)
	self:readPlacements(self.args)

	if self:_hasBaseCurrency() then
		self:setConfig('showBaseCurrency', true)
		self:addPrize(PrizeType.BASE_CURRENCY, 1, {roundPrecision = self.options.currencyRoundPrecision})

		if self.options.autoExchange then
			local canConvertCurrency = function(prize)
				return prize.type == PrizeType.LOCAL_CURRENCY
			end
			local hasLocalCurrency1 = Array.any(self.prizes, function(prize)
				return canConvertCurrency(prize) and prize.index == 1
			end)
			local hasPercentage1 = Array.any(self.prizes, function(prize)
				return prize.type == PrizeType.PERCENTAGE and prize.index == 1
			end)

			for _, placement in ipairs(self.placements) do
				if hasPercentage1 then placement:_calculateFromPercentage(BasePrizePool.prizeTypes, hasLocalCurrency1) end
				placement:_setBaseFromRewards(Array.filter(self.prizes, canConvertCurrency), BasePrizePool.prizeTypes)
			end
		end

		if self.options.playerShare then
			self:_buildShareColumns()
		end
	end

	table.sort(self.prizes, BasePrizePool._comparePrizes)

	return self
end

--- Adds a PLAYER_SHARE and CLUB_SHARE prize for USD and the pool's input currency, and
--- derives each opponent's player/club amounts. Player share is a single-currency input, so
--- shares are only derived for that input currency (the first local currency) and USD; any
--- further local currencies are intentionally not split. Requires a player share input.
---@protected
function BasePrizePool:_buildShareColumns()
	-- Currency order is built explicitly (USD-first) because self.prizes is not yet
	-- sorted at this point in create(), so _getCurrencies() would not be USD-first.
	local localPrizes = Array.filter(self.prizes, function(prize)
		return prize.type == PrizeType.LOCAL_CURRENCY
	end)
	Array.sortInPlaceBy(localPrizes, function(prize) return prize.index end)
	local inputPrize = localPrizes[1]

	local currencyEntries = WidgetUtil.collect(
		{code = BASE_CURRENCY, totalKey = PrizeType.BASE_CURRENCY .. 1},
		inputPrize and {code = inputPrize.data.currency, totalKey = inputPrize.id} or nil
	)

	local inputCode = inputPrize and inputPrize.data.currency or BASE_CURRENCY
	local localData = inputPrize and inputPrize.data or nil
	local roundPrecision = self.options.currencyRoundPrecision

	Array.forEach(currencyEntries, function(entry, shareIndex)
		self:addPrize(PrizeType.PLAYER_SHARE, shareIndex,
			{currency = entry.code, roundPrecision = roundPrecision})
		self:addPrize(PrizeType.CLUB_SHARE, shareIndex,
			{currency = entry.code, roundPrecision = roundPrecision, title = Logic.emptyOr(self.args.clubshare)})
	end)

	local plan = Array.map(currencyEntries, function(entry, shareIndex)
		return {shareIndex = shareIndex, code = entry.code, totalKey = entry.totalKey}
	end)

	Array.forEach(self.placements, function(placement)
		placement:_setSharesFromPlayerShare(plan, inputCode, localData)
	end)
end

---@protected
---@param args table
function BasePrizePool:readPlacements(args)
	error('Function readPlacements needs to be implemented by a child class of "Module:PrizePool/Base"')
end

---@param args table
---@return table
function BasePrizePool:_readConfig(args)
	for name, configData in pairs(self.config) do
		local value = configData.default
		if configData.read then
			value = Logic.nilOr(configData.read(args), value)
		end
		self:setConfig(name, value)
	end

	return self.options
end

---@param option string
---@param value string|number|boolean
---@return self
function BasePrizePool:setConfig(option, value)
	self.options[option] = value
	return self
end

---@param option string
---@param value string|number|boolean
---@return self
function BasePrizePool:setConfigDefault(option, value)
	if self.config[option] then
		self.config[option].default = value
	else
		error('Invalid default config override!')
	end
	return self
end

---@param name string
---@param default string|number|boolean
---@param func function?
---@return self
function BasePrizePool:addCustomConfig(name, default, func)
	self.config[name] = {
		default = default,
		read = func
	}
	return self
end

--- Parse the input for available prize types overall.
---@param args table
---@return BasePrizePoolPrize[]
function BasePrizePool:_readPrizes(args)
	for name, prizeData in pairs(self.prizeTypes) do
		local fieldName = prizeData.header
		if fieldName then
			for _, prizeValue, index in Table.iter.pairsByPrefix(args, fieldName, {requireIndex = false}) do
				local data = prizeData.headerParse(self, prizeValue, args, index)
				self:addPrize(name, index, data)
			end
		end
	end

	return self.prizes
end

---@param prizeType string
---@param index integer
---@param data table
---@return self
function BasePrizePool:addPrize(prizeType, index, data)
	assert(self.prizeTypes[prizeType], 'addPrize: Not a valid prize!')
	assert(Logic.isNumeric(index), 'addPrize: Index is not numeric!')
	table.insert(self.prizes, {id = prizeType .. index, type = prizeType, index = index, data = data})
	return self
end

--- Add a Custom Prize Type
---@param prizeType string
---@param data table
---@return self
function BasePrizePool:addCustomPrizeType(prizeType, data)
	self.prizeTypes[prizeType] = data
	return self
end

--- Compares the sort value of two prize entries
---@param x BasePrizePoolPrize
---@param y BasePrizePoolPrize
---@return boolean
function BasePrizePool._comparePrizes(x, y)
	local sortX = BasePrizePool.prizeTypes[x.type].sortOrder
	local sortY = BasePrizePool.prizeTypes[y.type].sortOrder
	return sortX == sortY and x.index < y.index or sortX < sortY
end

---@return boolean?
function BasePrizePool:_shouldDisplayPrizeSummary()
	-- if prizeSummary is disabled do not show it
	if not self.options.prizeSummary then
		return false
	end

	local baseMoney = tonumber(Variables.varDefault(self.options.prizePoolVariable .. BASE_CURRENCY:lower()))
	-- if we have currency conversion (i.e. entered `localcurrency`) or entered usd values display it
	-- if we have baseMoney being not 0 display it
	-- if we have unset baseMoney display it (usually TBA/TBD case)
	if self.options.showBaseCurrency or baseMoney ~= 0 then
		return true
	end
end

---@param isAward boolean?
---@return VNode
function BasePrizePool:build(isAward)
	local prizePoolTable = self:_buildTable(isAward)

	if self.options.storeLpdb then
		self:storeData()
	end

	if not (self.options.exchangeInfo or self.adjacentContent or self:_shouldDisplayPrizeSummary()) then
		return prizePoolTable
	end

	return Wrapper{
		summary = self:_shouldDisplayPrizeSummary() and self:_buildPrizeSummary() or nil,
		table = prizePoolTable,
		adjacentContent = self.adjacentContent,
		exchangeInfo = self.options.exchangeInfo and self:_buildExchangeInfo() or nil,
	}
end

---@param prize BasePrizePoolPrize
---@return string?
function BasePrizePool:_prizeCurrencyCode(prize)
	if prize.type == PrizeType.BASE_CURRENCY then
		return BASE_CURRENCY
	elseif prize.type == PrizeType.LOCAL_CURRENCY
		or prize.type == PrizeType.PLAYER_SHARE
		or prize.type == PrizeType.CLUB_SHARE then
		return prize.data.currency
	end
	return nil
end

---Ordered, distinct currency codes used by the money columns (USD first).
---@return string[]
function BasePrizePool:_getCurrencies()
	local currencies = {}
	local seen = {}
	for _, prize in ipairs(self.prizes) do
		local code = self:_prizeCurrencyCode(prize)
		if code and not seen[code] then
			seen[code] = true
			table.insert(currencies, code)
		end
	end
	return currencies
end

---@param isAward boolean?
---@return VNode
function BasePrizePool:_buildTable(isAward)
	local currencies = self:_getCurrencies()
	local currencyToggleIndices = #currencies >= 2
		and Table.map(currencies, function(index, code) return code, index end)
		or nil

	local collapseText = self:_collapseText()

	local prizePoolTable = PrizePoolTable{
		isAward = isAward,
		columns = self:_tableColumns(currencyToggleIndices),
		placements = self:_tablePlacements(),
		collapseAfter = collapseText and self:_placementsBeforeCollapse() or nil,
		collapseText = collapseText,
	}

	if #currencies < 2 then
		return prizePoolTable
	end

	local switchGroupId = (tonumber(Variables.varDefault('prizePoolCurrencySwitchGroupId')) or 0) + 1
	Variables.varDefine('prizePoolCurrencySwitchGroupId', switchGroupId)

	return CurrencySwitch{
		currencies = currencies,
		switchGroupId = switchGroupId,
		children = prizePoolTable,
	}
end

---@private
---@param currencyToggleIndices table<string, integer>?
---@return PrizePoolTableColumn[]
function BasePrizePool:_tableColumns(currencyToggleIndices)
	return Array.map(self.prizes, function(prize)
		local prizeTypeData = self.prizeTypes[prize.type]
		local code = self:_prizeCurrencyCode(prize)
		return {
			prize = prize,
			headerDisplay = prizeTypeData.headerDisplay,
			rowDisplay = prizeTypeData.rowDisplay,
			align = prizeTypeData.align,
			mergeDisplayColumns = prizeTypeData.mergeDisplayColumns,
			toggleIndex = currencyToggleIndices and code and currencyToggleIndices[code] or nil,
		}
	end)
end

--- The shown placements, with each opponent's reward per prize resolved.
---@private
---@return PrizePoolTablePlacement[]
function BasePrizePool:_tablePlacements()
	local placements = {}

	for _, placement in ipairs(self.placements) do
		if self:applyHideAfter(placement) then
			break
		end

		table.insert(placements, {
			placeCell = self:placeOrAwardCell(placement),
			backgroundClass = placement:getBackground(),
			opponents = Array.map(placement.opponents, function(opponent)
				local rewards = {}
				for _, prize in ipairs(self.prizes) do
					rewards[prize.id] = opponent.prizeRewards[prize.id] or placement.prizeRewards[prize.id]
				end
				return {opponentData = opponent.opponentData, rewards = rewards}
			end),
		})
	end

	return placements
end

---Number of placements shown above the collapse toggle, nil when no shown placement is cut.
---Each placement is one row group, as its place cell spans its opponents.
---@private
---@return integer?
function BasePrizePool:_placementsBeforeCollapse()
	for placementIndex, placement in ipairs(self.placements) do
		if self:applyHideAfter(placement) then
			return nil
		elseif self:applyCollapseAfter(placement) then
			return placementIndex - 1
		end
	end
	return nil
end

---@protected
---@param placement BasePlacement
function BasePrizePool:placeOrAwardCell(placement)
	error('Function placeOrAwardCell needs to be implemented by a child class of "Module:PrizePool/Base"')
end

---@protected
---@param placement BasePlacement
---@return boolean
function BasePrizePool:applyHideAfter(placement)
	return false
end

--- Whether a placement's rows are hidden behind the collapse toggle.
--- Child classes override this; the default keeps every row visible.
---@protected
---@param placement BasePlacement
---@return boolean
function BasePrizePool:applyCollapseAfter(placement)
	return false
end

---Open/close labels for the collapse toggle. Child classes override.
---@protected
---@return {opentext: string, closetext: string}?
function BasePrizePool:_collapseText()
	return nil
end

---@private
---@return VNode
function BasePrizePool:_buildPrizeSummary()
	return Summary{
		baseMoney = Variables.varDefault(self.options.prizePoolVariable .. BASE_CURRENCY:lower()),
		localMoney = Variables.varDefault(self.options.prizePoolVariable .. PrizePoolTypes.LOCAL_CURRENCY_VARIABLE_SUFFIX),
		localCurrency = Variables.varDefault('tournament_currency'),
	}
end

---@private
---@return VNode?
function BasePrizePool:_buildExchangeInfo()
	if not self.usedAutoConvertedCurrency then
		return
	end

	local rates = Array.map(Array.filter(self.prizes, function (prize)
		return BasePrizePool.prizeTypes[prize.type].convertToBaseCurrency ~= nil
	end), function (prize)
		return {
			currency = prize.data.currency,
			rate = BasePrizePool.prizeTypes[PrizeType.LOCAL_CURRENCY].convertToBaseCurrency(
				prize.data, 1, DateExt.getContextualDateOrNow()
			),
		}
	end)

	return ExchangeInfo{
		providerTitle = Variables.varDefault('tournament_currency_text'),
		-- The exchange date should not be in the future, as the extension uses the current date for those.
		timestamp = math.min(DateExt.getCurrentTimestamp(), DateExt.readTimestamp(self.date)),
		rates = rates,
	}
end

--- Returns true if this PrizePool has a Base Currency money reward.
-- This is true if any placement has a Base Currency input,
-- or if there is a money reward in another currency whilst currency conversion is active
---@return boolean
function BasePrizePool:_hasBaseCurrency()
	return (Array.any(self.placements, function (placement)
		return placement.hasBaseCurrency or placement.hasPercentage
	end)) or (self.options.autoExchange and Array.any(self.prizes, function (prize)
		return prize.type == PrizeType.LOCAL_CURRENCY
	end))
end

--- Remove all non-numeric characters from an input and changes it to a number.
-- Most commonly used on money inputs, as they often contain , or .
---@param input number|string
---@return number?
function BasePrizePool._parseInteger(input)
	if type(input) == 'number' then
		return input
	elseif type(input) == 'string' then
		return tonumber((input:gsub('[^%d.]', '')))
	end
end

--- Asserts that an Opponent Struct is valid and has a valid type
function BasePrizePool:assertOpponentStructType(typeStruct)
	if not typeStruct then
		error('Please provide a type!')
	elseif type(typeStruct) ~= 'table' or not typeStruct.type then
		error('Could not parse type!')
	elseif not Opponent.isType(typeStruct.type) then
		error('Not a valid type!')
	end
end

---@return self
function BasePrizePool:storeData()
	local prizePoolIndex = (tonumber(Variables.varDefault('prizepool_index')) or 0) + 1
	Variables.varDefine('prizepool_index', prizePoolIndex)

	local tournamentContext = Tournament.partialTournamentFromContext()

	local lpdbTournamentData = {
		tournament = tournamentContext.fullName,
		parent = tournamentContext.pageName,
		series = tournamentContext.series,
		shortname = tournamentContext.tickerName,
		startdate = Variables.varDefault('tournament_startdate'),
		mode = tournamentContext.mode,
		type = tournamentContext.type,
		liquipediatier = tostring(tournamentContext.liquipediaTier),
		liquipediatiertype = tournamentContext.liquipediaTierType,
		publishertier = tournamentContext.publisherTier,
		icon = tournamentContext.icon,
		icondark = tournamentContext.iconDark,
		game = tournamentContext.game,
		prizepoolindex = prizePoolIndex,
	}

	local lpdbData = {}
	for _, placement in ipairs(self.placements) do
		local lpdbEntries = placement:_getLpdbData(prizePoolIndex, self.options.lpdbPrefix)

		lpdbEntries = Array.map(lpdbEntries, function(lpdbEntry)
			return Table.merge(
				lpdbTournamentData,
				{
					lastvsdata = {},
					opponentplayers = {},
					players = {},
					extradata = {},
				},
				lpdbEntry
			)
		end)

		Array.extendWith(lpdbData, lpdbEntries)
	end

	if self.options.storeLpdb then
		pageVars:set('placementRecords.' .. prizePoolIndex, Json.stringify(lpdbData))
	end

	for _, lpdbEntry in ipairs(lpdbData) do
		lpdbEntry = Json.stringifySubTables(lpdbEntry)
		local objectName = Table.extract(lpdbEntry, 'objectName')

		if self.options.storeLpdb then
			mw.ext.LiquipediaDB.lpdb_placement(objectName, lpdbEntry)
		end

		Variables.varDefine(objectName .. '_placementdate', lpdbEntry.date)
	end

	return self
end

--- Set the LpdbInjector.
---@param lpdbInjector LpdbInjector An instance of a class that implements the LpdbInjector interface
---@return self
function BasePrizePool:setLpdbInjector(lpdbInjector)
	assert(Class.instanceOf(lpdbInjector, LpdbInjector), 'setLpdbInjector: Not an LPDB Injector')
	self._lpdbInjector = lpdbInjector
	return self
end

return BasePrizePool
