---
-- @Liquipedia
-- page=Module:Features/QualificationTimelineEvent/Api/FetchMatch
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local MatchGroupUtil = Lua.import('Module:MatchGroup/Util/Custom')

local FetchMatch = {}

---@param bracketId string
---@param matchId string
---@return MatchGroupUtilMatch
function FetchMatch.run(bracketId, matchId)
	local fullMatchId = bracketId .. '_' .. MatchGroupUtil.matchIdFromKey(matchId)
	local match = MatchGroupUtil.fetchMatchForBracketDisplay(bracketId, fullMatchId)
	assert(match, 'Match bracketId=' .. bracketId .. ' matchId=' .. matchId .. ' not found')
	return match
end

return FetchMatch
