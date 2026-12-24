---
-- @Liquipedia
-- page=Module:Widget/TextID
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local String = Lua.import('Module:StringUtils')

local Component = Lua.import('Module:Widget/Component')
local Html = Lua.import('Module:Widget/Html')
local Label = Lua.import('Module:Widget/Basic/Label')
local WidgetUtil = Lua.import('Module:Widget/Util')

local Data = Lua.import('Module:TextID/Data', {loadData = true})

---@class TextIDProps
---@field type string?

---@param props TextIDProps
---@return VNode|string?
local function TextID(props)
	if String.isEmpty(props.type) then return end

	local data = Data[string.lower(mw.text.trim(props.type))]

	if not data then return props.type end

	return Label{
		classes = {data.textClass, data.theme},
		css = {
			['font-size'] = '13.5px',
			['font-weight'] = 'bold',
		},
		children = WidgetUtil.collect(
			data.text,
			data.icon and Html.I{classes = {data.icon}} or nil
		),
	}
end

return Component.component(TextID)
