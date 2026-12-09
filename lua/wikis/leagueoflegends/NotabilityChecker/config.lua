---
-- @Liquipedia
-- page=Module:NotabilityChecker/config
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

---@type NotabilityCheckerConfig
return {
	thresholds = {discussion = 60, notable = 100},
	maxCoaches = 5,
	tiers = {
		[1] = {
			ignoreDateLoss = true,
			points = {
				general = {
					{maxPlacement = 4, points = 400},
				},
				monthly = {
					{maxPlacement = 4, points = 50},
				},
				weekly = {
					{maxPlacement = 4, points = 25},
				},
			},
		},
		[2] = {
			points = {
				general = {
					{maxPlacement = 4, points = 100},
					{maxPlacement = 16, points = 50},
				},
			},
		},
		[3] = {
			points = {
				general = {
					{maxPlacement = 4, points = 30},
					{maxPlacement = 16, points = 15},
				},
			},
		},
		[4] = {
			points = {
				general = {
					{maxPlacement = 4, points = 10},
					{maxPlacement = 16, points = 5},
				},
			},
		},
		[5] = {
			points = {
				general = {
					{maxPlacement = 4, points = 2},
					{maxPlacement = 16, points = 1},
				},
			},
		},
	},
	talent = {
		-- North America needs 100 points instead of 60; online counts as remote work
		thresholds = {discussion = 60, notable = 60},
		points = {
			[1] = {offline = 200, online = 100},
			[2] = {offline = 50, online = 25},
			[3] = {offline = 15, online = 8},
			[4] = {offline = 5, online = 3},
			[5] = {offline = 2, online = 1},
		},
		tierTypeMultipliers = {weekly = 0.1, monthly = 0.4, qualifier = 0.25, showmatch = 0},
		regionMultipliers = {['north america'] = 0.6},
	},
}
