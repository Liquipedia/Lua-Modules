---
-- @Liquipedia
-- page=Module:MatchGroup/Input/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local FnUtil = Lua.import('Module:FnUtil')
local Logic = Lua.import('Module:Logic')
local Operator = Lua.import('Module:Operator')

local MatchGroupInputUtil = Lua.import('Module:MatchGroup/Input/Util')

local CustomMatchGroupInput = {}
local MatchFunctions = {
	DEFAULT_MODE = '1v1',
	getBestOf = MatchGroupInputUtil.getBestOf,
}
local MapFunctions = {}
local FfaMatchFunctions = {
	OPPONENT_CONFIG = {
		resolveRedirect = true,
		applyUnderScores = true,
		maxNumPlayers = 3,
	},
	DEFAULT_MODE = 'team'
}
local FfaMapFunctions = {}

local MODE_LIST = {
	moving = 'Moving',
	['no move'] = 'No Move',
	nmpz = 'NMPZ',
}
MODE_LIST.move = MODE_LIST.moving
MODE_LIST.m = MODE_LIST.moving
MODE_LIST.nm = MODE_LIST['no move']
MODE_LIST['no moving'] = MODE_LIST['no move']

---@param match table
---@param options table?
---@return table
function CustomMatchGroupInput.processMatch(match, options)
	return MatchGroupInputUtil.standardProcessMatch(match, MatchFunctions, FfaMatchFunctions)
end
--
-- match related functions
--
---@param match table
---@param opponents MGIParsedOpponent[]
---@return table[]
function MatchFunctions.extractMaps(match, opponents)
	return MatchGroupInputUtil.standardProcessMaps(match, opponents, MapFunctions)
end

---A game without a `|map=` is kept as long as it has a result, it is shown as `Game N` then.
---@param games table[]
---@return table[]
function MatchFunctions.removeUnsetMaps(games)
	return Array.filter(games, function(map)
		return map.map ~= nil or map.finished or Array.any(map.opponents, function(opponent)
			return opponent.score ~= nil
		end)
	end)
end

---@param maps table[]
---@return fun(opponentIndex: integer): integer
function MatchFunctions.calculateMatchScore(maps)
	return FnUtil.curry(MatchGroupInputUtil.computeMatchScoreFromMapWinners, maps)
end

--
-- map related functions
--

---The mode has to be one of `Module:ModeList` (or one of its aliases), it is stored as the name used there.
---@param match table
---@param map table
---@param opponents MGIParsedOpponent[]
---@return string?
function MapFunctions.getMapMode(match, map, opponents)
	if Logic.isEmpty(map.mode) then
		return nil
	end
	local mode = MODE_LIST[map.mode:lower()]
	assert(mode, 'Unknown mode: ' .. map.mode)
	return mode
end

---@param match table
---@param map table
---@param opponents MGIParsedOpponent[]
---@return table
function MapFunctions.getExtraData(match, map, opponents)
	return {
		mode = map.mode,
		round = map.round,
		maxround = map.maxround,
		multi1 = map.multi1,
		multi2 = map.multi2,
	}
end

--- FFA Match

---@param match table
---@param opponents MGIParsedOpponent[]
---@param scoreSettings table
---@return table[]
function FfaMatchFunctions.extractMaps(match, opponents, scoreSettings)
	return MatchGroupInputUtil.standardProcessFfaMaps(match, opponents, scoreSettings, FfaMapFunctions)
end

---@param opponents MGIParsedOpponent[]
---@param maps table[]
---@return fun(opponentIndex: integer): integer?
function FfaMatchFunctions.calculateMatchScore(opponents, maps)
	return function(opponentIndex)
		return Array.reduce(Array.map(maps, function(map)
			return map.opponents[opponentIndex].score or 0
		end), Operator.add, 0) + (opponents[opponentIndex].extradata.startingpoints or 0)
	end
end

return CustomMatchGroupInput
