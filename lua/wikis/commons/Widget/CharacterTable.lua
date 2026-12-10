---
-- @Liquipedia
-- page=Module:Widget/CharacterTable
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Operator = Lua.import('Module:Operator')

local Character = Lua.import('Module:Character')

local Component = Lua.import('Module:Widget/Component')
local Html = Lua.import('Module:Widget/Html')
local Div = Html.Div
local Entry = Lua.import('Module:Widget/CharacterTable/Entry/Custom')

---@param props {alias: string?, extraConditions: string?}
---@return VNode
local function CharacterTable(props)
	local characters = Character.getAllCharacters{props.extraConditions}
	Array.sortInPlaceBy(characters, Operator.property('name'))
	return Div{
		css = {
			['text-align'] = 'center'
		},
		children = Array.interleave(Array.map(characters, function (character)
			return Entry{character = character}
		end), '\n')
	}
end

return Component.component(CharacterTable)
