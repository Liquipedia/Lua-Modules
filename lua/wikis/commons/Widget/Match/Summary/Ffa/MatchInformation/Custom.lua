---
-- @Liquipedia
-- page=Module:Widget/Match/Summary/Ffa/MatchInformation/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local CustomMatchInformation = {}

---@param match FFAMatchGroupUtilMatch
---@return MatchSummaryFfaContentItem[]?
function CustomMatchInformation.getExtraItems(match)
	return nil
end

return CustomMatchInformation
