---
-- @Liquipedia
-- page=Module:Widget/Match/Ticker/RevealButton
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Component = Lua.import('Module:Widget/Component')
local Html = Lua.import('Module:Widget/Html')
local Icon = Lua.import('Module:Widget/Image/Icon/Fontawesome')

local DEFAULT_TITLE = 'Show result'

---@class MatchTickerRevealButtonProps
---@field label string? text shown next to the icon; without it, the button only shows the icon

---Covers the result of a match ticker card while scores are hidden, and reveals it when clicked.
---See the "Hide scores" switch of the filterable ticker container and MatchTicker.js.
---@param props MatchTickerRevealButtonProps
---@return VNode
local function MatchTickerRevealButton(props)
	local label = props.label
	return Html.Div{
		classes = {'match-ticker-card__reveal'},
		-- MW Parser does not allow the <button> tag, so we use a <div>
		attributes = {
			role = 'button',
			tabindex = '0',
			title = label == nil and DEFAULT_TITLE or nil,
			['aria-label'] = label == nil and DEFAULT_TITLE or nil,
		},
		children = {
			Icon{iconName = 'show', screenReaderHidden = true},
			label,
		},
	}
end

return Component.component(MatchTickerRevealButton)
