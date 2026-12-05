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
local TableWidgets = Lua.import('Module:Widget/Table2/All')
local WidgetUtil = Lua.import('Module:Widget/Util')

---@param image string
---@param imageDark string?
---@param description string
---@return VNode
local function makeImageAndDescription(image, imageDark, description)
	return TableWidgets.Row{
		children = {
			TableWidgets.Cell{
				children = Image{
					imageLight = image,
					imageDark = imageDark,
					size = '64x64px',
				}
			},
			TableWidgets.Cell{
				css = {['white-space'] = 'normal'},
				children = description,
			},
		},
	}
end

---@param dataDisplay? Renderable[]
---@return VNode?
local function makeDataDisplay(dataDisplay)
	if not dataDisplay then
		return
	end
	return TableWidgets.Row{
		children = TableWidgets.Cell{
			colspan = 2,
			children = Html.Div{
				css = {
					width = '100%',
					['white-space'] = 'normal',
					['font-size'] = '90%',
					display = 'flex',
					['flex-wrap'] = 'wrap',
					['align-content'] = 'stretch',
				},
				children = dataDisplay,
			}
		},
	}
end

---@param props InfoCardCardProps
---@return VNode
local function InfoCardCard(props)
	return TableWidgets.Table{
		css = {['margin-bottom'] = '0.5rem'},
		columns = {
			{align = 'center', width = '4.75rem'},
			{align = 'left', width = '23.25rem'},
		},
		children = {
			TableWidgets.TableHeader{
				children = TableWidgets.Row{
					children = TableWidgets.CellHeader{
						colspan = 2,
						classes = props.headerClasses,
						children = (props.link or Page.exists(props.name))
							and Link{link = props.link or props.name, children = props.name}
							or props.name,
					}
				}
			},
			TableWidgets.TableBody{
				children = WidgetUtil.collect(
					makeImageAndDescription(props.image, props.imageDark, props.description),
					makeDataDisplay(props.dataDisplay),
					props.dataDisplay and TableWidgets.Row{
						children = TableWidgets.Cell{colspan = 2, children = props.dataDisplay},
					} or nil
				)
			},
		}
	}
end

return Component.component(InfoCardCard)
