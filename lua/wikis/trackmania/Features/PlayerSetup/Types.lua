---
-- @Liquipedia
-- page=Module:Features/PlayerSetup/Types
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

---@class TrackmaniaPlayerSetupData
---@field input string?
---@field camera string?
---@field aspectRatio string?
---@field ref string?
---@field isInsideSource boolean
---@field date string?
---@field lastUpdated string?
---@field formattedDate string?

---@class TrackmaniaPlayerSetupColumnDefinition
---@field key 'input'|'camera'|'aspectRatio'
---@field title string

---@class TrackmaniaPlayerSetupColumnValue
---@field title string
---@field value string

---@class TrackmaniaPlayerSetupTableProps
---@field columns TrackmaniaPlayerSetupColumnValue[]
---@field ref string?
---@field isInsideSource boolean
---@field formattedDate string?
---@field warning string?

local PlayerSetupTypes = {}

---@type table<string, string>
PlayerSetupTypes.INPUTS = {
	gamepad = 'Gamepad',
	joystick = 'Joystick',
	kbm = 'Keyboard & Mouse',
	keyboard = 'Keyboard',
	wheel = 'Wheel',
}

---@type table<string, string>
PlayerSetupTypes.CAMERAS = {
	['1'] = '1',
	['2'] = '2',
	['3'] = '3',
	['alt1'] = '1 (Alternate)',
	['alt2'] = '2 (Alternate)',
	['alt3'] = '3 (Alternate)',
}

---@type table<string, string>
PlayerSetupTypes.ASPECT_RATIOS = {
	['1:1'] = '1:1',
	['4:3'] = '4:3',
	['5:4'] = '5:4',
	['3:2'] = '3:2',
	['16:9'] = '16:9',
	['16:10'] = '16:10',
	['21:9'] = '21:9',
	['32:9'] = '32:9',
}

---@type TrackmaniaPlayerSetupColumnDefinition[]
PlayerSetupTypes.COLUMNS = {
	{key = 'input', title = 'Input Device'},
	{key = 'camera', title = 'Main Camera'},
	{key = 'aspectRatio', title = 'Aspect Ratio'},
}

PlayerSetupTypes.TITLE = 'Player Setup'
PlayerSetupTypes.INSIDE_SOURCE_LABEL = 'Inside source'
PlayerSetupTypes.INSIDE_SOURCE_TOOLTIP = 'Liquipedia has gained this information from a trusted inside source'
PlayerSetupTypes.WARNING_NO_REF = 'No reference specified!'
PlayerSetupTypes.WARNING_NO_DATE = 'No date of last update specified!'
PlayerSetupTypes.WARNING_INVALID_DATE = 'Invalid date of last update specified!'
PlayerSetupTypes.LPDB_OBJECT_PREFIX = 'setup_'
PlayerSetupTypes.LPDB_NAME = 'setup'

return PlayerSetupTypes
