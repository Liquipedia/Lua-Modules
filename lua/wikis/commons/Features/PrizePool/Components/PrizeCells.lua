---
-- @Liquipedia
-- page=Module:Features/PrizePool/Components/PrizeCells
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Abbreviation = Lua.import('Module:Abbreviation')
local Currency = Lua.import('Module:Currency')
local LeagueIcon = Lua.import('Module:LeagueIcon')
local Logic = Lua.import('Module:Logic')
local String = Lua.import('Module:StringUtils')

local PrizePoolTypes = Lua.import('Module:Features/PrizePool/Types')

local Html = Lua.import('Module:Widget/Html')
local TableWidgets = Lua.import('Module:Widget/Table2/All')

local BASE_CURRENCY = PrizePoolTypes.BASE_CURRENCY
local PrizeType = PrizePoolTypes.PrizeType

local LANG = mw.language.getContentLanguage()
local NON_BREAKING_SPACE = '&nbsp;'

local Div = Html.Div
local TableCell = TableWidgets.Cell
local TableCellHeader = TableWidgets.CellHeader

--- Header and value cells per prize type. Plain functions: the table mutates the returned cells' props.
local PrizeCells = {}

---@param currency string
---@param value number
---@param roundPrecision integer?
---@return VNode
local function moneyCell(currency, value, roundPrecision)
	return TableCell{children = {
		Currency.display(currency, value, {formatValue = true, formatPrecision = roundPrecision, displayCurrencyCode = false})
	}}
end

---@param headerData table
---@param data number|string
---@return VNode?
local function shareCell(headerData, data)
	if Logic.isNumeric(data) then
		---@cast data number
		return moneyCell(headerData.currency, data, headerData.roundPrecision)
	end
end

PrizeCells[PrizeType.BASE_CURRENCY] = {
	header = function(data)
		return TableCellHeader{children = {Currency.display(BASE_CURRENCY)}}
	end,
	cell = function(headerData, data)
		if data > 0 then
			return moneyCell(BASE_CURRENCY, data, headerData.roundPrecision)
		end
	end,
}

PrizeCells[PrizeType.LOCAL_CURRENCY] = {
	header = function(data)
		return TableCellHeader{children = {Currency.display(data.currency)}}
	end,
	cell = function(headerData, data)
		if data > 0 then
			return moneyCell(headerData.currency, data, headerData.roundPrecision)
		end
	end,
}

PrizeCells[PrizeType.PERCENTAGE] = {
	header = function(data)
		return TableCellHeader{children = {data.title}}
	end,
	cell = function(headerData, data)
		if String.isNotEmpty(data) then
			return TableCell{children = {data .. '%'}}
		end
	end,
}

PrizeCells[PrizeType.QUALIFIES] = {
	header = function(data)
		return TableCellHeader{children = {'Qualifies To'}}
	end,
	cell = function(headerData, data)
		if not data then
			return
		end

		local content = {}
		if String.isNotEmpty(headerData.icon) then
			local icon = LeagueIcon.display{
				link = headerData.link, name = headerData.title,
				iconDark = headerData.iconDark, icon = headerData.icon,
			}
			table.insert(content, icon)
			table.insert(content, NON_BREAKING_SPACE)
		end

		if String.isNotEmpty(headerData.title) then
			table.insert(content, '[[' .. headerData.link .. '|' .. headerData.title .. ']]')
		else
			table.insert(content, '[[' .. headerData.link .. ']]')
		end

		return TableCell{children = {Div{children = content}}}
	end,
}

PrizeCells[PrizeType.POINTS] = {
	header = function(data)
		local headerDisplay = {}

		if String.isNotEmpty(data.icon) then
			local icon = LeagueIcon.display{
				link = data.link, icon = data.icon, iconDark = data.iconDark, name = data.title
			}
			table.insert(headerDisplay, icon)
			table.insert(headerDisplay, NON_BREAKING_SPACE)
		end

		if String.isNotEmpty(data.title) then
			local text
			if String.isNotEmpty(data.titleLong) then
				text = Abbreviation.make{text = data.title, title = data.titleLong}
			elseif String.isNotEmpty(data.title) then
				text = data.title
			end

			if String.isNotEmpty(data.link) then
				text = '[[' .. data.link .. '|' .. text .. ']]'
			end

			table.insert(headerDisplay, text)
		end

		return TableCellHeader{children = headerDisplay}
	end,
	cell = function(headerData, data)
		if data > 0 then
			return TableCell{children = {LANG:formatNum(data)}}
		end
	end,
}

PrizeCells[PrizeType.PLAYER_SHARE] = {
	header = function(data)
		return TableCellHeader{children = {data.title or 'Player Prize'}}
	end,
	cell = shareCell,
}

PrizeCells[PrizeType.CLUB_SHARE] = {
	header = function(data)
		return TableCellHeader{children = {data.title or 'Club Reward'}}
	end,
	cell = shareCell,
}

PrizeCells[PrizeType.FREETEXT] = {
	header = function(data)
		return TableCellHeader{children = {data.title}}
	end,
	cell = function(headerData, data)
		if String.isNotEmpty(data) then
			return TableCell{children = {data}}
		end
	end,
}

return PrizeCells
