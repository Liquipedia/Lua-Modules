---
-- @Liquipedia
-- page=Module:Widget/CharacterTable/Entry/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Table = Lua.import('Module:Table')

local BaseEntry = Lua.import('Module:Widget/CharacterTable/Entry')
local Component = Lua.import('Module:Widget/Component')

local TYPE_BACKGROUND_CLASS = {
	assassin = 'vivid-violet-bg',
	fighter = 'cinnabar-bg',
	mage = 'sapphire-bg',
	marksman = 'bright-sun-bg',
	support = 'elm-bg',
	tank = 'forest-green-bg',
}

---@param character StandardCharacter
---@return string?
local function getBackgroundClass(character)
	return TYPE_BACKGROUND_CLASS[(character.roles[1] or ''):lower()]
end

---@param props CharacterTableEntryParams
---@return VNode
local function LoLCharacterTableEntry(props)
	return BaseEntry(Table.merge(props, {getBackgroundClass = getBackgroundClass}))
end

return Component.component(LoLCharacterTableEntry)
