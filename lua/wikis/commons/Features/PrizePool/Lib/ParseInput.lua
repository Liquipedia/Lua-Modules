---
-- @Liquipedia
-- page=Module:Features/PrizePool/Lib/ParseInput
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Logic = Lua.import('Module:Logic')
local MathUtil = Lua.import('Module:MathUtil')
local String = Lua.import('Module:StringUtils')
local Table = Lua.import('Module:Table')

-- Allowed non-numeric score values.
local SPECIAL_SCORES = {'W', 'FF' , 'L', 'DQ', 'D'}

local ParseInput = {}

--- Removes all non-numeric characters from an input and changes it to a number.
--- Most commonly used on money inputs, as they often contain , or .
---@param input number|string
---@return number?
function ParseInput.readNumeric(input)
	if type(input) == 'number' then
		return input
	elseif type(input) == 'string' then
		return tonumber((input:gsub('[^%d.]', '')))
	end
end

--- Whether the input matches the format of a date.
---@param date string|osdate
---@return boolean
function ParseInput.isValidDate(date)
	if type(date) ~= 'string' or String.isEmpty(date) then
		return false
	end
	return date:match('%d%d%d%d%-%d%d%-%d%d') and true or false
end

--- Reads the place range of a slot from `|place=` and `|count=`.
--- Without `|place=` only the count is read; the range then follows the previous slot.
---@param args {place: string?, count: string|integer?}
---@return integer? count
---@return integer? placeStart
---@return integer? placeEnd
function ParseInput.placeRange(args)
	local count = MathUtil.toInteger(args.count)

	if not args.place then
		return count
	end

	local places = Table.mapValues(String.splitText(args.place, '-'), MathUtil.toInteger)
	local placeStart = places[1]
	local placeEnd = places[2] or places[1]
	assert(placeStart and placeEnd, 'Placement: Invalid |place= provided.')

	local calculatedCount = placeEnd - placeStart + 1
	count = count or calculatedCount

	assert(count <= calculatedCount,
		'Placement: Invalid count (' .. count .. ') and placement (' .. args.place .. ') combination')

	return count, placeStart, placeEnd
end

--- Splits a last match score such as `2-1` into both sides, allowing negative and special scores.
---@param input string
---@return {score: number|string?, vsscore: number|string?}
function ParseInput.lastVsScore(input)
	local forceValidScore = function(score)
		if Table.includes(SPECIAL_SCORES, score:upper()) then
			return score:upper()
		end
		return tonumber(score)
	end

	-- split the lastvsscore entry by '-', but allow negative scores
	local rawScores = Array.parseCommaSeparatedString(input, '-')
	local scores = {}
	for index, rawScore in ipairs(rawScores) do
		if Logic.isEmpty(rawScore) and Logic.isNotEmpty(rawScores[index + 1]) then
			rawScores[index + 1] = '-' .. rawScores[index + 1]
		else
			table.insert(scores, rawScore)
		end
	end

	scores = Table.mapValues(scores, forceValidScore)
	return {score = scores[1], vsscore = scores[2]}
end

return ParseInput
