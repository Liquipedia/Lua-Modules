---
-- @Liquipedia
-- page=Module:Widget/GeneralCollapsible/Default
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Table = Lua.import('Module:Table')

local CollapsibleToggle = Lua.import('Module:Widget/GeneralCollapsible/Toggle')
local Component = Lua.import('Module:Widget/Component')
local Html = Lua.import('Module:Widget/Html')
local B = Html.B
local Div = Html.Div

---@class DefaultCollapsibleProps: HtmlNodeProps
---@field shouldCollapse boolean?
---@field title Renderable|Renderable[]?
---@field titleClasses string[]?
---@field titleWidget Renderable?
---@field collapseAreaClasses string[]?
---@field collapseAreaAttributes? table<string, string|number?>
---@field collapseAreaCss HtmlStyleProps?
---@field children Renderable|Renderable[]?
---@field popoverCollapseArea boolean?

---@param props DefaultCollapsibleProps
---@return HtmlNode
local function DefaultCollapsible(props)
	return Div{
		attributes = props.popoverCollapseArea and Table.mergeInto(
			{['data-collapsible-popover'] = 'true'}, props.attributes
		) or props.attributes,
		css = props.css,
		classes = Array.extend(
			'general-collapsible',
			(props.popoverCollapseArea or props.shouldCollapse) and 'collapsed' or nil,
			props.classes
		),
		children = {
			props.titleWidget or Div{
				classes = Array.extend('general-collapsible-default-header', props.titleClasses),
				children = {
					B{children = props.title, classes = {'general-collapsible-default-title'}},
					CollapsibleToggle{css = {float = 'right'}},
				}
			},
			Div{
				children = props.children,
				attributes = props.collapseAreaAttributes,
				css = props.collapseAreaCss,
				classes = Array.extend(
					'should-collapse',
					props.collapseAreaClasses
				),
			},
		}
	}
end

return Component.component(DefaultCollapsible)
