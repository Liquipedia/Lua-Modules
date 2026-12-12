---
-- @Liquipedia
-- page=Module:Features/TournamentAppearances/Lib/ParseQueried
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Logic = Lua.import('Module:Logic')
local Opponent = Lua.import('Module:Opponent/Custom')
local Placement = Lua.import('Module:Placement')

local ParseQueried = {}

---@param obj standardPlayer|standardOpponent
local function addEmptyData(obj)
	obj.extradata = obj.extradata or {}
	obj.extradata.appearances = 0
	obj.extradata.placementSum = 0
	obj.extradata.results = {}
end

---@param config TournamentAppearancesConfig
---@param players table<string, standardPlayer>
---@param placement placement
function ParseQueried.playersFromPlacement(config, players, placement)
	local opponent = Opponent.fromLpdbStruct(placement)

	---@param player standardPlayer
	local function processPlayer(player)
		if Opponent.playerIsTbd(player) then
			return
		end
		local pageName = player.pageName
		---@cast pageName -nil
		if not players[pageName] then
			players[pageName] = player
			addEmptyData(player)
		end

		local extradata = players[pageName].extradata --[[ @as table ]]

		extradata.appearances = extradata.appearances + 1
		extradata.results[placement.parent] = {
			placement = placement.placement,
			date = placement.date,
			team = opponent.type == Opponent.team and opponent.template or player.team
		}
		local rawPlacement = Placement.raw(placement.placement)
		extradata.placementSum = extradata.placementSum + (tonumber(rawPlacement.placement[1]) or 1000)
	end

	if config.player then
		Array.forEach(opponent.players, processPlayer)
	end
	if config.staff then
		Array.forEach(Array.mapIndexes(function (index)
			return Logic.nilIfEmpty(Opponent.staffFromLpdbStruct(placement.opponentplayers, index))
		end), processPlayer)
	end
end

---@param config TournamentAppearancesConfig
---@param opponentsTable table<string, standardOpponent>
---@param placement placement
function ParseQueried.opponentFromPlacement(config, opponentsTable, placement)
	local opponent = Opponent.fromLpdbStruct(placement)

	if config.opponentType and opponent.type ~= config.opponentType then
		return
	end

	if Opponent.isTbd(opponent) then
		return
	end

	local pageName = opponent.name or Opponent.toName(opponent)
	opponent.name = pageName
	---@cast pageName -nil
	if not opponentsTable[pageName] then
		opponentsTable[pageName] = opponent
		addEmptyData(opponent)
	end

	local extradata = opponentsTable[pageName].extradata --[[ @as table ]]

	extradata.appearances = extradata.appearances + 1
	extradata.results[placement.parent] = {
		placement = placement.placement,
		date = placement.date,
	}
	local rawPlacement = Placement.raw(placement.placement)
	extradata.placementSum = extradata.placementSum + (tonumber(rawPlacement.placement[1]) or 1000)
end


---@param a standardPlayer|standardOpponent
---@param b standardPlayer|standardOpponent
---@return boolean
function ParseQueried.sort(a, b)
	local aData = a.extradata or {}
	local bData = b.extradata or {}
	if aData.appearances ~= bData.appearances then
		return aData.appearances > bData.appearances
	elseif aData.placementSum ~= bData.placementSum then
		return aData.placementSum < bData.placementSum
	end
	local nameA = (a.pageName or a.name):lower()
	local nameB = (b.pageName or b.name):lower()
	return nameA < nameB
end

return ParseQueried
