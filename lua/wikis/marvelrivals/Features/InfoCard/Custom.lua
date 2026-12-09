---
-- @Liquipedia
-- page=Module:Features/InfoCard/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Arguments = Lua.import('Module:Arguments')
local Logic = Lua.import('Module:Logic')

local Html = Lua.import('Module:Widget/Html')
local Image = Lua.import('Module:Widget/Image/Icon/Image')
local WidgetUtil = Lua.import('Module:Widget/Util')

local Controller = Lua.import('Module:Features/InfoCard/Controller')

local HOTKEY_TO_FILE = {
	['left click'] = Image{
		imageLight = 'Marvel Rivals Left Mouse Button icon.png',
		size = '18px',
		alt = 'Left Click'
	},
	['right click'] = Image{
		imageLight = 'Marvel Rivals Right Mouse Button icon.png',
		size = '18px',
		alt = 'Right Click'
	},
}
HOTKEY_TO_FILE.lmb = HOTKEY_TO_FILE['left click']
HOTKEY_TO_FILE.rmb = HOTKEY_TO_FILE['right click']

---@type InfoCardDataField[]
local DATA_FIELDS = {
	{
		key = 'type',
		displayKey = 'Type:',
	},
	{
		key = 'affects',
		displayKey = 'Affects:',
	},
}

local CustomInfoCard = {}

---@param frame Frame
---@return VNode
function CustomInfoCard.run(frame)
	local arguments = Arguments.getArgs(frame)

	-- todo: remove after rollout annd bot run
	arguments.type = arguments.type or arguments.ability

	return Controller.run({
		dataFields = DATA_FIELDS,
		dataFieldsInDescription = true,
		headerClasses = function(args)
			if (args.type or ''):lower() == 'ultimate' then
				return {'infocard-ultimate-type'}
			end
			return {'wiki-backgroundcolor-light'}
		end,
		iconsRow = function(args)
			if Logic.isEmpty(args.hotkey) and Logic.isEmpty(args.cooldown) then
				return
			end
			return {
				Html.Hr{},
				Html.Div{
					css = {
						display = 'felx',
						['align-items'] = 'center',
						gap = '0.625rem',
						['font-size'] = '0.92em',
						padding = '0.25rem 0.75rem',
					},
					children = WidgetUtil.collect(
						Logic.isNotEmpty(args.hotkey) and Html.Span{
							css = {
								display = 'inline-flex',
								['align-items'] = 'center',
								flex = 'none',
							},
							children = CustomInfoCard._makeKey(args.hotkey),
						} or nil,
						Logic.isNotEmpty(args.cooldown) and Html.Span{
							classes = {'infocard-cooldown'},
							attributes = {
								title = 'Cooldown: ' .. args.cooldown,
							},
							children = {
								Image{
									imageLight = 'Cooldown Clock.png',
									verticalAlignment = 'text-top'
								},
								'&nbsp;',
								args.cooldown,
							},
						} or nil
					)
				},
			}
		end,
	}, arguments)
end

function CustomInfoCard._makeKey(hotkey)
	return Html.Span{
		classes = {'gray-bg', 'infocard-key'},
		children = HOTKEY_TO_FILE[hotkey:lower()] or hotkey,
	}
end

return CustomInfoCard
