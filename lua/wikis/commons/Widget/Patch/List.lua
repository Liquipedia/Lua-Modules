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
local IconFontawesome = Lua.import('Module:Widget/Image/Icon/Fontawesome')
local Link = Lua.import('Module:Widget/Basic/Link')
local ListWidgets = Lua.import('Module:Widget/List')
local Html = Lua.import('Module:Widget/Html')
local B = Html.B
local Span = Html.Span
local TableWidgets = Lua.import('Module:Widget/Table2/All')
local WidgetUtil = Lua.import('Module:Widget/Util')

---@class PatchListColumn
---@field hide? fun(config: table): boolean
---@field header Renderable[]
---@field def Table2ColumnDef
---@field row fun(patch: StandardPatch, isLatestPatch: boolean): Renderable[]?

---@type PatchListColumn[]
local COLUMNS = {
	{
		header = {
			IconFontawesome{iconName = 'patch'},
			' Patch',
		},
		def = {width = '280px'},
		row = function(patch, isLatestPatch)
			local name = Logic.emptyOr(
				patch.displayName,
				(patch.pageName:gsub('_', ' '):gsub('^Patch/', ''))
			)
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
		def = {width = '280px'},
		row = function(patch, isLatestPatch)
			-- the later and the nilIfEmpty wrapper can be kicked once all wikis switched to standardized infobox patch
			local versionStorage = patch.version
			if Logic.isEmpty(versionStorage) then return {} end
			---@cast versionStorage -nil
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
		def = {width = '180px'},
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
		def = {width = '490px'},
		row = function(patch, isLatestPatch)
			return {
				ListWidgets.Unordered{children = patch.highlights}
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

	return TableWidgets.Table{
		tableClasses = {'collapsible', state.config.collapsed and 'collapsed' or nil},
		columns = Array.map(COLUMNS, function(column)
			if column.hide and column.hide(state.config) then return end
			return column.def
		end),
		children = {
			TableWidgets.TableHeader{children = PatchList._buildHeader(state)},
			TableWidgets.TableBody{
				children = Array.map(patches, FnUtil.curry(PatchList._buildRow, state))
			},
		},
		footer = PatchList._footer()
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
	return TableWidgets.Row{children = Array.map(COLUMNS, function(column)
		if column.hide and column.hide(state.config) then return end
		return TableWidgets.CellHeader{
			css = {['font-size'] = '1rem'},
			children = column.header,
		}
	end)}
end

---@return VNode
function PatchList._footer()
	return Link{
		link = '#top',
		children = {'Back to the Top'},
	}
end

---@param state PatchListState
---@param patch StandardPatch
---@return VNode[]
function PatchList._buildRow(state, patch)
	local isLatestPatch = patch.releaseDate.timestamp == state.latestPatchDate and patch.pageName == state.latestPatchPage
	local anchor = PatchList._newMonthAnchor(state, patch)
	-- without month headers, the anchor goes into the first cell of the month's first row
	local cellAnchor = anchor and not state.config.showMonthHeaders and PatchList._anchorSpan(anchor) or nil

	return WidgetUtil.collect(
		anchor and state.config.showMonthHeaders and PatchList._monthHeaderRow(state, patch, anchor) or nil,
		TableWidgets.Row{children = Array.map(COLUMNS, function(column, columnIndex)
			if column.hide and column.hide(state.config) then return end
			return TableWidgets.Cell{
				css = {['font-size'] = '0.875rem'},
				nowrap = false,
				children = WidgetUtil.collect(
					columnIndex == 1 and cellAnchor or nil,
					column.row(patch, isLatestPatch)
				)
			}
		end)}
	)
end

---Returns the month anchor if the patch starts a new month, nil otherwise
---@param state PatchListState
---@param patch StandardPatch
---@return string?
function PatchList._newMonthAnchor(state, patch)
	local anchor = DateExt.formatTimestamp('M', patch.releaseDate.timestamp) .. '_' .. patch.releaseDate.year
	if anchor == state.currentAnchor then return end
	state.currentAnchor = anchor
	return anchor
end

---@param anchor string
---@return VNode
function PatchList._anchorSpan(anchor)
	return Span{
		attributes = {id = anchor},
		css = {position = 'relative', top = '-250px', visibility = 'hidden'},
	}
end

---@param state PatchListState
---@param patch StandardPatch
---@param anchor string
---@return VNode
function PatchList._monthHeaderRow(state, patch, anchor)
	return TableWidgets.Row{
		section = 'subhead',
		children = TableWidgets.CellHeader{
			align = 'center',
			children = {
				PatchList._anchorSpan(anchor),
				DateExt.formatTimestamp('M', patch.releaseDate.timestamp),
				state.config.yearInAnchorText and (' ' .. patch.releaseDate.year) or nil,
			},
		},
	}
end

return Component.component(PatchList.render)
