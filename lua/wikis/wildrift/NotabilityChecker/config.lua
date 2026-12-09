---
-- @Liquipedia
-- page=Module:NotabilityChecker/config
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local WIN_ONLY = {
	{maxPlacement = 1, points = 1},
}

---@type NotabilityCheckerConfig
return {
	thresholds = {discussion = 10, notable = 10},
	maxCoaches = 2,
	tiers = {
		[1] = {
			ignoreDateLoss = true,
			points = {
				general = 10,
				monthly = WIN_ONLY,
				weekly = WIN_ONLY,
			},
		},
		[2] = {
			ignoreDateLoss = true,
			points = {
				general = {
					{maxPlacement = 4, points = 10},
					{maxPlacement = 8, points = 5},
				},
				monthly = WIN_ONLY,
				weekly = WIN_ONLY,
			},
		},
		[3] = {
			ignoreDateLoss = true,
			points = {
				general = {
					{maxPlacement = 4, points = 5},
					{maxPlacement = 8, points = 2},
				},
				monthly = WIN_ONLY,
				weekly = WIN_ONLY,
			},
		},
		[4] = {
			ignoreDateLoss = true,
			points = {
				general = {
					{maxPlacement = 2, points = 2},
				},
				monthly = WIN_ONLY,
				weekly = WIN_ONLY,
			},
		},
		[5] = {
			ignoreDateLoss = true,
			points = {
				monthly = WIN_ONLY,
				weekly = WIN_ONLY,
			},
		},
	},
	talent = {
		thresholds = {discussion = 15, notable = 15},
		points = {
			[1] = {offline = 20, online = 15},
			[2] = {offline = 10, online = 7},
			[3] = {offline = 5, online = 4},
			[4] = {offline = 3, online = 2},
			[5] = {offline = 1, online = 1},
			[-1] = {offline = 1, online = 1},
		},
		languageMultipliers = {default = 0.5, en = 1},
	},
}
