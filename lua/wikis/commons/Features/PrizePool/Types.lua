---
-- @Liquipedia
-- page=Module:Features/PrizePool/Types
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Types = {}

---@class BasePrizePoolPrize
---@field id string
---@field type string
---@field index integer
---@field data table

---@class BasePlacementOpponent
---@field opponentData standardOpponent
---@field prizeRewards table
---@field additionalData table?
---@field date osdate|osdateparam|string?

---@class PrizePoolImportConfig
---@field ignoreNonScoreEliminations boolean
---@field importLimit integer
---@field placementsToSkip integer
---@field matchGroupsSpec MatchGroupsSpec
---@field groupElimStatuses string[]
---@field groupScoreDelimiter string
---@field allGroupsUseWdl boolean
---@field stageImportLimits table<integer, integer>
---@field stagePlacementsToSkip table<integer, integer>
---@field stageImportWinners table<integer, boolean>
---@field stageGroupElimStatuses table<integer, string[]>
---@field shiftPlacementsBy integer

---@class PrizePoolImportStageConfig
---@field importWinners boolean
---@field groupElimStatuses string[]
---@field importLimit integer
---@field placementsToSkip integer?

Types.BASE_CURRENCY = 'USD'

--- Suffix of the prize pool variable holding the local currency amount.
Types.LOCAL_CURRENCY_VARIABLE_SUFFIX = 'local'

---@enum PrizePoolPrizeType
Types.PrizeType = {
	BASE_CURRENCY = 'BASE_CURRENCY',
	LOCAL_CURRENCY = 'LOCAL_CURRENCY',
	PLAYER_SHARE = 'PLAYER_SHARE',
	CLUB_SHARE = 'CLUB_SHARE',
	QUALIFIES = 'QUALIFIES',
	POINTS = 'POINTS',
	PERCENTAGE = 'PERCENT',
	FREETEXT = 'FREETEXT',
}

return Types
