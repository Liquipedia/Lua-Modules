---
-- @Liquipedia
-- page=Module:Features/InfoCard/Controller
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Logic = Lua.import('Module:Logic')

local Card = Lua.import('Module:Features/InfoCard/Components/Card')
local Card = Lua.import('Module:Features/InfoCard/Components/Card')

local InfoCard = {}

---@param customProps InfoCardCustomProps
---@param args table
---@return VNode
function InfoCard.run(customProps, args)


	assert(customProps.customHeader or Logic.isNotEmpty(args.name), 'missing name input')


	return Card{
		width = args.width or customProps.width or '460px',
		headerClasses = customProps.headerClasses and customProps.headerClasses(args) or {'wiki-backgroundcolor-light'},
		customHeader = customProps.customHeader and customProps.customHeader(args) or nil,
		name = args.name,
		link = args.link,
		image = args.image,
		imageDark = args.imageDark,
		imageSize = args.imageSize or '64x64px',
		description = InfoCard._description(customProps, args),
		iconsRow = InfoCard._iconsRow(customProps, args),
		dataFields = InfoCard._dataFields(customProps, args),
		table = InfoCard._table(customProps, args),
	}
end

---@param customProps InfoCardCustomProps
---@param args table
---@return Renderable[]
function InfoCard._description(customProps, args)
	--todo add support for ow/mr
	return {args.description}
end

---@param customProps InfoCardCustomProps
---@param args table
---@return Renderable[]?
function InfoCard._iconsRow(customProps, args)
	--todo
	return {}
end

---@param customProps InfoCardCustomProps
---@param args table
---@return Renderable[]?
function InfoCard._dataFields(customProps, args)
	--todo
	return {}
end

---@param customProps InfoCardCustomProps
---@param args table
---@return Renderable[]?
function InfoCard._table(customProps, args)
	--todo
	return {}
end

return InfoCard
