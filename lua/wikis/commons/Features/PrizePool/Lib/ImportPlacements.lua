---
-- @Liquipedia
-- page=Module:Features/PrizePool/Lib/ImportPlacements
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Logic = Lua.import('Module:Logic')
local MathUtil = Lua.import('Module:MathUtil')
local Opponent = Lua.import('Module:Opponent/Custom')
local String = Lua.import('Module:StringUtils')
local Table = Lua.import('Module:Table')

local MatchGroupCoordinates = Lua.import('Module:MatchGroup/Coordinates')

local SCORE_STATUS = 'S'
local THIRD_PLACE_MATCH_ID = 'RxMTP'
local GSL_GROUP_OPPONENT_NUMBER = 4
local SWISS_GROUP_TYPE = 'swiss'
local FFA_GROUP_TYPE = 'ffa'
local GSL_STYLE_SCORES = {
	{w = 2, d = 0, l = 0},
	{w = 2, d = 0, l = 1},
	{w = 1, d = 0, l = 2},
	{w = 0, d = 0, l = 2},
}
local BYE_OPPONENT_NAME = 'bye'

--- Computes imported placements from the brackets and group tables of a tournament. Each placement is a list
--- of entries, one per opponent, ordered from high placement to low.
local ImportPlacements = {}

--- Whether a group's opponents show their last match instead of the group score:
--- swiss groups and GSL style groups do, unless all groups use the group score.
---@param standingRecords table[]
---@param allGroupsUseWdl boolean
---@return boolean
function ImportPlacements.needsLastVs(standingRecords, allGroupsUseWdl)
	if allGroupsUseWdl then
		return false
	elseif (standingRecords[1] or {}).type == SWISS_GROUP_TYPE then
		return true
	elseif #standingRecords ~= GSL_GROUP_OPPONENT_NUMBER then
		return false
	end

	for _, record in pairs(standingRecords) do
		local placement = record.placement
		if not placement or not GSL_STYLE_SCORES[placement] or
			not Table.deepEquals(GSL_STYLE_SCORES[placement], record.scoreboard.match) then
			return false
		end
	end

	return true
end

--- Placements of a group table. Sets the place range of finished records that have none.
---@param standingRecords table[]
---@param options PrizePoolImportStageConfig
---@param allGroupsUseWdl boolean
---@return table[][]
function ImportPlacements.fromGroupTable(standingRecords, options, allGroupsUseWdl)
	local needsLastVs = ImportPlacements.needsLastVs(standingRecords, allGroupsUseWdl)
	local placementEntries = {}
	local placementIndexes = {}

	Array.forEach(standingRecords, function (record)
		--- We do not yet support importing FFA groups
		if record.type == FFA_GROUP_TYPE then
			return
		end

		if not options.importWinners and not Table.includes(options.groupElimStatuses, record.currentstatus) then
			return
		end

		local entry = {
			date = record.extradata.enddate,
			hasDraw = record.hasDraw,
			hasOvertime = record.hasOvertime,
		}

		if not record.extradata.placeRange and Logic.readBool(record.extradata.finished) then
			record.extradata.placeRange = {record.placement, record.placement}
		end
		if record.extradata.placeRange and record.extradata.placeRange[1] == record.extradata.placeRange[2] then
			Table.mergeInto(entry, {
				scoreBoard = record.scoreboard,
				opponent = record.opponent,
			})
			if entry.opponent.name then
				entry.opponent.isResolved = true
			end
		end

		entry.needsLastVs = needsLastVs
		entry.matches = record.matches

		if not placementIndexes[record.placement] then
			table.insert(placementEntries, {entry})
			placementIndexes[record.placement] = #placementEntries
		else
			table.insert(placementEntries[placementIndexes[record.placement]], entry)
		end
	end)

	return placementEntries
end

---@param placementEntry table
---@param match MatchGroupUtilMatch
---@return {date: string, matchId: string, opponent: standardOpponent?, vsOpponent: standardOpponent?}
local function entryFromMatch(placementEntry, match)
	local entry = {
		date = match.date,
		matchId = match.matchId,
	}

	if match.winner and 1 <= match.winner and #match.opponents == 2 then
		local entryOpponentIndex = placementEntry.matchPlacement == 1
			and match.winner
			or #match.opponents - match.winner + 1
		local opponent = match.opponents[entryOpponentIndex] --[[@as table]]
		local vsOpponent = match.opponents[#match.opponents - entryOpponentIndex + 1] --[[@as table]]
		opponent.isResolved = true
		vsOpponent.isResolved = true

		Table.mergeInto(entry, {
			opponent = opponent,
			vsOpponent = vsOpponent,
		})
	end

	return entry
end

--- The semifinals match ids of a bracket if their losers play a third place match for their placement.
---@param bracket MatchGroupUtilBracket
---@return table<string, true>
local function preTiebreakMatchIds(bracket)
	local firstBracketData = bracket.bracketDatasById[bracket.rootMatchIds[1]]
	local thirdPlaceMatchId = firstBracketData.thirdPlaceMatchId

	local sfMatchIds = {}
	if thirdPlaceMatchId and bracket.matchesById[thirdPlaceMatchId] then
		for _, lowerMatchId in ipairs(firstBracketData.lowerMatchIds) do
			sfMatchIds[lowerMatchId] = true
		end
	end
	return sfMatchIds
end

--- The first round of each level (section) of a bracket where losers drop to the level below.
--- Empty for single elimination brackets; `-1` for a level that no losers drop from.
---@param bracket MatchGroupUtilBracket
---@return integer[]
local function firstDropdownRounds(bracket)
	local countsByRound = MatchGroupCoordinates.computeRawCounts(bracket)
	local roundIndexes = Array.range(1, #bracket.rounds)

	return Array.mapRange(2, #bracket.sections, function(sectionIndex)
		local firstRoundWithPositiveCount = Array.find(roundIndexes, function(roundIndex)
			return countsByRound[roundIndex][sectionIndex] >= 0 end)

		return firstRoundWithPositiveCount and countsByRound[firstRoundWithPositiveCount][sectionIndex] == 0
			and firstRoundWithPositiveCount or -1
	end)
end

--- Groups the matches of a bracket into placements; `options.importWinners` includes non-eliminated opponents.
---@param bracket MatchGroupUtilBracket
---@param options PrizePoolImportStageConfig
---@return table[][]
local function placementGroups(bracket, options)
	local firstDropdownRoundIndexes = firstDropdownRounds(bracket)
	local tiebreakMatchIds = preTiebreakMatchIds(bracket)

	local function getGroupKeys(matchId)
		local coordinates = bracket.coordinatesByMatchId[matchId]

		-- Winners and losers of grand finals
		if coordinates.semanticDepth == 0 then
			return Array.append({},
				options.importWinners and {1, coordinates.sectionIndex, 1} or nil,
				{1, coordinates.sectionIndex, 2}
			)

		-- Third place match
		elseif String.endsWith(matchId, THIRD_PLACE_MATCH_ID) then
			return {
				{2, coordinates.depth + 0.5, 1},
				{2, coordinates.depth + 0.5, 2},
			}

		-- Semifinals into third place match
		elseif tiebreakMatchIds[matchId] then
			return {}

		else
			local function shouldImportKnockedOutOpponents()
				if bracket.bracketDatasById[matchId].qualLose and not options.importWinners then
					return false
				elseif coordinates.sectionIndex == #bracket.sections then
					-- Always include lowest bracket section
					return true
				elseif not firstDropdownRoundIndexes[coordinates.sectionIndex] then
					-- No dropdown opponents for this level
					return false
				elseif coordinates.roundIndex < firstDropdownRoundIndexes[coordinates.sectionIndex] then
					-- Also include opponents directly knocked out from an upper bracket
					return true
				end
				return false
			end

			local groupKeys = {}
			if coordinates.depth == 0 and options.importWinners then
				-- Winners of root matches
				table.insert(groupKeys, {0, coordinates.sectionIndex, 1})
				-- in case of qualLose also Loser of root match if not lower bracket (lower bracket gets handled below)
				if bracket.bracketDatasById[matchId].qualLose and coordinates.sectionIndex ~= #bracket.sections then
					table.insert(groupKeys, {0, coordinates.sectionIndex, 2})
				end
			end
			if shouldImportKnockedOutOpponents() then
				-- Opponents knocked out from sole section (se) or lower sections (de/te/etc.)
				table.insert(groupKeys, {2, coordinates.depth, 2})
			end

			return groupKeys
		end
	end

	local placementEntries = {}
	for matchId in MatchGroupCoordinates.dfs(bracket) do
		for _, groupKey in ipairs(getGroupKeys(matchId)) do
			table.insert(placementEntries, {
				groupKey = groupKey,
				matchId = matchId,
				matchPlacement = groupKey[3],
			})
		end
	end

	Array.sortInPlaceBy(placementEntries, function(entry)
		return Array.extend(
			entry.groupKey,
			bracket.coordinatesByMatchId[entry.matchId].matchIndexInRound
		)
	end)

	local groups = Array.groupBy(placementEntries, function(entry)
		return table.concat(entry.groupKey, '.')
	end)

	return groups
end

--- Placements of a bracket, without byes.
---@param bracket MatchGroupUtilBracket
---@param options PrizePoolImportStageConfig
---@param ignoreNonScoreEliminations boolean
---@return table[][]
function ImportPlacements.fromBracket(bracket, options, ignoreNonScoreEliminations)
	local slots = Array.map(placementGroups(bracket, options), function(group)
		return Array.map(group, function(placementEntry)
			local match = bracket.matchesById[placementEntry.matchId]
			if match.bracketData.bracketResetMatchId then
				local resetMatchId = match.bracketData.bracketResetMatchId
				match = bracket.matchesById[resetMatchId] or match
			end
			return entryFromMatch(placementEntry, match)
		end)
	end)

	for slotIndex, slotEntries in pairs(slots) do
		slots[slotIndex] = Array.filter(slotEntries, function(entry)
			return not (
				entry.opponent
				and entry.opponent.type == Opponent.literal
				and (not Opponent.toName(entry.opponent) or (Opponent.toName(entry.opponent) or ''):lower() == BYE_OPPONENT_NAME)
			) and (not ignoreNonScoreEliminations or not entry.opponent or entry.opponent.status == SCORE_STATUS)
		end)
	end

	return slots
end

--- Merges the placements of the groups of one stage: the n-th placements of all groups form one placement.
---@param groupPlacementEntries table[][][]
---@param options PrizePoolImportStageConfig
---@return table[][]
function ImportPlacements.mergeStage(groupPlacementEntries, options)
	local startingPlacement = 1 + (options.placementsToSkip or 0)
	local endingPlacement = options.importLimit
	if options.importLimit > 0 and startingPlacement > 1 then
		endingPlacement = options.importLimit + options.placementsToSkip
	end

	local maxPlacementCount = Array.max(Array.map(
			groupPlacementEntries,
			function(placementEntries) return #placementEntries end
		)) or 0

	maxPlacementCount = endingPlacement > 0
		and math.min(maxPlacementCount, endingPlacement)
		or maxPlacementCount

	return Array.mapRange(startingPlacement, maxPlacementCount, function(placementIndex)
		return Array.flatten(Array.map(groupPlacementEntries, function(placementEntries)
			return placementEntries[placementIndex]
		end))
	end)
end

--- Skips the first placements, then stops at the placement that reaches the import limit.
---@param placementEntries table[][]
---@param placementsToSkip integer?
---@param importLimit integer?
---@return table[][]
function ImportPlacements.limit(placementEntries, placementsToSkip, importLimit)
	placementEntries = Array.sub(placementEntries, 1 + (placementsToSkip or 0))

	if not importLimit then
		return placementEntries
	end

	-- array of partial sums of the number of entries until a given placement/slot
	local importedEntriesSums = MathUtil.partialSums(Array.map(placementEntries, function(entries) return #entries end))
	-- slotIndex of the slot until which we want to import based on importLimit
	local slotIndex = Array.indexOf(importedEntriesSums, function(sum) return importLimit <= sum end)
	if slotIndex ~= 0 then
		placementEntries = Array.sub(placementEntries, 1, slotIndex - 1)
	end

	return placementEntries
end

--- Removes what makes an opponent TBD; party opponents keep their other data (e.g. flags).
---@param opponent standardOpponent?
---@return table
function ImportPlacements.removeTbdIdentifiers(opponent)
	if Table.isEmpty(opponent) then
		return {}
	end
	---@cast opponent -nil
	if not Opponent.isTbd(opponent) then
		return opponent
	elseif not opponent.type or not Opponent.typeIsParty(opponent.type) then
		return {}
	end

	opponent.type = nil
	for _, player in pairs(opponent.players or {}) do
		if Opponent.playerIsTbd(player) then
			player.displayName = nil
			player.pageIsResolved = nil
			player.pageName = nil
		end
	end

	return opponent
end

--- Marks an opponent as already parsed, so the placement does not parse it again.
---@param opponent table
---@return table
function ImportPlacements.markParsed(opponent)
	if Table.isNotEmpty(opponent) then
		opponent.isAlreadyParsed = true
	end

	return opponent
end

---@param opponentData standardOpponent
---@return string
---@overload fun(opponentData: nil): nil
function ImportPlacements.score(opponentData)
	if not opponentData then
		return nil
	end

	return Opponent.getScoreValue(opponentData)
end

--- The group score of an entry, e.g. `2/1` or with draws and overtime `2/0/1/1`.
---@param entry table
---@param delimiter string
---@return string?
function ImportPlacements.formatGroupScore(entry, delimiter)
	if not entry.scoreBoard then
		return
	end

	local matches = entry.scoreBoard.match
	local overtime = entry.scoreBoard.overtime
	local wdl = {matches.w or '', matches.l or ''}
	if entry.hasDraw then
		table.insert(wdl, 2, matches.d or '')
	end
	if entry.hasOvertime then
		table.insert(wdl, 2, overtime.w or '')
		table.insert(wdl, #wdl, overtime.l or '')
	end

	return table.concat(wdl, delimiter)
end

--- The latest match of each opponent, from match records ordered latest first.
---@param matchRecords match2[]
---@return table<string, match2>
function ImportPlacements.lastMatchByOpponent(matchRecords)
	local byOpponent = {}

	for _, match in ipairs(matchRecords) do
		for _, opponent in pairs(match.match2opponents) do
			local name = opponent.name
			if not byOpponent[name] then
				byOpponent[name] = match
			end
		end
	end

	return byOpponent
end

return ImportPlacements
