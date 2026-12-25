---
-- @Liquipedia
-- page=Module:Features/MapVetoStats/Types
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

---@class MapVetoStatsRecord
---@field wins integer
---@field draws integer
---@field losses integer

---@class MapVetoStatsMap
---@field total MapVetoStatsRecord
---@field ownPick MapVetoStatsRecord
---@field opponentPick MapVetoStatsRecord
---@field decider MapVetoStatsRecord

---@class MapVetoStatsOpponent
---@field opponent standardOpponent
---@field maps table<string, MapVetoStatsMap>

return {
	DRAW_WINNER = 0,
	NO_RESULTS_MESSAGE = 'No map veto data found for this tournament.',
	PICK_TYPES = {
		{key = 'ownPick', short = 'own', long = 'on own pick'},
		{key = 'opponentPick', short = 'opp', long = 'on opponent pick'},
		{key = 'decider', short = 'dec', long = 'as decider'},
	},
}
