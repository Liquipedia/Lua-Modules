---
-- @Liquipedia
-- page=Module:NotabilityChecker/config
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

---@type NotabilityCheckerConfig
return {
	thresholds = {discussion = 9, notable = 10},
	maxCoaches = 2,
	tiers = {
		[1] = {
			ignoreDateLoss = true,
			points = {
				general = {
					{maxPlacement = 64, points = 10},
				},
			},
		},
		[2] = {
			ignoreDateLoss = true,
			points = {
				general = {
					{maxPlacement = 4, points = 10},
					{maxPlacement = 8, points = 5},
					{maxPlacement = 16, points = 2},
					{maxPlacement = 32, points = 1},
				},
			},
		},
		[3] = {
			ignoreDateLoss = true,
			points = {
				general = {
					{maxPlacement = 4, points = 5},
					{maxPlacement = 8, points = 2},
					{maxPlacement = 16, points = 1},
				},
			},
		},
		[4] = {
			ignoreDateLoss = true,
			points = {
				general = {
					{maxPlacement = 2, points = 2},
					{maxPlacement = 4, points = 1},
				},
			},
		},
	},
	talent = {
		thresholds = {discussion = 60, notable = 60},
		points = {
			[1] = {offline = 30},
			[2] = {offline = 15, online = 10},
			[3] = {offline = 5, online = 4},
			[4] = {offline = 3, online = 2},
			[5] = {offline = 1},
			[-1] = {offline = 1},
		},
		tierTypeMultipliers = {qualifier = 0.25, showmatch = 0.25},
		publisherTierMultipliers = {sponsored = 2},
	},
}
