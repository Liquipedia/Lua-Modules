---
-- @Liquipedia
-- page=Module:Widget/NavBox
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Json = Lua.import('Module:Json')
local Logic = Lua.import('Module:Logic')
local Namespace = Lua.import('Module:Namespace')
local Table = Lua.import('Module:Table')
local Variables = Lua.import('Module:Variables')

local Component = Lua.import('Module:Widget/Component')
local AnalyticsWidget = Lua.import('Module:Widget/Analytics')
local Collapsible = Lua.import('Module:Widget/GeneralCollapsible/Default')
local NavBoxTitle = Lua.import('Module:Widget/NavBox/Title')

local NavBoxChild = Lua.import('Module:Widget/NavBox/Child')

---- technically from wiki input they will be all string representations
---@class NavBoxProps: NavBoxChildProps
---@field isChild boolean? # from wiki input string?
---@field child1 string|NavBoxChildProps
---@field title string
---@field hideonmobile boolean? # from wiki input string?
---@field hideEmpty boolean? # from wiki input string?
---@field template string?

local NavBox = {}

---@param props NavBoxProps
---@return VNode
function NavBox.render(props)
	if Logic.readBool(Table.extract(props, 'hideEmpty')) then
		NavBox._removeEmptyChildren(props)
	end

	-- if the NavBox is used as a child in another NavBox return the props as Json
	if Logic.readBool(props.isChild) then
		return Json.stringify(props)
	end

	assert(props.child1, 'No children inputted')

	local shouldCollapse = NavBox._determineCollapsedState(props)
	local navboxPosition = Variables.varDefault('has_infobox') and 'below infobox' or 'above infobox'

	local title = NavBoxTitle(Table.merge(props, {isWrapper = true}))
	-- have to extract so the child doesn't add the header too ...
	local titleInput = Table.extract(props, 'title')
	assert(titleInput, 'Missing "|title="')

	return AnalyticsWidget{
		analyticsName = 'Navbox',
		analyticsProperties = {
			['navbox-position'] = navboxPosition,
		},
		children = {
			Collapsible{
				attributes = {
					['aria-labelledby'] = titleInput:gsub(' ', '_'),
					role = 'navigation',
					['data-nosnippet'] = 0,
				},
				classes = {
					'navigation-not-searchable',
					'navbox',
					Logic.readBool(props.hideonmobile) and 'mobile-hide' or nil
				},
				shouldCollapse = shouldCollapse,
				titleWidget = title,
				children = {NavBoxChild(props)},
			}
		}
	}
end

---Removes the children without a list and without children of their own and renumbers the others.
---@private
---@param props NavBoxProps
function NavBox._removeEmptyChildren(props)
	local childKeys = Array.filter(Array.extractKeys(props), function(key)
		return type(key) == 'string' and key:match('^child%d+$')
	end)
	Array.sortInPlaceBy(childKeys, function(key) return tonumber(key:sub(6)) end)

	local children = Array.map(childKeys, function(key) return Table.extract(props, key) end)
	local childrenWithContent = Array.filter(children, function(child)
		local childProps = Json.parseIfTable(child) or {}
		return childProps[1] ~= nil or childProps.child1 ~= nil
	end)

	Array.forEach(childrenWithContent, function(child, index)
		props['child' .. index] = child
	end)
end

---@private
---@param props NavBoxProps
---@return boolean
function NavBox._determineCollapsedState(props)
	local collapsedInput = Logic.readBoolOrNil(Table.extract(props, 'collapsed'))

	-- case manually inputted true
	if collapsedInput then
		return collapsedInput
	end

	-- as a first step collapse at the top and uncollapse at the bottom
	-- as heuristic assume we are at the bottom if an infobox or HDB is above
	local uncollapseHeuristic = Variables.varDefault('has_infobox') -- any page with an infobox
		or Variables.varDefault('tournament_parent') -- any Page with a HDB

	-- case heuristic says to uncollapse and manual input doesn't say to collapse
	if uncollapseHeuristic then
		return false
	end
	if collapsedInput ~= false then
		return true
	end

	return (Namespace.isMain() or Namespace.isUser())
		and NavBox._getNumberOfChildren(props) > 4
end

---@private
---@param props NavBoxProps
---@return integer
function NavBox._getNumberOfChildren(props)
	local numberOfChildren = 0
	if props[1] or Logic.readBool(props.allowEmpty) then
		numberOfChildren = numberOfChildren + 1
	end
	-- if there are > 5 items in the list it will likely wrap as 2 lines on mobile, hence consider it as 2 lines
	if props[6] then
		numberOfChildren = numberOfChildren + 1
	end

	---@type table[]
	local currentChildren = Array.mapIndexes(function(rowIndex) return Json.parseIfTable(props['child' .. rowIndex]) end)

	Array.forEach(currentChildren, function(childProps)
		-- if the child is collapsed do not consider subchildren anymore
		if Logic.readBool(childProps.collapsed) then
			numberOfChildren = numberOfChildren + 1
			return
		end
		numberOfChildren = numberOfChildren + NavBox._getNumberOfChildren(childProps)
	end)

	return numberOfChildren
end

return Component.component(NavBox.render)
