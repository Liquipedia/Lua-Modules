---
-- @Liquipedia
-- page=Module:MathUtil
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local MathUtil = {}

---Precalculated value of `ln(2)`
local ln2 = math.log(2)

--[[
Returns true if argument is NaN (not a number).
]]
---@param x number
---@return boolean
function MathUtil.isNaN(x)
	if type(x) ~= 'number' then
		return false
	end
	return x ~= x
end

--[[
Converts the argument to an integer.
]]
---@param x any
---@return integer?
---@nodiscard
function MathUtil.toInteger(x)
	if MathUtil.isInteger(x) then
		return tonumber(x) --[[@as integer]]
	end
end

--[[
Returns true if argument is an integer.
]]
---@param x any
---@return boolean
function MathUtil.isInteger(x)
	local parsed = tonumber(x)
	if not parsed then
		return false
	elseif parsed == math.huge or parsed == -math.huge then
		return false
	end
	return parsed == math.floor(parsed)
end

--[[
A `nil`-safe version of `math.max`
]]
---@param max number?
---@param value number?
---@return number?
function MathUtil.nilSafeMax(max, value)
	if max == nil then
		return value
	elseif value == nil then
		return max
	end
	return math.max(max, value)
end

--[[
Returns the base 2 log of the input number, rounded down.

Example:
MathUtil.ilog2(8) -- Returns 3
MathUtil.ilog2(24) -- Returns 4
]]
---@param x number
---@return integer
function MathUtil.ilog2(x)
	return math.floor(math.log(x) / ln2)
end

--[[
Returns the sum of an array.

Example:
MathUtil.sum({3, 5, 4})
-- Returns 12
]]
---@param xs number[]
---@return number
function MathUtil.sum(xs)
	local sum = 0
	for _, x in ipairs(xs) do
		sum = sum + x
	end
	return sum
end

--[[
Computes the partial sums of an array. The result is an array one longer than
the input.

Example:
MathUtil.partialSums({3, 5, 4})
-- Returns {0, 3, 8, 12}
]]
---@param set number[]
---@return number[]
function MathUtil.partialSums(set)
	local sum = 0
	local sums = {0}
	for _, num in ipairs(set) do
		sum = sum + num
		table.insert(sums, sum)
	end
	return sums
end

--[[
Returns the (standard) dot product of two vectors.

Example:
MathUtil.dotProduct({3, 2, 4}, {5, 6, 7})
-- Returns 55
]]
---@param xs number[]
---@param ys number[]
---@return number
function MathUtil.dotProduct(xs, ys)
	local sum = 0
	for i = 1, math.min(#xs, #ys) do
		sum = sum + xs[i] * ys[i]
	end
	return sum
end

---Rounds a number to specified precision
---@param value number
---@param precision number?
---@return number
function MathUtil.round(value, precision)
	local rescale = math.pow(10, precision or 0);
	return math.floor(value * rescale + 0.5) / rescale;
end

---Rounds a number to specified precision, then formats it using the provided format string
---@param props {format: string?, value: number, precision: number?}
---@return string
function MathUtil.formatRounded(props)
	local precision = props.precision or 0
	local format = props.format or ('%.' .. precision .. 'f')
	return string.format(format, MathUtil.round(props.value, precision))
end

---Formats a ratio as a percentage string
---@param ratio number
---@param precision number?
---@return string
function MathUtil.formatPercentage(ratio, precision)
	return MathUtil.formatRounded{value = ratio * 100, precision = precision} .. '%'
end

---@param input integer|string
---@return integer|string
function MathUtil.dashIfZero(input)
	return input == 0 and '-' or input
end

return MathUtil
