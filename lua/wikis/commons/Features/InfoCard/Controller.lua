---
-- @Liquipedia
-- page=Module:Features/InfoCard/Controller
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Arguments = Lua.import('Module:Arguments')
local Array = Lua.import('Module:Array')
local Logic = Lua.import('Module:Logic')

local Card = Lua.import('Module:Features/InfoCard/Components/Card')
local DataDisplay = Lua.import('Module:Features/InfoCard/Components/DataDisplay')
local Html = Lua.import('Module:Widget/Html')

local InfoCard = {}

---@param customProps InfoCardCustomProps
---@param frame Frame
---@return VNode
function InfoCard.run(customProps, frame)
	local args = Arguments.getArgs(frame)

	---@type {items: Renderable[], info: Renderable|Renderable[], inline: boolean?}[]
	local datas = Array.map(customProps.dataFields, function(dataField)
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
			items = Array.interleave(items, dataField.inline and ',&nbsp;' or Html.Br{}),
			info = dataField.displayKeyFunction and dataField.displayKeyFunction(args) or dataField.displayKey,
			inline = dataField.inline,
		}
	end)

	return Card{
		name = assert(args.name, 'missing name input'),
		link = args.link,
		headerClasses = customProps.headerClasses and customProps.headerClasses(args) or {'wiki-backgroundcolor-light'},
		image = assert(args.image, 'missing image input'),
		imageDark = args.imageDark,
		description = assert(args.description, 'missing description'),
		dataDisplay = Array.map(datas, DataDisplay),
	}
end

return InfoCard
