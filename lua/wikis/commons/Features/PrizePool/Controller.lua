---
-- @Liquipedia
-- page=Module:Features/PrizePool/Controller
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Arguments = Lua.import('Module:Arguments')
local Table = Lua.import('Module:Table')

local AwardPrizePool = Lua.import('Module:PrizePool/Award')
local PrizePool = Lua.import('Module:PrizePool')

local IS_AWARD = true

-- Award pools hide the prize summary and sync players unless the wiki or the template says otherwise.
local AWARD_CONFIG_DEFAULTS = {
	prizeSummary = false,
	syncPlayers = true,
}

--- Runs a prize pool: reads the input and config, builds the slots (importing from brackets and
--- groups), calculates the prizes, stores the placements and renders the table.
local Controller = {}

---@param frame Frame
---@param customConfig PrizePoolCustomConfig?
---@return VNode
function Controller.run(frame, customConfig)
	return PrizePool(Arguments.getArgs(frame), customConfig):create():build()
end

---@param frame Frame
---@param customConfig PrizePoolCustomConfig?
---@return VNode
function Controller.runAward(frame, customConfig)
	customConfig = customConfig or {}
	local config = Table.merge(customConfig, {
		configDefaults = Table.merge(AWARD_CONFIG_DEFAULTS, customConfig.configDefaults or {}),
	})
	return AwardPrizePool(Arguments.getArgs(frame), config):create():build(IS_AWARD)
end

return Controller
