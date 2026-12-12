---
-- @Liquipedia
-- page=Module:Features/QualificationTimelineEvent/Lib/ParseInput
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Table = Lua.import('Module:Table')

---@class QualificationTimelineEventResult
---@field type string
---@field text string

---@class QualificationTimelineEventInput
---@field bracketId string
---@field matchId string
---@field results QualificationTimelineEventResult[]
---@field explanation string?

local ParseInput = {}

---@param args table
---@return QualificationTimelineEventInput
function ParseInput.read(args)
	assert(args.id, 'Missing bracket ID')
	assert(args.matchid, 'Missing match ID')

	return {
		bracketId = args.id,
		matchId = args.matchid,
		results = ParseInput.readResults(args),
		explanation = args.explanation,
	}
end

---Reads `bgX`/`resultX` pairs. `result` is accepted as an alias of `result1`.
---Reading stops at the first `bgX` without a matching result.
---@param args table
---@return QualificationTimelineEventResult[]
function ParseInput.readResults(args)
	---@type QualificationTimelineEventResult[]
	local results = {}
	for key, _, index in Table.iter.pairsByPrefix(args, 'bg', {requireIndex = false}) do
		local text = args['result' .. index]
		if index == 1 and not text then
			text = args.result
		end
		if not text then
			break
		end
		table.insert(results, {type = args[key], text = text})
	end
	return results
end

return ParseInput
