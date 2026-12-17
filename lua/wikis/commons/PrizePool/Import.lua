---
-- @Liquipedia
-- page=Module:PrizePool/Import
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Class = Lua.import('Module:Class')
local DateExt = Lua.import('Module:Date/Ext')
local Logic = Lua.import('Module:Logic')
local Opponent = Lua.import('Module:Opponent/Custom')
local String = Lua.import('Module:StringUtils')
local Table = Lua.import('Module:Table')
local TournamentStructure = Lua.import('Module:TournamentStructure')

local MatchGroupUtil = Lua.import('Module:MatchGroup/Util/Custom')
local Placement = Lua.import('Module:PrizePool/Placement')

local FetchLastMatches = Lua.import('Module:Features/PrizePool/Api/FetchLastMatches')
local FetchStages = Lua.import('Module:Features/PrizePool/Api/FetchStages')
local ImportConfig = Lua.import('Module:Features/PrizePool/Lib/ImportConfig')
local ImportPlacements = Lua.import('Module:Features/PrizePool/Lib/ImportPlacements')
local Stages = Lua.import('Module:Features/PrizePool/Lib/Stages')

local AUTOMATION_START_DATE = '2023-01-01'

---@class PrizePoolImport
---@operator call(PrizePool): PrizePoolImport
---@field parent PrizePool
---@field config PrizePoolImportConfig
local Import = Class.new(function(self, ...) self:init(...) end)

---@param parent PrizePool
---@return PrizePoolPlacement[]
function Import.run(parent)
	local import = Import(parent)

	if import.config.importLimit == 0 or not import.config.matchGroupsSpec then
		return parent.placements
	end

	return import:_importPlacements(parent.placements)
end

---@param parent PrizePool
---@return self
function Import:init(parent)
	self.parent = parent
	self.lastVsGroupCache = {}
	self.config = Import._getConfig(parent.args, parent.placements)
	return self
end

---@param args table
---@param placements PrizePoolPlacement[]
---@return PrizePoolImportConfig|{}
function Import._getConfig(args, placements)
	if String.isEmpty(args.matchGroupId1) and String.isEmpty(args.tournament1)
		and String.isEmpty(args.matchGroupId) and String.isEmpty(args.tournament)
		and not Import._enableImport(args.import) then

		return {}
	end

	local config = ImportConfig.read(args, placements)
	config.matchGroupsSpec = TournamentStructure.readMatchGroupsSpec(args) or TournamentStructure.currentPageSpec()
	return config
end

---@param importInput boolean?
---@return boolean
function Import._enableImport(importInput)
	local date = DateExt.getContextualDateOrNow()
	return Logic.nilOr(
		Logic.readBoolOrNil(importInput),
		date >= AUTOMATION_START_DATE
	)
end

--- The group tables and brackets of the spec, grouped by tournament stage.
---@param spec MatchGroupsSpec
---@return table
function Import._fetchStages(spec)
	local standingsTables = Array.filter(FetchStages.standingsTables(spec), Table.isNotEmpty)
	local groupTables = Array.map(standingsTables, function(standingsTable)
		return Stages.groupTable(standingsTable, FetchStages.standingsEntries(standingsTable))
	end)
	local brackets = Stages.brackets(FetchStages.bracketMatches(spec))
	return Stages.groupByStage(groupTables, brackets, spec)
end

-- fills in placements and opponents using data fetched from LPDB
---@param inputPlacements PrizePoolPlacement[]
---@return PrizePoolPlacement[]
function Import:_importPlacements(inputPlacements)
	local stages = Import._fetchStages(self.config.matchGroupsSpec)

	local placementEntries = Array.flatten(Array.map(Array.reverse(stages), function(stage, reverseStageIndex)
		local stageIndex = #stages + 1 - reverseStageIndex
		return self:_computeStagePlacementEntries(
			stage,
			ImportConfig.stageOptions(self.config, stageIndex, reverseStageIndex == 1)
		)
	end))

	placementEntries = ImportPlacements.limit(placementEntries, self.config.placementsToSkip, self.config.importLimit)

	return self:_mergePlacements(placementEntries, inputPlacements)
end

-- Compute placements and their entries of all brackets or all group tables in a
-- tournament stage. The placements are ordered from high placement to low.
---@param stage table
---@param options PrizePoolImportStageConfig
---@return table[][]
function Import:_computeStagePlacementEntries(stage, options)
	return ImportPlacements.mergeStage(Array.map(stage, function(matchGroup)
		if Stages.isGroupTable(matchGroup) then
			return ImportPlacements.fromGroupTable(matchGroup, options, self.config.allGroupsUseWdl)
		end
		return ImportPlacements.fromBracket(
			MatchGroupUtil.makeBracketFromRecords(matchGroup),
			options,
			self.config.ignoreNonScoreEliminations
		)
	end), options)
end

---@param lpdbEntries table[]
---@param placements PrizePoolPlacement[]
---@return PrizePoolPlacement[]
function Import:_mergePlacements(lpdbEntries, placements)
	Array.forEach(Array.range(1, self.config.shiftPlacementsBy), function(placementIndex)
		placements[placementIndex] = placements[placementIndex] or self:_emptyPlacement(placements[placementIndex - 1], 1)
	end)

	Array.forEach(lpdbEntries, function(lpdbPlacement, placementIndex)
		local shiftedPlacementIndex = placementIndex + self.config.shiftPlacementsBy
		placements[shiftedPlacementIndex] = self:_mergePlacement(
			lpdbPlacement,
			placements[shiftedPlacementIndex] or self:_emptyPlacement(placements[shiftedPlacementIndex - 1], #lpdbPlacement)
		)
	end)

	return placements
end

function Import:_emptyPlacement(priorPlacement, placementSize)
	priorPlacement = priorPlacement or {}
	local placeStart = (priorPlacement.placeEnd or 0) + 1
	local placeEnd = (priorPlacement.placeEnd or 0) + placementSize

	return Placement(
		{placeStart = placeStart, placeEnd = placeEnd, count = placementSize},
		self.parent
	):create(priorPlacement.placeEnd or 0)
end

---@param lpdbEntries table
---@param placement PrizePoolPlacement
---@return PrizePoolPlacement
function Import:_mergePlacement(lpdbEntries, placement)
	for opponentIndex, opponent in ipairs(lpdbEntries) do
		placement.opponents[opponentIndex] = Import._removeDefaultDate(self:_mergeEntry(
			opponent,
			Table.mergeInto(placement:parseOpponents{{}}[1], placement.opponents[opponentIndex]),
			placement
		))
	end

	assert(
		#placement.opponents <= placement.count,
		'Import: Too many opponents returned from query for placement range '
			.. placement:_lpdbValue()
	)

	return placement
end

---@param lpdbEntry table
---@param entry BasePlacementOpponent
---@param placement PrizePoolPlacement
---@return BasePlacementOpponent
function Import:_mergeEntry(lpdbEntry, entry, placement)
	if
		not Opponent.isTbd(entry.opponentData) -- valid manual input
		or Table.isEmpty(lpdbEntry.opponent) -- irrelevant lpdbEntry
		or Opponent.isTbd(lpdbEntry.opponent)
	then
		return entry
	end

	entry.opponentData = ImportPlacements.removeTbdIdentifiers(entry.opponentData)

	lpdbEntry = self:_entryToOpponent(lpdbEntry, placement)

	entry.date = lpdbEntry.date or entry.date

	return Table.deepMergeInto(lpdbEntry, entry)
end

---@param lpdbEntry table
---@param placement PrizePoolPlacement
---@return BasePlacementOpponent
function Import:_entryToOpponent(lpdbEntry, placement)
	local additionalData = {}
	if lpdbEntry.needsLastVs then
		additionalData = self:_groupLastVsAdditionalData(lpdbEntry)
	end

	local score = additionalData.score or ImportPlacements.score(lpdbEntry.opponent)
	local vsScore = additionalData.vsScore or ImportPlacements.score(lpdbEntry.vsOpponent)
	local lastVsScore
	if score or vsScore then
		lastVsScore = (score or '') .. '-' .. (vsScore or '')
	end

	local lastVs = ImportPlacements.markParsed(
		additionalData.lastVs or ImportPlacements.removeTbdIdentifiers(lpdbEntry.vsOpponent)
	)

	return placement:parseOpponents{{
		ImportPlacements.markParsed(ImportPlacements.removeTbdIdentifiers(lpdbEntry.opponent)),
		wdl = (not lpdbEntry.needsLastVs)
			and ImportPlacements.formatGroupScore(lpdbEntry, self.config.groupScoreDelimiter)
			or nil,
		lastvs = Table.isNotEmpty(lastVs) and {lastVs} or nil,
		lastvsscore = lastVsScore,
		lastvsmatchid = lpdbEntry.matchId or additionalData.matchId,
		date = additionalData.date or lpdbEntry.date,
	}}[1]
end

---@param lpdbEntry table
---@return {date: string?, lastVs: standardOpponent?, score:string|number?, vsScore:string|number?, matchId: string?}
function Import:_groupLastVsAdditionalData(lpdbEntry)
	local opponentName = Opponent.toName(lpdbEntry.opponent)
	local conditions = FetchLastMatches.conditions(lpdbEntry.matches)

	if conditions ~= self.lastVsGroupCache.conditions then
		self.lastVsGroupCache.conditions = conditions
		self.lastVsGroupCache.data = ImportPlacements.lastMatchByOpponent(FetchLastMatches.fetch(conditions))
	end

	local matchData = self.lastVsGroupCache.data[opponentName]

	if not matchData then
		return {}
	end

	return Import._makeAdditionalDataFromMatch(opponentName, matchData)
end

---@param opponentName string
---@param match match2
---@return {date: string?, lastVs: standardOpponent?, score:string|number?, vsScore:string|number?, matchId: string?}
function Import._makeAdditionalDataFromMatch(opponentName, match)
	-- catch unfinished or invalid match
	local winner = tonumber(match.winner)
	if not winner or winner < 1 or #match.match2opponents ~= 2 then
		return {}
	end

	local score, vsScore, lastVs
	for opponentIndex, opponentRecord in pairs(match.match2opponents) do
		local opponent = MatchGroupUtil.opponentFromRecord(match, opponentRecord, opponentIndex)
		if opponent.name == opponentName then
			score = ImportPlacements.score(opponent)
		else
			vsScore = ImportPlacements.score(opponent)
			lastVs = opponent
		end
	end

	return {
		date = match.date,
		lastVs = lastVs,
		score = score,
		vsScore = vsScore,
		matchId = match.match2id,
	}
end

---@param entry BasePlacementOpponent
---@return BasePlacementOpponent
function Import._removeDefaultDate(entry)
	local date = DateExt.nilIfDefaultTimestamp(entry.date) or DateExt.getContextualDate()
	---as input was not integer can not get integer back
	---@cast date -integer
	entry.date = date

	return entry
end

return Import
