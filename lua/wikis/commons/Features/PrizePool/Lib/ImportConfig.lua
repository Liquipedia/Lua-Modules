---
-- @Liquipedia
-- page=Module:Features/PrizePool/Lib/ImportConfig
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Logic = Lua.import('Module:Logic')
local MathUtil = Lua.import('Module:MathUtil')
local Table = Lua.import('Module:Table')

local GROUPSCORE_DELIMITER = '/'
local DEFAULT_ELIMINATION_STATUS = 'down'

local ImportConfig = {}

--- How many places to import, extended to the entered slots with `|placementsExtendImportLimit=`.
---@param importLimitInput string|integer?
---@param placements {placeEnd: integer?}[]
---@param placementsExtendImportLimit string|boolean?
---@return integer?
function ImportConfig.importLimit(importLimitInput, placements, placementsExtendImportLimit)
	local importLimit = MathUtil.toInteger(importLimitInput)

	if not importLimit then
		return
	end

	if not Logic.readBool(placementsExtendImportLimit) then
		return importLimit
	end

	-- if the number of entered entries is higher use that instead
	return math.max(placements[#placements].placeEnd or 0, importLimit)
end

--- The import settings of the arguments; the match groups to import from are not included.
---@param args table
---@param placements {placeEnd: integer?}[]
---@return PrizePoolImportConfig
function ImportConfig.read(args, placements)
	---@generic V
	---@param name string
	---@param parse fun(val: string): V
	---@return table<integer, V>
	local function stageSetting(name, parse)
		return Table.mapArguments(
			args,
			function(key) return tonumber(string.match(key, '^stage(%d+)' .. name ..'$')) end,
			function(key) return parse(args[key]) end,
			true
		)
	end

	return {
		ignoreNonScoreEliminations = Logic.readBool(args.ignoreNonScoreEliminations),
		importLimit = ImportConfig.importLimit(args.importLimit, placements, args.placementsExtendImportLimit),
		placementsToSkip = MathUtil.toInteger(args.placementsToSkip),
		groupElimStatuses = Array.parseCommaSeparatedString(args.groupElimStatuses or DEFAULT_ELIMINATION_STATUS),
		groupScoreDelimiter = args.groupScoreDelimiter or GROUPSCORE_DELIMITER,
		allGroupsUseWdl = Logic.readBool(args.allGroupsUseWdl),
		stageImportLimits = stageSetting('importLimit', MathUtil.toInteger),
		stagePlacementsToSkip = stageSetting('placementsToSkip', MathUtil.toInteger),
		stageImportWinners = stageSetting('importWinners', Logic.readBoolOrNil),
		stageGroupElimStatuses = stageSetting('groupElimStatuses', Array.parseCommaSeparatedString),
		shiftPlacementsBy = MathUtil.toInteger(args.shiftPlacementsBy) or 0,
	}
end

--- The options of one stage; winners are only imported from the last stage unless set per stage.
---@param config PrizePoolImportConfig
---@param stageIndex integer
---@param isLastStage boolean
---@return PrizePoolImportStageConfig
function ImportConfig.stageOptions(config, stageIndex, isLastStage)
	return {
		importWinners = config.stageImportWinners[stageIndex] or
			(config.stageImportWinners[stageIndex] == nil and isLastStage),
		groupElimStatuses = config.stageGroupElimStatuses[stageIndex] or config.groupElimStatuses,
		importLimit = config.stageImportLimits[stageIndex] or 0,
		placementsToSkip = config.stagePlacementsToSkip[stageIndex],
	}
end

return ImportConfig
