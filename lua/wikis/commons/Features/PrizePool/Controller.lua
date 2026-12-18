---
-- @Liquipedia
-- page=Module:Features/PrizePool/Controller
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Arguments = Lua.import('Module:Arguments')

local AwardPrizePool = Lua.import('Module:PrizePool/Award')
local PrizePool = Lua.import('Module:PrizePool')

local IS_AWARD = true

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
	return AwardPrizePool(Arguments.getArgs(frame), customConfig):create():build(IS_AWARD)
end

return Controller
