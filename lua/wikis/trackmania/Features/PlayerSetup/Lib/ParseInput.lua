---
-- @Liquipedia
-- page=Module:Features/PlayerSetup/Lib/ParseInput
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local DateExt = Lua.import('Module:Date/Ext')
local Logic = Lua.import('Module:Logic')
local String = Lua.import('Module:StringUtils')

local Types = Lua.import('Module:Features/PlayerSetup/Types')

local ParseInput = {}

---@param value string?
---@param validValues table<string, string>
---@return string?
local function parseOption(value, validValues)
	if String.isEmpty(value) then
		return nil
	end
	---@cast value string
	return validValues[value:lower()]
end

---@param ref string?
---@return boolean
local function isInsideSource(ref)
	return ref ~= nil and ref:lower():gsub(' ', '') == 'insidesource'
end

---@param args table
---@return TrackmaniaPlayerSetupData
function ParseInput.parse(args)
	local ref = Logic.nilIfEmpty(args.ref)
	local date = Logic.nilIfEmpty(args.date)
	local timestamp = DateExt.readTimestampOrNil(date)

	return {
		input = parseOption(args.input, Types.INPUTS),
		camera = parseOption(args.camera, Types.CAMERAS),
		aspectRatio = parseOption(args.aspect_ratio, Types.ASPECT_RATIOS),
		ref = ref,
		isInsideSource = isInsideSource(ref),
		date = date,
		lastUpdated = timestamp and DateExt.toYmdInUtc(timestamp) or nil,
		formattedDate = timestamp and DateExt.formatTimestamp('F j, Y', timestamp) or nil,
	}
end

---@param data TrackmaniaPlayerSetupData
---@return TrackmaniaPlayerSetupColumnValue[]
function ParseInput.getVisibleColumns(data)
	return Array.map(Types.COLUMNS, function(column)
		local value = data[column.key]
		if Logic.isEmpty(value) then
			return nil
		end
		---@cast value string
		return {
			title = column.title,
			value = value,
		}
	end)
end

---@param data TrackmaniaPlayerSetupData
---@return string?
function ParseInput.getWarning(data)
	if Logic.isEmpty(data.ref) then
		return Types.WARNING_NO_REF
	elseif Logic.isEmpty(data.date) then
		return Types.WARNING_NO_DATE
	elseif Logic.isEmpty(data.lastUpdated) then
		return Types.WARNING_INVALID_DATE
	end
	return nil
end

return ParseInput
