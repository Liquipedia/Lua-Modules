---
-- @Liquipedia
-- page=Module:Features/PrizePool/Api/Store
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Json = Lua.import('Module:Json')
local PageVariableNamespace = Lua.import('Module:PageVariableNamespace')
local Table = Lua.import('Module:Table')
local Tournament = Lua.import('Module:Tournament')
local Variables = Lua.import('Module:Variables')

-- Other features read these: ParticipantTable and TeamParticipants read `prizepool_index` and
-- `placementRecords.<index>`, TeamParticipants reads `<objectName>_placementdate`.
local pageVars = PageVariableNamespace('PrizePool')

local Store = {}

--- Counts this prize pool on the page and returns its index.
---@return integer
function Store.nextPrizePoolIndex()
	local prizePoolIndex = (tonumber(Variables.varDefault('prizepool_index')) or 0) + 1
	Variables.varDefine('prizepool_index', prizePoolIndex)
	return prizePoolIndex
end

--- The tournament fields of the placement records.
---@param prizePoolIndex integer
---@return table
function Store.tournamentFields(prizePoolIndex)
	local tournamentContext = Tournament.partialTournamentFromContext()

	return {
		tournament = tournamentContext.fullName,
		parent = tournamentContext.pageName,
		series = tournamentContext.series,
		shortname = tournamentContext.tickerName,
		startdate = Variables.varDefault('tournament_startdate'),
		mode = tournamentContext.mode,
		type = tournamentContext.type,
		liquipediatier = tostring(tournamentContext.liquipediaTier),
		liquipediatiertype = tournamentContext.liquipediaTierType,
		publishertier = tournamentContext.publisherTier,
		icon = tournamentContext.icon,
		icondark = tournamentContext.iconDark,
		game = tournamentContext.game,
		prizepoolindex = prizePoolIndex,
	}
end

--- A placement record with the tournament fields and empty defaults for its structured fields.
---@param tournamentFields table
---@param entry placement
---@return placement
function Store.completeRecord(tournamentFields, entry)
	return Table.merge(
		tournamentFields,
		{
			lastvsdata = {},
			opponentplayers = {},
			players = {},
			extradata = {},
		},
		entry
	)
end

--- Stores the placement records of a prize pool and sets each record's placement date variable.
---@param records placement[]
---@param prizePoolIndex integer
---@param storeLpdb boolean
function Store.save(records, prizePoolIndex, storeLpdb)
	if storeLpdb then
		pageVars:set('placementRecords.' .. prizePoolIndex, Json.stringify(records))
	end

	for _, record in ipairs(records) do
		record = Json.stringifySubTables(record)
		local objectName = Table.extract(record, 'objectName')

		if storeLpdb then
			mw.ext.LiquipediaDB.lpdb_placement(objectName, record)
		end

		Variables.varDefine(objectName .. '_placementdate', record.date)
	end
end

return Store
