---
-- @Liquipedia
-- page=Module:PrizePool/Award/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

--[[
DEPRECATED

USE `Module:Features/PrizePool/Custom` INSTEAD
]]

local Lua = require('Module:Lua')

local Custom = Lua.import('Module:Features/PrizePool/Custom')

return {run = Custom.runAward}
