---
-- @Liquipedia
-- page=Module:NotabilityChecker/config
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local TIER_1_POINTS = {
	{maxPlacement = 16, points = 100},
	{points = 8},
}

local TIER_2_POINTS = {
	{maxPlacement = 8, points = 80},
	{maxPlacement = 16, points = 8},
	{points = 4},
}

local TIER_3_POINTS = {
	{maxPlacement = 3, points = 40},
	{maxPlacement = 8, points = 8},
	{points = 4},
}

local TIER_4_POINTS = {
	{maxPlacement = 3, points = 12},
	{maxPlacement = 7, points = 4},
	{maxPlacement = 16, points = 2},
	{points = 1},
}

---@type NotabilityCheckerConfig
return {
	thresholds = {discussion = 80, notable = 100},
	maxCoaches = 2,
	tiers = {
		[1] = {
			ignoreDateLoss = true,
			points = {
				general = TIER_1_POINTS,
				monthly = TIER_1_POINTS,
				campaign = TIER_1_POINTS,
			},
		},
		[2] = {
			ignoreDateLoss = true,
			points = {
				general = TIER_2_POINTS,
				monthly = TIER_2_POINTS,
				campaign = TIER_2_POINTS,
			},
		},
		[3] = {
			ignoreDateLoss = true,
			points = {
				general = TIER_3_POINTS,
				monthly = TIER_3_POINTS,
				campaign = TIER_3_POINTS,
			},
		},
		[4] = {
			ignoreDateLoss = true,
			points = {
				general = TIER_4_POINTS,
				monthly = TIER_4_POINTS,
				campaign = TIER_4_POINTS,
			},
		},
	},
	talent = {
		-- Observers, producers and operators need 80 points, mappers and organizers 120
		thresholds = {discussion = 60, notable = 60},
		points = {
			[1] = {offline = 30, online = 20},
			[2] = {offline = 15, online = 10},
			[3] = {offline = 5, online = 3},
			[4] = {offline = 1, online = 1},
			[5] = {offline = 1, online = 1},
		},
		tierTypeMultipliers = {campaign = 0, qualifier = 0, monthly = 0, weekly = 0, showmatch = 0},
		positionMultipliers = {observer = 0.75, producer = 0.75, operator = 0.75, mapper = 0.5, organizer = 0.5},
	},
}
