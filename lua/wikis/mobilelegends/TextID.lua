---
-- @Liquipedia
-- page=Module:TextID
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Arguments = Lua.import('Module:Arguments')
local Logic = Lua.import('Module:StringUtils')

local Html = Lua.import('Module:Widget/Html')
local WidgetUtil = Lua.import('Module:Widget/Util')

local Data = Lua.import('Module:TextID/Data', {loadData = true})

local TextID = {}

---@param frame Frame
---@return VNode|string?
function TextID.template(frame)
	local args = Arguments.getArgs(frame)
	
	return TextID.display(args)
end

---@param args {type: string?}
---@return VNode|string?
function TextID.display(args)
	if Logic.isEmpty(args.type) then return end
	
	local textEntry = string.lower(mw.text.trim(args.type))
	local data = Data[textEntry]
	
	if not data then return args.type end
	
	return Html.Span{
		classes = {'white-text', data.theme},
		css = {
			['border-radius'] = '0.3rem',
			display = 'inline',
			['font-size'] = '13.5px',
			['font-weight'] = 'bold',
			padding = data.theme and '0 10px' or nil,
			['text-align'] = 'center'
		},
		children = WidgetUtil.collect(
			data.text,
			data.icon and Html.I{
				classes = {data.icon}
			} or ''
		)	
	}
end

return TextID
