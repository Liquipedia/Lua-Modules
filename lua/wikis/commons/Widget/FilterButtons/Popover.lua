---
-- @Liquipedia
-- page=Module:Widget/FilterButtons/Popover
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local FilterButtonsUtil = Lua.import('Module:FilterButtons/Util')
local FnUtil = Lua.import('Module:FnUtil')
local I18n = Lua.import('Module:I18n')
local String = Lua.import('Module:StringUtils')
local Table = Lua.import('Module:Table')

local Button = Lua.import('Module:Widget/Basic/Button')
local Component = Lua.import('Module:Widget/Component')
local Html = Lua.import('Module:Widget/Html')
local IconFa = Lua.import('Module:Widget/Image/Icon/Fontawesome')
local Label = Lua.import('Module:Widget/Basic/Label')
local TierLabel = Lua.import('Module:Widget/Tournament/TierLabel')

local CLASS_NAME = 'filter-popover'
-- Items are laid out in columns of at most this many rows
local MAX_ROWS = 6

local DEFAULT_TITLES = {
	game = 'Game',
	liquipediatier = 'Tier',
	liquipediatiertype = 'Type',
	region = 'Region',
}

local CLEAR_LABEL = 'Clear'
local SELECT_ALL_LABEL = 'Select all'

---@class FilterButtonsPopoverProps
---@field categories FilterButtonCategory[]?
---@field filterGroupPrefix string prefix of the filter groups; must not be shared with other filter buttons on the page
---@field label string?

local FilterButtonsPopover = {
	defaultProps = {
		label = 'Filter',
	}
}

---@param filterGroupPrefix string
---@param category FilterButtonCategory
---@return VNode
function FilterButtonsPopover.filterCategory(filterGroupPrefix, category)
	assert(
		Table.isNotEmpty(category.items),
		category.name .. ': List of items is required, either input or filled during load'
	)
	local transformValueToText = category.transform or FnUtil.identity
	local itemToPropertyValues = category.itemToPropertyValues or FnUtil.identity
	local groupName = filterGroupPrefix .. '-' .. category.name
	local title = category.title or DEFAULT_TITLES[category.name] or String.upperCaseFirst(category.name)
	local isTierCategory = category.name == 'liquipediatier'

	local items = Array.map(category.items, function (item)
		local value = itemToPropertyValues(item) or item
		return FilterButtonsPopover.createItem(
			value,
			Table.includes(category.defaultItems, value),
			transformValueToText(item),
			isTierCategory and TierLabel{tier = item, attributes = {['aria-hidden'] = 'true'}} or nil
		)
	end)
	-- Shows only featured items instead of the other options of the category, see FilterButtons.js
	if category.hasFeatured then
		table.insert(items, 1, FilterButtonsPopover.createItem(
			'curated',
			category.featuredByDefault == true,
			I18n.translate('filterbuttons-featured'),
			Label{
				labelScheme = 'tier',
				attributes = {['data-tier'] = 'featured', ['aria-hidden'] = 'true'},
				children = IconFa{iconName = 'featured'},
			}
		))
	end
	local columns = math.ceil(#items / MAX_ROWS)

	return Html.Div{
		classes = {
			CLASS_NAME .. '__category',
			columns > 1 and (CLASS_NAME .. '__category--multi-column') or nil,
		},
		children = {
			Html.Div{
				classes = {CLASS_NAME .. '__category-header'},
				children = {
					Html.Span{
						classes = {CLASS_NAME .. '__category-title'},
						children = title,
					},
					Html.Span{
						classes = {CLASS_NAME .. '__category-count'},
						attributes = {['data-filter-popover-category-count'] = groupName},
					},
					Html.Span{
						classes = {CLASS_NAME .. '__category-action'},
						attributes = {
							['data-filter-popover-toggle-all'] = groupName,
							['data-label-clear'] = CLEAR_LABEL,
							['data-label-select-all'] = SELECT_ALL_LABEL,
							role = 'button',
							tabindex = '0',
						},
					},
				},
			},
			Html.Div{
				classes = {CLASS_NAME .. '__items'},
				css = columns > 1 and {['--filter-popover-columns'] = columns} or nil,
				attributes = {
					['data-filter'] = 'data-filter',
					['data-filter-staged'] = '',
					['data-filter-effect'] = 'fade',
					['data-filter-group'] = groupName,
					['data-filter-default-curated'] = category.featuredByDefault and 'true' or nil,
				},
				children = items,
			},
		},
	}
end

---@param value string
---@param isDefault boolean
---@param label Renderable?
---@param badge Renderable?
---@return VNode
function FilterButtonsPopover.createItem(value, isDefault, label, badge)
	return Html.Div{
		classes = {CLASS_NAME .. '__item'},
		attributes = {
			['data-filter-on'] = value,
			['data-filter-default'] = tostring(isDefault),
			role = 'checkbox',
			-- The checked state, counts and labels are filled in by FilterButtons.js
			['aria-checked'] = 'false',
		},
		children = {
			Html.Span{
				classes = {CLASS_NAME .. '__checkbox'},
				children = IconFa{iconName = 'correct', screenReaderHidden = true},
			},
			Html.Span{
				classes = {CLASS_NAME .. '__item-label'},
				children = label,
			},
			badge,
		},
	}
end

---@param action 'reset'|'cancel'|'apply'
---@param variant 'ghost'|'secondary'|'primary'
---@param children Renderable|Renderable[]
---@return VNode
function FilterButtonsPopover.createFooterButton(action, variant, children)
	return Button{
		classes = {CLASS_NAME .. '__button', CLASS_NAME .. '__button--' .. action},
		variant = variant,
		size = 'sm',
		attributes = {['data-filter-popover-action'] = action},
		children = children,
	}
end

---Filter buttons displayed as checkboxes in a popover. Changes are only applied once confirmed.
---The interactivity is provided by FilterButtons.js.
---@param props FilterButtonsPopoverProps
---@return VNode
function FilterButtonsPopover.render(props)
	local categories = props.categories or Lua.import('Module:FilterButtons/Config').categories
	local filterGroupPrefix = props.filterGroupPrefix
	assert(String.isNotEmpty(filterGroupPrefix), 'FilterButtonsPopover: filterGroupPrefix is required')

	Array.forEach(categories, FilterButtonsUtil.loadCategory)

	return Html.Div{
		classes = {CLASS_NAME},
		attributes = {['data-filter-popover'] = ''},
		children = {
			FilterButtonsPopover.createToggle(props.label),
			Html.Div{
				classes = {CLASS_NAME .. '__panel'},
				attributes = {
					role = 'dialog',
					['aria-label'] = props.label,
				},
				children = {
					Html.Div{
						classes = {CLASS_NAME .. '__categories'},
						children = Array.map(categories, FnUtil.curry(FilterButtonsPopover.filterCategory, filterGroupPrefix)),
					},
					FilterButtonsPopover.createFooter(),
				},
			},
		},
	}
end

---@param label string?
---@return VNode
function FilterButtonsPopover.createToggle(label)
	-- Swapped for a <button> by FilterButtons.js; the `button` class opts out of the skin's <button> styling
	return Html.Div{
		classes = {CLASS_NAME .. '__toggle', 'button'},
		attributes = {['data-filter-popover-toggle'] = ''},
		children = {
			-- Keeps the count next to the label rather than as a separate flex item
			Html.Span{
				children = {
					label,
					Html.Span{attributes = {['data-filter-popover-count'] = ''}},
				},
			},
			IconFa{iconName = 'expand', screenReaderHidden = true},
		},
	}
end

---@return VNode
function FilterButtonsPopover.createFooter()
	return Html.Div{
		classes = {CLASS_NAME .. '__footer'},
		children = {
			FilterButtonsPopover.createFooterButton('reset', 'ghost', 'Reset'),
			Html.Div{
				classes = {CLASS_NAME .. '__footer-end'},
				children = {
					FilterButtonsPopover.createFooterButton('cancel', 'secondary', 'Cancel'),
					FilterButtonsPopover.createFooterButton('apply', 'primary', 'Apply'),
				},
			},
		},
	}
end

return Component.component(FilterButtonsPopover.render, FilterButtonsPopover.defaultProps)
