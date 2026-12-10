---
-- @Liquipedia
-- page=Module:Features/FactionStatistics/Components/MatchupDisplay
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local MathUtil = Lua.import('Module:MathUtil')

local Component = Lua.import('Module:Widget/Component')
local TableWidgets = Lua.import('Module:Widget/Table2/All')

---@param props {w: number, l: number}
---@return Renderable[]
local function MatchupDisplay(props)
	local total = props.w + props.l

	---@return string
	local getPercentage = function()
		if total == 0 then
			return '-'
		end
		local percentage = 100 * props.w / (total)
		return MathUtil.formatPercentage(percentage, 1)
	end

	return {
		TableWidgets.Cell{children = MathUtil.dashIfZero(total)},
		TableWidgets.Cell{children = MathUtil.dashIfZero(props.w)},
		TableWidgets.Cell{children = MathUtil.dashIfZero(props.l)},
		TableWidgets.Cell{children = getPercentage()},
	}
end

return Component.component(MatchupDisplay)
