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
---@field display fun(): Renderable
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

--- What a wiki can customize. Every field is optional; the views are read-only.
---@class PrizePoolCustomConfig
---@field adjustArgs fun(args: table)? changes the template arguments before they are read
---@field configDefaults table<string, any>? defaults for config options; template arguments still win
---@field adjustConfig fun(options: table)? changes the read config options; has the last word
---@field specialStatuses table<string, PrizePoolSpecialStatus>? added to (or replacing) the built-in statuses
---@field adjustLpdbData fun(record: table, slot: PrizePoolSlotView, opponent: PrizePoolOpponentView,
---	prizePool: PrizePoolView)? changes a placement record in place before it is stored
---@field afterBuild fun(prizePool: PrizePoolView)? runs once the prize pool is built and stored

---@class PrizePoolView
---@field args table
---@field options table
---@field prizes BasePrizePoolPrize[]
---@field opponentType OpponentType
---@field slots PrizePoolSlotView[]

---@class PrizePoolSlotView
---@field args table
---@field placeStart integer? not set for awards
---@field placeEnd integer? not set for awards
---@field award string? only set for awards
---@field specialStatus string? the active special status, for example 'DQ'
---@field opponents PrizePoolOpponentView[]

---@class PrizePoolOpponentView
---@field opponentData standardOpponent
---@field additionalData table
---@field date osdate|osdateparam|string?
---@field reward fun(prizeId: string): any the opponent's reward for a prize, falling back to the slot's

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
