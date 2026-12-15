---
-- @Liquipedia
-- page=Module:Widget/Match/Summary/Ffa/ContentItemContainer
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Logic = Lua.import('Module:Logic')

local Component = Lua.import('Module:Widget/Component')
local ChevronToggle = Lua.import('Module:Widget/GeneralCollapsible/ChevronToggle')
local GeneralCollapsible = Lua.import('Module:Widget/GeneralCollapsible/Default')
local Html = Lua.import('Module:Widget/Html')

---@class MatchSummaryFfaContentItem
---@field icon Renderable?
---@field title string?
---@field content Renderable?

---@class MatchSummaryFfaContentItemContainerProps
---@field collapsed boolean?
---@field collapsible boolean?
---@field contentClass string?
---@field title string?
---@field items MatchSummaryFfaContentItem[]

---@param props MatchSummaryFfaContentItemContainerProps
---@return VNode?
local function MatchSummaryFfaContentItem(props)
	if Logic.isEmpty(props.items) then
		return
	end
	local hasContentClass = props.contentClass ~= nil
	local containerClasses = {'panel-content__container'}
	local containerAttributes = {role = 'tabpanel'}
	local list = Html.Ul{
		classes = {props.contentClass},
		children = Array.map(props.items, function(item)
			return Html.Li{
				classes = hasContentClass and {props.contentClass .. '__list-item'} or nil,
				children = {
					Html.Span{
						classes = hasContentClass and {props.contentClass .. '__icon'} or nil,
						children = item.icon,
					},
					Html.Span{
						classes = hasContentClass and {props.contentClass .. '__title'} or nil,
						children = item.title,
					},
					Html.Div{
						classes = hasContentClass and {props.contentClass .. '__container'} or nil,
						children = item.content,
					},
				},
			}
		end),
	}

	if not Logic.readBool(props.collapsible) then
		return Html.Div{
			classes = containerClasses,
			attributes = containerAttributes,
			children = list,
		}
	end

	return GeneralCollapsible{
		classes = {'panel-content__collapsible'},
		shouldCollapse = Logic.readBool(props.collapsed),
		titleWidget = Html.Span{
			classes = {'panel-content__button'},
			attributes = {
				['data-collapsible-click-region'] = 'true',
			},
			children = {
				ChevronToggle{},
				Html.Span{children = props.title},
			}
		},
		collapseAreaClasses = containerClasses,
		collapseAreaAttributes = containerAttributes,
		children = list,
	}
end

return Component.component(MatchSummaryFfaContentItem)
