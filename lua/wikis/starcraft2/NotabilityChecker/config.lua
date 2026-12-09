---
-- @Liquipedia
-- page=Module:NotabilityChecker/config
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local PLACEMENT_FACTORS = {
	{maxPlacement = 1, factor = 4},
	{maxPlacement = 2, factor = 3},
	{maxPlacement = 4, factor = 2},
	{maxPlacement = 8, factor = 1.5},
	{maxPlacement = 16, factor = 1},
	{maxPlacement = 32, factor = 0.5},
	{maxPlacement = 64, factor = 0.25},
}

-- Qualifier and Charity are left out so they score 0
local TIER_TYPES = {
	'general', 'monthly', 'weekly', 'biweekly', 'daily', 'showmatch',
	'2v2', '3v3', '4v4', '1v2', 'archon', 'ffa',
}

---@param tierFactor number
---@return NotabilityCheckerTierConfig
local function tier(tierFactor)
	local ranges = {}
	for _, placementFactor in ipairs(PLACEMENT_FACTORS) do
		table.insert(ranges, {maxPlacement = placementFactor.maxPlacement, points = placementFactor.factor * tierFactor})
	end

	local points = {}
	for _, tierType in ipairs(TIER_TYPES) do
		points[tierType] = ranges
	end
	return {ignoreDateLoss = true, points = points}
end

---@type NotabilityCheckerConfig
return {
	thresholds = {discussion = 1250, notable = 1250},
	maxCoaches = 0,
	maxAgeInYears = 3,
	modeMultipliers = {award_individual = 0},
	prizeFactor = {base = 0, dollarsPerPoint = 1},
	tiers = {
		[1] = tier(5),
		[2] = tier(3),
		[3] = tier(1.25),
		[4] = tier(1),
	},
}
