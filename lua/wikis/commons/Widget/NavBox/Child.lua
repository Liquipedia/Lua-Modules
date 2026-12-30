---
-- @Liquipedia
-- page=Module:Widget/NavBox/Child
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Image = Lua.import('Module:Image')
local Json = Lua.import('Module:Json')
local Logic = Lua.import('Module:Logic')
local Table = Lua.import('Module:Table')

local Html = Lua.import('Module:Widget/Html')
local Div = Html.Div
local Span = Html.Span
local Tbl = Html.Table
local Tr = Html.Tr
local Th = Html.Th
local Td = Html.Td

local Component = Lua.import('Module:Widget/Component')
local NavBoxTitle = Lua.import('Module:Widget/NavBox/Title')
local WidgetUtil = Lua.import('Module:Widget/Util')

local NavBoxList = Lua.import('Module:Widget/NavBox/List')

local EMPTY_CHILD_ERROR = 'Empty child found'

---@class NavBoxChildProps: table<integer, string?>
---@field name string?
---@field mobileName string?
---@field title string?
---@field mobileTitle string?
---@field titleLink string?
---@field collapsed boolean? # from wiki input string?
---@field center boolean? # from wiki input string?
---@field allowEmpty boolean? # from wiki input string?
---@field hideEmpty boolean? # from wiki input string?
---@field supressHtmlList boolean? # from wiki input string?
---@field image string?
---@field imageleft string?
---@field imagedark string?
---@field imageleftdark string?
---@field imagesize string?
---@field imageleftsize string?
---@field imagelink string?
---@field imagedarklink string?
---@field imageShowOnMobile boolean? # from wiki input string?
---@field imageleftShowOnMobile boolean? # from wiki input string?
---@field child1 string|NavBoxChildProps?
---@field child2 string|NavBoxChildProps?
---@field child3 string|NavBoxChildProps? # childX for X >=4 is supported too

local NavBoxChild = {
	defaultProps = {
		imagesize = '30px',
		imagelink = '',
		imageleftsize = '30px',
		imageleftlink = '',
		center = false,
	}
}

local defaultPropsMT = {__index = NavBoxChild.defaultProps}

---@param props NavBoxChildProps
---@param context Context?
---@return VNode?
function NavBoxChild.render(props, context)
	local hideEmpty = Logic.readBool(props.hideEmpty)
	if not (Logic.readBool(props.allowEmpty) or props[1] or props.child1) then
		assert(hideEmpty, EMPTY_CHILD_ERROR)
		return
	end

	local listElements = Array.mapIndexes(function(index)
		return props[index]
	end)
	local listCss = {['text-align'] = Logic.readBool(props.center) and 'center' or nil}

	if not props.child1 then
		return NavBoxList{children = listElements, css = listCss, supressHtmlList = Logic.readBool(props.supressHtmlList)}
	end

	-- do not stop at the first missing child, so that the children after it are shown as well
	local lastChildIndex = Array.max(Array.map(Array.extractKeys(props), function(key)
		return tonumber(tostring(key):match('^child(%d+)$'))
	end)) or 0
	local children = Array.mapRange(1, lastChildIndex, function(rowIndex)
		return NavBoxChild._getChild(props['child' .. rowIndex], context, hideEmpty)
	end)
	children = Array.filter(children, function(child) return child.child ~= nil end)
	---@cast children {name: string?, mobileName: string?, child: Renderable}[]

	if props[1] then
		table.insert(children, {
			name = props.name,
			mobileName = props.mobileName,
			child = NavBoxList{children = listElements, css = listCss}
		})
	end

	if hideEmpty and #children == 0 then return end

	local config = {
		rowSpan = #children,
		anyHasName = Array.any(children, function(child)
			return Logic.isNotEmpty(child.name)
		end),
	}

	local colSpan = ((props.imageleft or props.imageleftdark) and 1 or 0)
		+ (config.anyHasName and 1 or 0)
		+ 1 -- middle Row is always shown
		+ ((props.image or props.imagedark) and 1 or 0)

	local shouldCollapse = Logic.readBool(props.collapsed)

	return Tbl{
		classes = {
			'nowraplinks',
			'navbox-inner',
			shouldCollapse and 'collapsible' or nil,
			shouldCollapse and 'collapsed' or nil,
		},
		children = WidgetUtil.collect(
			(props.title or shouldCollapse) and NavBoxTitle(Table.merge(props, {colSpan = colSpan})) or nil,
			Array.map(children, function (child, childIndex)
				return NavBoxChild._toRow(props, config, child, childIndex)
			end)
		)
	}
end

---@param childProps table|string?
---@param context Context?
---@param hideEmpty boolean
---@return {name: string?, mobileName: string?, child: VNode?}?
function NavBoxChild._getChild(childProps, context, hideEmpty)
	if Logic.isEmpty(childProps) then return nil end
	if type(childProps) ~= 'table' then
		childProps = Json.parseIfTable(childProps)
	end
	assert(Logic.isNotEmpty(childProps), EMPTY_CHILD_ERROR)
	---@cast childProps -nil
	childProps.hideEmpty = childProps.hideEmpty or hideEmpty

	return {
		name = childProps.name,
		mobileName = childProps.mobileName,
		child = NavBoxChild.render(setmetatable(childProps, defaultPropsMT), context)
	}
end

---@param props NavBoxChildProps
---@param config {rowSpan: integer, anyHasName: boolean}
---@param child {name: string?, mobileName: string?, child: Renderable}
---@param childIndex integer
---@return Renderable
function NavBoxChild._toRow(props, config, child, childIndex)
	return Tr{
		children = WidgetUtil.collect(
			NavBoxChild._makeImage(props, config, childIndex, true),
			child.name and Th{
				classes = {'navbox-group'},
				children = {
					child.mobileName and Span{children = child.name, classes = {'mobile-hide'}} or child.name or '',
					child.mobileName and Span{children = child.mobileName, classes = {'mobile-only'}} or nil,
				},
				css = {width = '1%'},
			} or nil,
			Td{
				attributes = {colspan = config.anyHasName and (not child.name) and 2 or nil},
				classes = {'navbox-list', 'hlist-group'},
				css = {padding = 0, width = '100%'},
				children = {child.child},
			},
			NavBoxChild._makeImage(props, config, childIndex, false)
		)
	}
end

---@param props NavBoxChildProps
---@param config {rowSpan: integer, anyHasName: boolean}
---@param childIndex integer
---@param isLeft boolean
---@return Renderable?
function NavBoxChild._makeImage(props, config, childIndex, isLeft)
	local prefix = 'image' .. (isLeft and 'left' or '')
	local lightMode = props[prefix]
	local darkMode = props[prefix .. 'dark']
	local padding = isLeft and '0 2px 0 0' or '0 0 0 2px'
	local hideOnMobile = not Logic.readBool(props[prefix .. 'ShowOnMobile'])

	if childIndex ~= 1 or not (lightMode or darkMode) then
		return
	end

	return Td{
		attributes = {rowspan = config.rowSpan},
		classes = {
			'navbox-image',
			hideOnMobile and 'mobile-hide' or nil,
		},
		css = {width = '1px', padding = padding},
		children = Div{children = {
			Image.display(
				lightMode,
				darkMode,
				{size = props[prefix .. 'size'], link = props[prefix .. 'link']}
			)
		}}
	}
end

return Component.component(NavBoxChild.render, NavBoxChild.defaultProps)
