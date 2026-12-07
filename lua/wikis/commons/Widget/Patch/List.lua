---
-- @Liquipedia
-- page=Module:Widget/Patch/List
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local DateExt = Lua.import('Module:Date/Ext')
local FnUtil = Lua.import('Module:FnUtil')
local Logic = Lua.import('Module:Logic')
local Patch = Lua.import('Module:Patch')
local TableFormatter = Lua.import('Module:Format/Table')

local Component = Lua.import('Module:Widget/Component')
local DataTable = Lua.import('Module:Widget/Basic/DataTable')
local IconFontawesome = Lua.import('Module:Widget/Image/Icon/Fontawesome')
local Link = Lua.import('Module:Widget/Basic/Link')
local Html = Lua.import('Module:Widget/Html')
local B = Html.B
local Fragment = Html.Fragment
local Li = Html.Li
local Span = Html.Span
local Td = Html.Td
local Th = Html.Th
local Tr = Html.Tr
local Ul = Html.Ul
local WidgetUtil = Lua.import('Module:Widget/Util')

local COLUMNS = {
	{
		header = {
			IconFontawesome{iconName = 'patch'},
			' Patch',
		},
		width = '280px',
		row = function(patch, isLatestPatch)
			local name = Logic.nilIfEmpty(patch.displayName) or patch.pageName:gsub('_', ' '):gsub('^Patch/', '')
			return {
				Link{
					link = patch.pageName,
					children = {name},
				},
				isLatestPatch and ' (latest)' or nil,
			}
		end
	},
	{
		hide = function(config)
			return not config.showVersion
		end,
		header = {'Version'},
		width = '280px',
		row = function(patch, isLatestPatch)
			-- the later and the nilIfEmpty wrapper can be kicked once all wikis switched to standardized infobox patch
			local versionStorage = patch.version
			if Logic.isEmpty(versionStorage) then return {} end
			local rawVersion = versionStorage:gsub('%(', '|'):gsub('%)', '|')
			local versions = Array.parseCommaSeparatedString(rawVersion, '|')
			return {
				B{children = {versions[1] or ''}},
				versions[2] and ' (' or nil,
				versions[2],
				versions[2] and ')' or nil,
			}
		end
	},
	{
		header = {
			IconFontawesome{iconName = 'calendar', colorClass = 'gray-text'},
			' Release Date',
		},
		width = '180px',
		row = function(patch, isLatestPatch)
			return {
				DateExt.formatTimestamp('F j, Y', patch.releaseDate.timestamp)
			}
		end
	},
	{
		header = {
			IconFontawesome{iconName = 'highlights', colorClass = 'gold-text'},
			' Release Highlights',
		},
		width = '490px',
		row = function(patch, isLatestPatch)
			if Logic.isEmpty(patch.highlights) then return end
			return {
				Ul{children = Array.map(patch.highlights, function(highlight)
					return Li{children = highlight}
				end)}
			}
		end
	},
}

---@class PatchListState
---@field config {collapsed: boolean, showMonthHeaders: boolean, showVersion: boolean, yearInAnchorText: boolean}
---@field latestPatchDate integer
---@field latestPatchPage string
---@field currentAnchor string?

local PatchList = {}

---@param props table
---@return VNode
function PatchList.render(props)
	local state = PatchList._parse(props)
	local patches = PatchList._fetch(props)

	return DataTable{
		classes = {'collapsible', state.config.collapsed and 'collapsed' or nil},
		children = WidgetUtil.collect(
			PatchList._buildHeader(state),
			Array.map(patches, FnUtil.curry(PatchList._buildRow, state)),
			PatchList._footer(state)
		)
	}
end

---@param props table
---@return PatchListState
function PatchList._parse(props)
	-- fetch the latest patch
	local latestPatch = Patch.getLatestPatch{game = props.game}
	assert(latestPatch, 'No patch found for |game="' .. (props.game or '') .. '"')

	return {
		config = {
			collapsed = Logic.readBool(props.collapsed),
			showMonthHeaders = not Logic.readBool(props.noheadermonth),
			showVersion = Logic.readBool(props.showVersion),
			yearInAnchorText = not tonumber(props.year),
		},
		latestPatchDate = latestPatch.releaseDate.timestamp,
		latestPatchPage = latestPatch.pageName,
	}
end

---@param props table
---@return StandardPatch[]
function PatchList._fetch(props)
	local fetchConfig = {
		game = props.game,
		startDate = DateExt.readTimestamp(props.sdate),
		endDate = DateExt.readTimestamp(props.edate),
		year = tonumber(props.year),
		limit = tonumber(props.limit),
	}

	local patches = Patch.getByGameYearStartDateEndDate(fetchConfig)
	assert(type(patches[1]) == 'table',
		'No patches found for the given criteria: ' .. TableFormatter.toLuaCode(fetchConfig, {asText = true}))

	return patches
end

---@param state PatchListState
---@return VNode
function PatchList._buildHeader(state)
	return Tr{children = Array.map(COLUMNS, function(column)
		if column.hide and column.hide(state.config) then return end
		return Th{
			css = {['font-size'] = '1rem', width = column.width},
			children = column.header,
		}
	end)}
end

---@param state PatchListState
---@return VNode
function PatchList._footer(state)
	return Tr{children = Td{
		css = {['font-weight'] = 'bold', ['text-align'] = 'center'},
		attributes = {colspan = PatchList._numberOfColumns(state)},
		children = {Link{
			link = '#top',
			children = {'Back to the Top'},
		}},
	}}
end

---@param state PatchListState
---@param patch StandardPatch
---@return VNode
function PatchList._buildRow(state, patch)
	local isLatestPatch = patch.releaseDate.timestamp == state.latestPatchDate and patch.pageName == state.latestPatchPage
	return Fragment{children = WidgetUtil.collect(
		PatchList._monthHeaderRow(state, patch),
		Tr{children = Array.map(COLUMNS, function(column)
			if column.hide and column.hide(state.config) then return end
			return Td{
				css = {['font-size'] = '0.875rem'},
				children = column.row(patch, isLatestPatch)
			}
		end)}
	)}
end

---@param state PatchListState
---@return integer
function PatchList._numberOfColumns(state)
	return Array.reduce(COLUMNS, function(currentSum, column)
		if column.hide and column.hide(state.config) then return currentSum end
		return currentSum + 1
	end, 0)
end

---@param state PatchListState
---@param patch StandardPatch
---@return VNode?
function PatchList._monthHeaderRow(state, patch)
	local month = DateExt.formatTimestamp('M', patch.releaseDate.timestamp)
	local year = patch.releaseDate.year
	local anchor = month .. '_' .. year
	if anchor == state.currentAnchor then return end
	state.currentAnchor = anchor

	if state.config.showMonthHeaders then
		return Tr{children = {Td{
			attributes = {colspan = PatchList._numberOfColumns(state)},
			classes = {'gray-bg'},
			css = {['text-align'] = 'center'},
			children = {
				Span{
					attributes = {id = anchor},
					css = {position = 'relative', top = '-250px', visibility = 'hidden'},
				},
				B{children = {
					month,
					state.config.yearInAnchorText and (' ' .. year) or nil,
				}}
			},
		}}}
	end

	return Tr{
		css = {height = 0, padding = 0, margin = 0, border = 'none'},
		children = {Td{
			attributes = {colspan = PatchList._numberOfColumns(state)},
			css = {height = 0, padding = 0, margin = 0, border = 'none'},
			children = {Span{
				attributes = {id = anchor},
				css = {position = 'relative', top = '-250px', visibility = 'hidden'}
			}},
		}},
	}
end

return Component.component(PatchList.render)
