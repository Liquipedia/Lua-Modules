---
-- @Liquipedia
-- page=Module:Features/PlayerSetup/Components/Table
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Logic = Lua.import('Module:Logic')

local Component = Lua.import('Module:Widget/Component')
local Dialog = Lua.import('Module:Widget/Basic/Dialog')
local Html = Lua.import('Module:Widget/Html')
local IconFa = Lua.import('Module:Widget/Image/Icon/Fontawesome')
local TableWidgets = Lua.import('Module:Widget/Table2/All')
local WidgetUtil = Lua.import('Module:Widget/Util')

local Types = Lua.import('Module:Features/PlayerSetup/Types')

---@param ref string?
---@param isInsideSource boolean
---@return Renderable
local function makeReferenceSource(ref, isInsideSource)
	if isInsideSource then
		return Html.Abbr{
			children = Types.INSIDE_SOURCE_LABEL,
			title = Types.INSIDE_SOURCE_TOOLTIP,
		}
	end
	return ref or '?'
end

---@param ref string?
---@param isInsideSource boolean
---@param formattedDate string?
---@return VNode
local function makeReferenceDisplay(ref, isInsideSource, formattedDate)
	return Dialog{
		trigger = IconFa{
			iconName = 'reference',
			size = 'xs',
		},
		title = 'Reference',
		children = Html.Div{
			children = WidgetUtil.collect(
				makeReferenceSource(ref, isInsideSource),
				formattedDate and Html.Br{} or nil,
				formattedDate and Html.I{
					children = 'Last updated on ' .. formattedDate,
				} or nil
			),
		},
	}
end

---@param warning string?
---@return VNode?
local function makeWarningDisplay(warning)
	if Logic.isEmpty(warning) then
		return nil
	end
	return Html.Span{
		classes = {'cinnabar-text'},
		children = Html.I{children = warning},
	}
end

---@param props TrackmaniaPlayerSetupTableProps
---@return VNode
local function makeFooterDisplay(props)
	local dateText = props.formattedDate and Html.I{
		css = {opacity = '0.75'},
		children = 'Last updated on ' .. props.formattedDate,
	} or nil

	local warningDisplay = makeWarningDisplay(props.warning)

	local referenceDialog = Logic.isNotEmpty(props.ref)
		and makeReferenceDisplay(props.ref, props.isInsideSource, props.formattedDate)
		or nil

	return Html.Div{
		css = {
			display = 'inline-flex',
			['align-items'] = 'center',
			['justify-content'] = 'center',
			gap = '6px',
			['font-size'] = '80%',
			['font-weight'] = 'normal',
		},
		children = WidgetUtil.collect(
			dateText,
			warningDisplay,
			referenceDialog
		),
	}
end

---@param props TrackmaniaPlayerSetupTableProps
---@return VNode?
local function PlayerSetupTable(props)
	local columns = props.columns
	if Logic.isEmpty(columns) then
		return nil
	end

	return TableWidgets.Table{
		striped = false,
		title = Types.TITLE,
		columns = Array.map(columns, function()
			return {align = 'center'}
		end),
		children = {
			TableWidgets.TableHeader{
				children = TableWidgets.Row{
					children = Array.map(columns, function(column)
						return TableWidgets.CellHeader{children = column.title}
					end),
				},
			},
			TableWidgets.TableBody{
				children = TableWidgets.Row{
					children = Array.map(columns, function(column)
						return TableWidgets.Cell{children = column.value}
					end),
				},
			},
		},
		footer = makeFooterDisplay(props),
	}
end

return Component.component(PlayerSetupTable)
