---
-- @Liquipedia
-- page=Module:Widget/NavBox/Title
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Html = Lua.import('Module:Widget/Html')
local B = Html.B
local Div = Html.Div
local Span = Html.Span
local Tr = Html.Tr
local Th = Html.Th

local Component = Lua.import('Module:Widget/Component')
local CollapsibleToggle = Lua.import('Module:Widget/GeneralCollapsible/Toggle')
local EditButton = Lua.import('Module:Widget/NavBox/EditButton')
local Link = Lua.import('Module:Widget/Basic/Link')
local WidgetUtil = Lua.import('Module:Widget/Util')

---@class NavBoxTitleProps: NavBoxChildProps
---@field isWrapper boolean?
---@field template string?
---@field colSpan integer?

local NavBoxTitle = {
	defaultProps = {
		title = 'Click on the "show"/"hide" link on the right to collapse/uncollapse the full list',
	}
}

---@param props NavBoxTitleProps
---@return VNode
function NavBoxTitle.render(props)
	local titleText = NavBoxTitle._getTitleText(props)

	if props.isWrapper then
		return Div{
			classes = {'navbox-title'},
			children = WidgetUtil.collect(
				EditButton{templateLink = props.template},
				B{children = titleText},
				CollapsibleToggle{css = {float = 'right'}}
			)
		}
	end

	return Tr{
		children = {
			Th{
				attributes = {colspan = props.colSpan},
				classes = {'navbox-title'},
				children = titleText,
			}
		}
	}
end

---@private
---@param props NavBoxTitleProps
---@return Renderable|Renderable[]
function NavBoxTitle._getTitleText(props)
	local titleLink = props.titleLink
	local titleText = titleLink and Link{link = titleLink, children = {props.title}} or props.title
	local mobileTitle = props.mobileTitle and titleLink and Link{link = titleLink, children = {props.mobileTitle}}
		or props.mobileTitle
	return {
		mobileTitle and Span{children = titleText, classes = {'mobile-hide'}} or titleText,
		mobileTitle and Span{children = mobileTitle, classes = {'mobile-only'}} or nil,
	}
end

return Component.component(NavBoxTitle.render, NavBoxTitle.defaultProps)
