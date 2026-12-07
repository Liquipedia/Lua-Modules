---
-- @Liquipedia
-- page=Module:Widget/CharacterTable/Entry
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Logic = Lua.import('Module:Logic')

local Character = Lua.import('Module:Character')

local Component = Lua.import('Module:Widget/Component')
local Html = Lua.import('Module:Widget/Html')
local Div = Html.Div
local IconImage = Lua.import('Module:Widget/Image/Icon/Image')
local Link = Lua.import('Module:Widget/Basic/Link')
local Tr = Html.Tr
local Td = Html.Td

local DEFAULT_BACKGROUND_CLASS = 'gray-bg'

---@class CharacterTableEntryParams
---@field name string?
---@field fontSize string?
---@field size string?
---@field alias string?
---@field character StandardCharacter?
---@field getBackgroundClass (fun(character: StandardCharacter): string?)?

local CharacterTableEntry = {}

CharacterTableEntry.defaultProps = {
	fontSize = '0.9em',
	size = '85px'
}

---@param props CharacterTableEntryParams
---@return VNode
function CharacterTableEntry.render(props)
	local character = props.character or CharacterTableEntry._fetchCharacter(props.name, props.alias)
	local backgroundClass = props.getBackgroundClass and props.getBackgroundClass(character)
		or DEFAULT_BACKGROUND_CLASS

	return Div{
		classes = { 'zoom-container' },
		css = {
			display = 'inline-table'
		},
		children = {
			CharacterTableEntry._buildUpper(props, character, backgroundClass),
			CharacterTableEntry._buildLower(props, character, backgroundClass)
		}
	}
end

---@private
---@param name string?
---@param alias string?
---@return StandardCharacter
function CharacterTableEntry._fetchCharacter(name, alias)
	assert(Logic.isNotEmpty(name), 'Invalid name')
	---@cast name -nil
	local nameAlias = name
	if Logic.isNotEmpty(alias) then
		local NameAliases = Lua.requireIfExists('Module:' .. alias, {loadData = true}) or {}
		nameAlias = NameAliases[name:lower()] or name
	end
	assert(Logic.isNotEmpty(nameAlias), 'Invalid name')
	local character = Character.getCharacterByName(nameAlias)
	assert(character, 'No character with name ' .. name .. ' found')
	return character
end

---@private
---@param props CharacterTableEntryParams
---@param character StandardCharacter
---@param backgroundClass string
---@return VNode
function CharacterTableEntry._buildUpper(props, character, backgroundClass)
	return Html.Table{
		classes = { backgroundClass },
		css = {
			['margin-bottom'] = '2px',
			['border-spacing'] = 0,
			['border-radius'] = '0.5em 0.5em 0 0',
			overflow = 'hidden',
			width = '95px'
		},
		children = {
			Tr{children = {
				Td{children = {
					Div{
						css = {
							width = props.size,
							height = props.size,
							display = 'flex',
							['align-items'] = 'center',
							['justify-content'] = 'center',
							overflow = 'hidden',
							margin = '2px auto'
						},
						children = {
							IconImage{
								imageLight = character.iconLight,
								imageDark = character.iconDark,
								size = props.size
							}
						}
					}
				}}
			}}
		}
	}
end

---@private
---@param props CharacterTableEntryParams
---@param character StandardCharacter
---@param backgroundClass string
---@return VNode
function CharacterTableEntry._buildLower(props, character, backgroundClass)
	return Html.Table{
		classes = { backgroundClass },
		css = {
			['margin-bottom'] = '10px',
			['border-spacing'] = 0,
			['border-radius'] = '0 0 0.5em 0.5em',
			overflow = 'hidden',
			width = '95px'
		},
		children = {
			Tr{children = {
				Td{children = {
					Div{
						css = {
							['font-weight'] = 'bold',
							['word-break'] = 'break-word',
							['font-size'] = props.fontSize,
							['margin-bottom'] = '2px'
						},
						children = {
							Link{
								link = character.pageName,
								children = character.name
							}
						}
					}
				}}
			}}
		}
	}
end

return Component.component(CharacterTableEntry.render, CharacterTableEntry.defaultProps)
