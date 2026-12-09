---
-- @Liquipedia
-- page=Module:Features/InfoCard/Controller
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Logic = Lua.import('Module:Logic')

local Html = Lua.import('Module:Widget/Html')

local Card = Lua.import('Module:Features/InfoCard/Components/Card')
local Description = Lua.import('Module:Features/InfoCard/Components/Description')
local InfoCardTable = Lua.import('Module:Features/InfoCard/Components/InfoCardTable')

local InfoCard = {}

---@param customProps InfoCardCustomProps
---@param args table
---@return VNode
function InfoCard.run(customProps, args)
	assert(customProps.customHeader or Logic.isNotEmpty(args.name), 'missing name input')

	local dataFields = InfoCard._dataFields(customProps, args)

	return Card{
		width = args.width or customProps.width or '460px',
		headerClasses = customProps.headerClasses and customProps.headerClasses(args) or {'wiki-backgroundcolor-light'},
		customHeader = customProps.customHeader and customProps.customHeader(args) or nil,
		name = args.name,
		link = args.link,
		image = args.image,
		imageDark = args.imageDark,
		imageSize = args.imageSize or '64x64px',
		description = Description{
			description = args.description,
			dataFields = customProps.dataFieldsInDescription and dataFields or nil,
			dataFieldBreaksLine = customProps.dataFieldBreaksLine,
		},
		iconsRow = customProps.iconsRow and customProps.iconsRow(args) or nil,
		dataFields = (not customProps.dataFieldsInDescription) and dataFields or nil,
		table = InfoCard._table(customProps, args),
		dataFieldBreaksLine = customProps.dataFieldBreaksLine,
	}
end

---@param customProps InfoCardCustomProps
---@param args table
---@return {items: Renderable[], info: (Renderable|Renderable[])}[]
function InfoCard._dataFields(customProps, args)
	return Array.map(customProps.dataFields, function(dataField)
		local prefix = dataField.key
		---@type string[]
		local inputs = Array.mapIndexes(function(index)
			return args[prefix .. index] or (index == 1 and args[prefix]) or nil
		end)
		if Logic.isEmpty(inputs) then
			return
		end

		---@type Renderable[]
		local items = Array.map(inputs, function(input, index)
			if not dataField.displayItem then
				return input
			end
			return dataField.displayItem(args, input, index)
		end)

		return {
			items = Array.interleave(items, customProps.dataFieldBreaksLine and Html.Br{} or ',&nbsp;'),
			info = dataField.displayKeyFunction and dataField.displayKeyFunction(args) or dataField.displayKey,
		}
	end)
end

---@param customProps InfoCardCustomProps
---@param args table
---@return Renderable[]?
function InfoCard._table(customProps, args)
	local datas = Array.mapIndexes(function(index)
		if Logic.isEmpty(args['title' .. index]) or Logic.isEmpty(args['value' .. index]) then
			return
		end
		local value
		if customProps.valueSeperator then
			value = Array.parseCommaSeparatedString(args['value' .. index], customProps.valueSeperator)
		else
			value = {args['value' .. index]}
		end
		return {title = args['title' .. index], value = value}
	end)

	if Logic.isEmpty(datas) then
		return
	end

	return InfoCardTable{datas = datas}
end

return InfoCard
