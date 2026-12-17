---
-- @Liquipedia
-- page=Module:Features/PrizePool/Lib/Stages
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local FnUtil = Lua.import('Module:FnUtil')
local Namespace = Lua.import('Module:Namespace')
local Opponent = Lua.import('Module:Opponent/Custom')
local Page = Lua.import('Module:Page')
local String = Lua.import('Module:StringUtils')
local Table = Lua.import('Module:Table')

--- Shapes group table and bracket records and sorts them into tournament stages.
local Stages = {}

--- Whether a record group is a group table (standings table) rather than a bracket.
---@param recordGroup table
---@return boolean
function Stages.isGroupTable(recordGroup)
	return recordGroup[1].standingsindex ~= nil
end

--- The stage name of a record group (bracket or standings table).
---@param recordGroup table
---@return string?
function Stages.getStageName(recordGroup)
	return Stages.isGroupTable(recordGroup)
		and recordGroup[1].extradata.stageName
		or String.nilIfEmpty((recordGroup[1].match2bracketdata or {}).sectionheader)
end

--- The placement of a group entry: the final placement once the group is finished, otherwise the slot.
---@param finished boolean?
---@param slotIndex string|number|nil
---@param placement string|number|nil
---@return number?
local function groupPlacement(finished, slotIndex, placement)
	if finished then
		return tonumber(placement) or tonumber(slotIndex)
	end

	return tonumber(slotIndex) or tonumber(placement)
end

--- The records of a group table: its entries, sorted by slot, merged into the standings table.
--- Empty if the standings table has no rounds (no entries).
---@param standingsTable table
---@param entries table[]?
---@return table[]
function Stages.groupTable(standingsTable, entries)
	if not entries then
		return {}
	end

	local groupExtradata = standingsTable.extradata or {}

	local sortFunction = function(record1, record2)
		local value1 = tonumber(record1.extradata.slotindex) or tonumber(record1.placement) or -1
		local value2 = tonumber(record2.extradata.slotindex) or tonumber(record2.placement) or -1

		return value1 < value2 or value1 == value2 and record1.opponentname < record2.opponentname
	end

	table.sort(entries, sortFunction)

	local placeMapping = groupExtradata.placemapping
	if placeMapping then
		for _, record in pairs(entries) do
			local sortValue = tonumber(record.extradata.slotindex) or tonumber(record.placement)
			sortValue = placeMapping[sortValue] or sortValue
			record.extradata.slotindex = sortValue
			record.placement = tostring(sortValue)
		end
	end

	local transformedGroup = {}
	for _, entry in ipairs(entries) do
		local opponent = Opponent.fromLpdbStruct(entry)
		local finished = standingsTable.extradata.finished or standingsTable.extradata.groupfinished
		local extradata = {
			placeRange = entry.extradata.placerange,
			showMatchDraws = (standingsTable.config or {}).hasdraws or standingsTable.extradata.hasdraw,
			stageName = standingsTable.extradata.stagename,
			slotIndex = tonumber(entry.extradata.slotindex),
			groupFinished = finished,
			finished = finished,
			enddate = standingsTable.extradata.enddate or standingsTable.extradata.endtime,
			endTime = standingsTable.extradata.enddate or standingsTable.extradata.endtime,
			bracketIndex = standingsTable.extradata.bracketindex,
		}

		table.insert(transformedGroup, Table.merge(standingsTable, {
			opponent = opponent,
			extradata = extradata,
			scoreboard = entry.scoreboard,
			currentstatus = entry.currentstatus,
			matches = standingsTable.matches,
			placement = groupPlacement(finished, entry.extradata.slotindex, entry.placement),
			type = standingsTable.type,
			hasDraw = standingsTable.extradata.hasdraw,
			hasOvertime = standingsTable.extradata.hasovertime,
		}))
	end

	return transformedGroup
end

--- Free for all brackets are left out, as they cause issues.
---@param matches match2[]
---@return match2[]
local function withoutFfaBrackets(matches)
	local isFfaMatch = function(match)
		return #(match.match2opponents or {}) > 2
	end

	if Array.any(matches, isFfaMatch) then
		return {}
	end

	return matches
end

--- The brackets of the fetched matches: one per match group id, then one per bracket of each page group.
---@param byMatchGroupId match2[][]
---@param byPageGroup match2[][]
---@return match2[][]
function Stages.brackets(byMatchGroupId, byPageGroup)
	local idData = Array.map(byMatchGroupId, withoutFfaBrackets)

	local pageData = Array.flatMap(byPageGroup, function(matches)
		local groupedData = Array.groupBy(withoutFfaBrackets(matches), function(record)
			return record.match2bracketid
		end)
		return groupedData
	end)

	return Array.extend(idData, pageData)
end

--- Sorts group tables and brackets into stages.
---
--- Limitations:
--- - Stages cannot span multiple tournament pages
--- - The stageName field (as specified by {{Stage|...}})
--- - A stage is contigious within a page
--- - A stage cannot consist of both matchlists and brackets
---
--- Stages are ordered by the match2bracketindex page variable. For stages originating from different pages,
--- the tournamentX arg determines the ordering of pages, hence stage order.
---@param groupTables table
---@param brackets table
---@param spec MatchGroupsSpec
---@return table
function Stages.groupByStage(groupTables, brackets, spec)
	local function getStageKey(recordGroup)
		local calculatedStageIndex = recordGroup[1].calculatedStageIndex
		local pageName = table.concat(spec.pageNames[calculatedStageIndex] or {recordGroup[1].pagename})
		return {
			recordGroup[1].stageIndex or -1,
			pageName,
			Stages.getStageName(recordGroup) or 'default',
			Stages.isGroupTable(recordGroup) and 'groupTable' or 'bracket'
		}
	end

	local stageIndexes = {}
	Array.forEach(spec.pageNames, function(pageNameArray, stageIndex)
		Array.forEach(pageNameArray, function(page)
			stageIndexes[page] = stageIndex
		end)
	end)

	local getSortKey = FnUtil.memoize(function(recordGroup)
		-- gsub needed to match how pagenames are set up in spec via `TournamentStructure.readMatchGroupsSpec`
		local basePageName = recordGroup[1].pagename:gsub('_', ' ')
		local stageName = Stages.getStageName(recordGroup)
		local namespaceName = String.nilIfEmpty(Namespace.nameFromId(recordGroup[1].namespace))
		local pageName = Page.createPageName(namespaceName, basePageName, stageName)
		local wholePageName = Page.createPageName(namespaceName, basePageName)

		local stageIndex = recordGroup[1].stageIndex or stageIndexes[pageName] or stageIndexes[wholePageName]
		-- need it available for later
		recordGroup[1].calculatedStageIndex = stageIndex

		return Stages.isGroupTable(recordGroup)
			and {
				stageIndex or -1,
				recordGroup[1].extradata.bracketIndex or -1,
				0,
				0,
				tonumber(recordGroup[1].standingsindex) or -1,
			}
			or {
				stageIndex or -1,
				tonumber((recordGroup[1].match2bracketdata or {}).bracketindex) or -1,
				Array.indexOf(spec.pageNames[stageIndex] or {}, function(page)
					return page == wholePageName or page == pageName
				end),
				1,
				0,
			}
	end)

	local recordGroups = Array.extend(groupTables, brackets)
	recordGroups = Array.filter(recordGroups, function(recordGroup) return Table.isNotEmpty(recordGroup) end)

	Array.sortInPlaceBy(recordGroups, getSortKey)
	return Array.groupAdjacentBy(recordGroups, getStageKey)
end

return Stages
