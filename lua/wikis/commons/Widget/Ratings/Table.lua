---
-- @Liquipedia
-- page=Module:Widget/Ratings/Table
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Date = Lua.import('Module:Date/Ext')
local Icon = Lua.import('Module:Icon')
local Variables = Lua.import('Module:Variables')

local Component = Lua.import('Module:Widget/Component')
local Context = Lua.import('Module:Widget/ComponentContext')
local RatingsContexts = Lua.import('Module:Widget/Contexts/Ratings')
local WidgetUtil = Lua.import('Module:Widget/Util')
local Html = Lua.import('Module:Widget/Html')
local Link = Lua.import('Module:Widget/Basic/Link')
local IconImage = Lua.import('Module:Widget/Image/Icon/Image')
local TableWidgets = Lua.import('Module:Widget/Table2/All')

local TABLE_INDEX_VARIABLE = 'ratingsTableIndex'

---@class RatingsTableProps
---@field columns table[]
---@field headerCells Renderable[]
---@field rows Renderable[]
---@field lastUpdated string # ISO date
---@field dataProviderLogo string?
---@field isSmallerVersion boolean?
---@field rankingsPage string?

---@type RatingsTableProps
local defaultProps = {
	columns = {},
	headerCells = {},
	rows = {},
	lastUpdated = '',
	rankingsPage = 'Portal:Rankings',
}

--- Graph ids repeat in every table, so they are prefixed with a page-wide table index
---@return string
local function nextTableId()
	local index = (tonumber(Variables.varDefault(TABLE_INDEX_VARIABLE)) or 0) + 1
	Variables.varDefine(TABLE_INDEX_VARIABLE, index)
	return tostring(index)
end

--- Frame shared by the ratings displays: last updated, data provider credit, column headers and footer
---@param props RatingsTableProps
---@return VNode
local function RatingsTable(props)
	local title = Html.Div {
		children = WidgetUtil.collect(
			Html.Div {
				children = {
					Html.Span { children = 'Last updated: ' .. Date.toYmdInUtc(Date.parseIsoDate(props.lastUpdated)) }
				},
				classes = { 'ranking-table__top-row-text' }
			},
			props.dataProviderLogo and Html.Div {
				children = {
					Html.Span { children = 'Data provided by ' },
					IconImage { imageLight = props.dataProviderLogo, size = '90px' }
				},
				classes = { 'ranking-table__top-row-logo-container' }
			} or nil
		),
		classes = { 'ranking-table__top-row' },
	}

	local footer = Link {
		link = props.rankingsPage,
		linktype = 'internal',
		children = {
			Html.Div {
				children = { 'See Rankings Page', Icon.makeIcon { iconName = 'goto' } },
				classes = { 'ranking-table__footer-button' },
			}
		},
	}

	return Html.Div {
		attributes = {
			['data-ranking-table'] = 'content',
		},
		children = Context.Provider {
			def = RatingsContexts.TableId,
			value = nextTableId(),
			children = {
				TableWidgets.Table {
					columns = props.columns,
					striped = false,
					title = title,
					footer = props.isSmallerVersion and footer or nil,
					classes = { props.isSmallerVersion and 'ranking-table--small' or nil },
					tableAttributes = { ['data-ranking-table'] = 'table' },
					tableClasses = { 'ranking-table' },
					children = WidgetUtil.collect(
						TableWidgets.TableHeader {
							children = { TableWidgets.Row { children = props.headerCells } }
						},
						TableWidgets.TableBody {
							children = props.rows
						}
					)
				}
			},
		}
	}
end

return Component.component(RatingsTable, defaultProps)
