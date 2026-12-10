---
-- @Liquipedia
-- page=Module:Features/InfoCard/Components/Card
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Page = Lua.import('Module:Page')

local Component = Lua.import('Module:Widget/Component')
local Html = Lua.import('Module:Widget/Html')
local Image = Lua.import('Module:Widget/Image/Icon/Image')
local Link = Lua.import('Module:Widget/Basic/Link')
local WidgetUtil = Lua.import('Module:Widget/Util')

local DataFields = Lua.import('Module:Features/InfoCard/Components/DataFields')

---@param props InfoCardCardProps
---@return VNode
local function InfoCardCard(props)
	return Html.Div{
		classes = {'generic-border'},
		css = {
			['max-width'] = props.width,
			width = '100%',
			['border-radius'] = '0.625rem',
			overflow = 'hidden',
		},
		children = WidgetUtil.collect(
			Html.Div{
				classes = props.headerClasses,
				css = {
					padding = '0.5rem 0.75rem',
				},
				children = props.customHeader or Html.B{children = (props.link or Page.exists(props.name))
					and Link{link = props.link or props.name, children = props.name}
					or props.name},
			},
			Html.Div{
				css = {
					display = 'flex',
					gap = '0.75rem',
					padding = '0.75rem',
				},
				children = {
					props.image and Image{
						imageLight = props.image,
						imageDark = props.imageDark,
						size = props.imageSize,
					} or nil,
					Html.Div{
						css = {
							flex = '1 1 auto',
							['min-width'] = 0,
						},
						children = props.description,
					}

				}
			},
			props.iconsRow,
			DataFields{dataFields = props.dataFields, dataFieldBreaksLine = props.dataFieldBreaksLine},
			props.table,
			props.bottom
		),
	}
end

return Component.component(InfoCardCard)
