---
-- @Liquipedia
-- page=Module:Features/InfoCard/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Arguments = Lua.import('Module:Arguments')

local Controller = Lua.import('Module:Features/InfoCard/Controller')

---@type InfoCardDataField[]
local DATA_FIELDS = {
	{key = 'health', displayKey = 'Health'},
	{key = 'shield', displayKey = 'Shield'},
	{key = 'damage', displayKey = 'Damage'},
	{key = 'healing', displayKey = 'Healing'},
	{key = 'damageboost', displayKey = 'Damage Boost'},
	{key = 'speedboost', displayKey = 'Speed Boost'},
	{key = 'healthboost', displayKey = 'Health Boost'},
	{key = 'rangeboost', displayKey = 'Range Boost'},
	{key = 'durationboost', displayKey = 'Duration Boost'},
	{key = 'projectilespeedboost', displayKey = 'Projectile Speed Boost'},
	{key = 'movespeed', displayKey = 'Movespeed'},
	{key = 'range', displayKey = 'Range'},
	{key = 'width', displayKey = 'Width'},
	{key = 'spread', displayKey = 'Spread'},
	{key = 'reload', displayKey = 'Reload Speed'},
	{key = 'projectiles', displayKey = 'Projectiles'},
	{key = 'projectilespeed', displayKey = 'Projectile Speed'},
	{key = 'charge', displayKey = 'Super Charge'},
	{key = 'hcharge', displayKey = 'Hypercharge Charge'},
	{key = 'multiplier', displayKey = 'Hypercharge Multiplier'},
	{key = 'duration', displayKey = 'Duration'},
	{key = 'quantity', displayKey = 'Quantity'},
	{key = 'delay', displayKey = 'Delay'},
	{key = 'cooldown', displayKey = 'Cooldown'},
}

return {
	run = function(frame) return Controller.run({
		dataFields = DATA_FIELDS,
		dataFieldBreaksLine = true,
	}, Arguments.getArgs(frame)) end,
}
