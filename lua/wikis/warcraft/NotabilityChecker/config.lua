---
-- @Liquipedia
-- page=Module:NotabilityChecker/config
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local PLACEMENT_FACTORS = {
	{maxPlacement = 1, factor = 1},
	{maxPlacement = 2, factor = 0.75},
	{maxPlacement = 4, factor = 0.5},
	{maxPlacement = 8, factor = 0.25},
	{maxPlacement = 16, factor = 0.1},
	{maxPlacement = 32, factor = 0.05},
}

---@param tierFactor number
---@return table<string, NotabilityCheckerPlacementPoints[]>
local function tierPoints(tierFactor)
	---@param tierTypeFactor number
	---@return NotabilityCheckerPlacementPoints[]
	local function scale(tierTypeFactor)
		local ranges = {}
		for _, placementFactor in ipairs(PLACEMENT_FACTORS) do
			table.insert(ranges, {
				maxPlacement = placementFactor.maxPlacement,
				points = placementFactor.factor * tierFactor * tierTypeFactor,
			})
		end
		return ranges
	end

	return {
		general = scale(1),
		monthly = scale(1),
		weekly = scale(1),
		showmatch = scale(0.6),
		qualifier = scale(0.1),
		misc = scale(0.1),
	}
end

---@type NotabilityCheckerConfig
return {
	thresholds = {discussion = 20, notable = 20},
	maxCoaches = 0,
	modeMultipliers = {
		team = 0.7,
		['2v2'] = 0.7,
		['3v3'] = 0.5,
		['4v4'] = 0.5,
	},
	prizeFactor = {base = 0.5, dollarsPerPoint = 25},
	tiers = {
		[1] = {ignoreDateLoss = true, points = tierPoints(20)},
		[2] = {ignoreDateLoss = true, points = tierPoints(8)},
		[3] = {ignoreDateLoss = true, points = tierPoints(1)},
	},
}
