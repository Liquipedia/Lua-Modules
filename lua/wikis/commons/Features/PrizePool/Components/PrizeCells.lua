---
-- @Liquipedia
-- page=Module:Features/PrizePool/Components/PrizeCells
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Currency = Lua.import('Module:Currency')
local LeagueIcon = Lua.import('Module:LeagueIcon')
local Logic = Lua.import('Module:Logic')
local String = Lua.import('Module:StringUtils')

local PrizePoolTypes = Lua.import('Module:Features/PrizePool/Types')

local Html = Lua.import('Module:Widget/Html')
local Link = Lua.import('Module:Widget/Basic/Link')
local TableWidgets = Lua.import('Module:Widget/Table2/All')
local WidgetUtil = Lua.import('Module:Widget/Util')

local BASE_CURRENCY = PrizePoolTypes.BASE_CURRENCY
local PrizeType = PrizePoolTypes.PrizeType

local LANG = mw.language.getContentLanguage()
local NON_BREAKING_SPACE = '&nbsp;'

local Div = Html.Div
local TableCellHeader = TableWidgets.CellHeader

--- Per prize type: the header cell, and the content of an opponent's cell (the table builds the cell).
local PrizeCells = {}

---@param currency string
---@param value number
---@param roundPrecision integer?
---@return Renderable[]
local function moneyContent(currency, value, roundPrecision)
	return {Currency.display(
		currency, value, {formatValue = true, formatPrecision = roundPrecision, displayCurrencyCode = false}
	)}
end

--- The league icon followed by a space, nothing without an icon.
---@param data {icon: string?, iconDark: string?, link: string?, title: string?}
---@return string[]
local function iconWithSpace(data)
	if String.isEmpty(data.icon) then
		return {}
	end
	return {
		LeagueIcon.display{link = data.link, name = data.title, iconDark = data.iconDark, icon = data.icon},
		NON_BREAKING_SPACE,
	}
end

---@param headerData table
---@param data number|string
---@return Renderable[]?
local function shareContent(headerData, data)
	if Logic.isNumeric(data) then
		---@cast data number
		return moneyContent(headerData.currency, data, headerData.roundPrecision)
	end
end

PrizeCells[PrizeType.BASE_CURRENCY] = {
	header = function(data)
		return TableCellHeader{children = Currency.display(BASE_CURRENCY)}
	end,
	content = function(headerData, data)
		if data > 0 then
			return moneyContent(BASE_CURRENCY, data, headerData.roundPrecision)
		end
	end,
}

PrizeCells[PrizeType.LOCAL_CURRENCY] = {
	header = function(data)
		return TableCellHeader{children = Currency.display(data.currency)}
	end,
	content = function(headerData, data)
		if data > 0 then
			return moneyContent(headerData.currency, data, headerData.roundPrecision)
		end
	end,
}

PrizeCells[PrizeType.PERCENTAGE] = {
	header = function(data)
		return TableCellHeader{children = data.title}
	end,
	content = function(headerData, data)
		if String.isNotEmpty(data) then
			return {data, '%'}
		end
	end,
}

PrizeCells[PrizeType.QUALIFIES] = {
	header = function(data)
		return TableCellHeader{children = 'Qualifies To'}
	end,
	content = function(headerData, data)
		if not data then
			return
		end

		return {Div{children = WidgetUtil.collect(
			iconWithSpace(headerData),
			Link{link = headerData.link, children = headerData.title}
		)}}
	end,
}

PrizeCells[PrizeType.POINTS] = {
	header = function(data)
		local headerDisplay = iconWithSpace(data)

		if String.isNotEmpty(data.title) then
			local text = String.isNotEmpty(data.titleLong)
				and Html.Abbr{title = data.titleLong, children = data.title}
				or data.title

			table.insert(headerDisplay, String.isNotEmpty(data.link) and Link{link = data.link, children = text} or text)
		end

		return TableCellHeader{children = headerDisplay}
	end,
	content = function(headerData, data)
		if data > 0 then
			return {LANG:formatNum(data)}
		end
	end,
}

PrizeCells[PrizeType.PLAYER_SHARE] = {
	header = function(data)
		return TableCellHeader{children = data.title or 'Player Prize'}
	end,
	content = shareContent,
}

PrizeCells[PrizeType.CLUB_SHARE] = {
	header = function(data)
		return TableCellHeader{children = data.title or 'Club Reward'}
	end,
	content = shareContent,
}

PrizeCells[PrizeType.FREETEXT] = {
	header = function(data)
		return TableCellHeader{children = data.title}
	end,
	content = function(headerData, data)
		if String.isNotEmpty(data) then
			return {data}
		end
	end,
}

return PrizeCells
