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

---@class PrizePoolSpecialStatus
---@field active fun(args: table): boolean
---@field display fun(): string
---@field lpdb string

---@class PrizePoolTableColumn
---@field prize BasePrizePoolPrize
---@field headerDisplay fun(data: table): VNode
---@field rowDisplay fun(headerData: table, value: any): Renderable[]?
---@field align ('left'|'right'|'center')?
---@field mergeDisplayColumns boolean?
---@field toggleIndex integer? currency toggle area of the column, if the table has a currency switch

---@class PrizePoolTableOpponent
---@field opponentData standardOpponent
---@field rewards table<string, any> reward per prize id

---@class PrizePoolTablePlacement
---@field placeCell VNode
---@field statusName string? active special status of the slot
---@field placeStart integer?
---@field opponents PrizePoolTableOpponent[]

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
