---
-- @Liquipedia
-- page=Module:Infobox/Building/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Abbreviation = Lua.import('Module:Abbreviation')
local Array = Lua.import('Module:Array')
local Attack = Lua.import('Module:Infobox/Extension/Attack')
local Class = Lua.import('Module:Class')
local CostDisplay = Lua.import('Module:Infobox/Extension/CostDisplay')
local Faction = Lua.import('Module:Faction')
local Hotkeys = Lua.import('Module:Hotkey')
local Icon = Lua.import('Module:Icon')
local Logic = Lua.import('Module:Logic')
local Page = Lua.import('Module:Page')
local String = Lua.import('Module:StringUtils')
local Table = Lua.import('Module:Table')

local Injector = Lua.import('Module:Widget/Injector')
local Building = Lua.import('Module:Infobox/Building')

local Html = Lua.import('Module:Widget/Html')
local WarningBox = Lua.import('Module:Widget/WarningBox')
local Widgets = Lua.import('Module:Widget/All')
local Cell = Widgets.Cell
local Title = Widgets.Title

---@class StormgateBuildingInfobox: BuildingInfobox
---@operator call(Frame): StormgateBuildingInfobox
---@field faction string?
local CustomBuilding = Class.new(Building)

---@class StormgateBuildingInfoboxWidgetInjector: WidgetInjector
---@operator call(StormgateBuildingInfobox): StormgateBuildingInfoboxWidgetInjector
---@field caller StormgateBuildingInfobox
local CustomInjector = Class.new(Injector)

local ICON_HP = '[[File:Icon_Hitpoints.png|link=Health]]'
local ICON_ARMOR = '[[File:Icon_Armor.png|link=Armor]]'
local ICON_ENERGY = '[[File:EnergyIcon.gif|link=]]'
local HOTKEY_SEPERATOR = '&nbsp;&nbsp;/&nbsp;&nbsp;'
local CREEP = 'Camp'
local SORT_TABLE = {'1v1', 'coop', 'mayhem'}
local GAME_MODE_ICON = {
	coop = 'coop',
	mayhem = 'mayhem',
}

---@param frame Frame
---@return VNode
function CustomBuilding.run(frame)
	local building = CustomBuilding(frame)
	building:setWidgetInjector(CustomInjector(building))

	building.faction = Faction.read(building.args.faction)

	building:_processPatchFromId('introduced')
	building:_processPatchFromId('deprecated')

	local builtInfobox = building:createInfobox()

	return Html.Fragment{
		children = {
			builtInfobox,
			CustomBuilding._deprecatedWarning(building.args.deprecatedDisplay)
		}
	}
end

---@param id string
---@param widgets Renderable[]
---@return Renderable[]
function CustomInjector:parse(id, widgets)
	local caller = self.caller
	local args = caller.args

	if args.informationType == CREEP then
		return caller:_parseForCreeps(id, widgets)
	end

	if id == 'custom' then
		Array.appendWith(
			widgets,
			Cell{name = 'Size', children = {args.size}},
			Cell{name = 'Energy', children = {caller:_energyDisplay()}},
			Cell{name = 'Speed', children = {args.speed}},
			Cell{name = 'Sight', children = {args.sight}},
			Cell{name = 'Upgrades To', children = caller:_csvToPageList(args.upgrades_to)},
			Cell{name = 'Introduced', children = {args.introducedDisplay}}
		)
		for _, attackArgs, attackIndex in Table.iter.pairsByPrefix(args, 'attack') do
			Array.extendWith(widgets, Attack.run(attackArgs, attackIndex, caller.faction))
		end
	elseif id == 'cost' then
		return {
			Cell{name = 'Cost', children = {CostDisplay.run{
				faction = caller.faction,
				luminite = args.luminite,
				luminiteTotal = args.totalluminite,
				luminiteForced = true,
				therium = args.therium,
				theriumTotal = args.totaltherium,
				theriumForced = true,
				supply = args.supply,
				supplyTotal = args.totalsupply,
				buildTime = args.buildtime,
				buildTimeTotal = args.totalbuildtime,
				animus = args.animus,
				animusTotal = args.totalanimus,
				power = args.power,
				powerTotal = args.totalpower,
			}}},
		}
	elseif id == 'requirements' then
		return {
			Cell{name = 'Tech. Requirements', children = caller:_csvToPageList(args.tech_requirement)},
			Cell{name = 'Building Requirements', children = caller:_csvToPageList(args.building_requirement)},
		}
	elseif id == 'hotkey' then
		if not args.hotkey and not args.macro_key then return {} end
		local hotkeyName = table.concat(Array.append({},
			args.hotkey and 'Hotkeys', args.macro_key and 'Macrokeys'
		), HOTKEY_SEPERATOR)
		local hotkeys = table.concat(Array.append({},
			args.hotkey and CustomBuilding._hotkeys(args.hotkey, args.hotkey2),
			args.macro_key and CustomBuilding._hotkeys(args.macro_key, args.macro_key2)
		), HOTKEY_SEPERATOR)
		return {Cell{name = hotkeyName, children = {hotkeys}}}
	elseif id == 'builds' then
		return {
			Cell{name = 'Builds', children = caller:_getBuildsOrUnlocksDisplay(args.builds)},
		}
	elseif id == 'unlocks' then
		return {
			Cell{name = 'Unlocks', children = caller:_getBuildsOrUnlocksDisplay(args.unlocks)},
			Cell{name = 'Supply Gained', children = Array.parseCommaSeparatedString(args.supply_gained)},
			Cell{name = 'Power Gained', children = Array.parseCommaSeparatedString(args.power_gained)},
		}
	elseif id == 'defense' then
		return {
			Cell{name = 'Defense', children = {caller:_getDefenseDisplay()}},
			Cell{name = 'Attributes', children = {caller:_displayCsvAsPageCsv(args.armor_type)}}
		}
	elseif id == 'attack' then return {}
	end
	return widgets
end

---@param args table
---@return string
function CustomBuilding:nameDisplay(args)
	local factionIcon = Faction.Icon{size = 'large', faction = self.faction or Faction.defaultFaction}
	factionIcon = factionIcon and (factionIcon .. '&nbsp;') or ''

	return factionIcon .. (args.name or self.pagename)
end

---@param args table
---@return string?
function CustomBuilding:subHeaderDisplay(args)
	local subfactionData = Array.parseCommaSeparatedString(args.subfaction)

	if Table.includes(subfactionData, '1v1') then
		return tostring(mw.html.create('span')
			:css('font-size', '90%')
			:wikitext(Abbreviation.make{text = 'Standard', title = 'This is part of Head to Head 1v1. '
				.. 'It might also be part of certain Hero rosters in Team Mayhem or Co-op.'})
		)
	end

	local parts = Array.map(self:_parseSubfactionData(subfactionData), function(subfactionElement)
		if Logic.isEmpty(subfactionElement[2]) or not GAME_MODE_ICON[string.lower(subfactionElement[1])] then return end
		return Icon.makeIcon{iconName = GAME_MODE_ICON[string.lower(subfactionElement[1])], size = '100%'} .. ' '
			.. self:_displayCsvAsPageCsv(subfactionElement[2], ';')
	end)

	return tostring(mw.html.create('span')
		:css('font-size', '90%')
		:wikitext(table.concat(parts, '<br>'))
	)
end

---@return string?
function CustomBuilding:_energyDisplay()
	local energy = tonumber(self.args.energy) or 0
	local maxEnergy = tonumber(self.args.max_energy) or 0
	if energy == 0 and maxEnergy == 0 then return end

	local gainRate = tonumber(self.args.energy_rate)

	return table.concat({
		ICON_ENERGY .. ' ' .. energy,
		'/' .. (maxEnergy == 0 and '?' or maxEnergy),
		gainRate and (' (+' .. gainRate .. '/s)') or Abbreviation.make{text = '+ varies', title = self.args.energy_desc},
	})
end

---@param hotkey1 string?
---@param hotkey2 string?
---@return string?
function CustomBuilding._hotkeys(hotkey1, hotkey2)
	if String.isEmpty(hotkey1) then return end
	if String.isEmpty(hotkey2) then
		return Hotkeys.hotkey{hotkey = hotkey1}
	end
	return Hotkeys.hotkey2{hotkey1 = hotkey1, hotkey2 = hotkey2, seperator = 'plus'}
end

---@param inputString string?
---@return string[]
function CustomBuilding:_getBuildsOrUnlocksDisplay(inputString)
	if not Table.includes(Array.parseCommaSeparatedString(self.args.subfaction) or {}, '1v1') then
		return self:_csvToPageList(inputString)
	end

	return Array.map(Array.parseCommaSeparatedString(inputString), function(csvValue)
		local entity = mw.ext.LiquipediaDB.lpdb('datapoint', {
			conditions = '([[type::Unit]] OR [[type::Hero]] OR [[type::building]] OR '
				.. '[[type::Ability]] OR [[type::Trait]] OR [[type::Spell]] OR [[type::Upgrade]])'
				.. ' AND [[pagename::' .. string.gsub(csvValue, ' ', '_') .. ']]',
			limit = 1,
		})[1] or {}

		if type(entity) ~= 'table' or Logic.isEmpty(entity) then return end

		local extraData = entity.extradata or {}

		if Table.includes(extraData.subfaction or {}, '1v1') then
			return Page.makeInternalLink({}, entity.name, entity.pagename)
		end
	end)
end

---@return string?
function CustomBuilding:_getDefenseDisplay()
	local args = self.args
	local health = tonumber(args.health)
	local extraHealth = health and tonumber(args.extra_health)
	local armor = tonumber(args.armor)

	return table.concat(Array.append({},
		ICON_HP,
		health or 0,
		extraHealth and ('(+' .. extraHealth .. ')') or nil,
		ICON_ARMOR,
		armor or 0
	), '&nbsp;')
end

---@param args table
---@return string[]
function CustomBuilding:getWikiCategories(args)
	local factionName = Faction.toName(self.faction)
	return Array.append({},
		factionName and (factionName .. ' Buildings') or nil,
		args.informationType == CREEP and 'Camps' or nil
	)
end

---@param args table
function CustomBuilding:setLpdbData(args)
	mw.ext.LiquipediaDB.lpdb_datapoint('building_' .. self.pagename, {
		name = args.name or self.pagename,
		type = (args.informationType or 'building'):lower(),
		information = self.faction,
		image = args.image,
		imagedark = args.imagedark,
		extradata = mw.ext.LiquipediaDB.lpdb_create_json{
			deprecated = args.deprecated or '',
			introduced = args.introduced or '',
			subfaction = Array.parseCommaSeparatedString(args.subfaction),
			size = tonumber(args.size),
			sight = tonumber(args.sight),
			luminite = tonumber(args.luminite),
			totalluminite = tonumber(args.totalluminite),
			therium = tonumber(args.therium),
			totaltherium = tonumber(args.totaltherium),
			supply = tonumber(args.supply),
			totalsupply = tonumber(args.totalsupply),
			animus = tonumber(args.animus),
			totalanimus = tonumber(args.totalanimus),
			power = tonumber(args.power),
			totalpower = tonumber(args.totalpower),
			buildtime = tonumber(args.buildtime),
			totalbuildtime = tonumber(args.totalbuildtime),
			techrequirement = Array.parseCommaSeparatedString(args.tech_requirement),
			buildingrequirement = Array.parseCommaSeparatedString(args.building_requirement),
			builds = Array.parseCommaSeparatedString(args.builds),
			unlocks = Array.parseCommaSeparatedString(args.unlocks),
			passive = Array.parseCommaSeparatedString(args.passive),
			armortypes = Array.parseCommaSeparatedString(args.armor_types),
			upgradesto = Array.parseCommaSeparatedString(args.upgrades_to),
			hotkey = args.hotkey,
			hotkey2 = args.hotkey2,
			macrokey = args.macro_key,
			macrokey2 = args.macro_key2,
			health = tonumber(args.health),
			armor = tonumber(args.armor),
			energy = tonumber(args.energy),
			energyrate = tonumber(args.energy_rate),
			energydesc = args.energy_desc,
			--extradata for creep camps
			startlevel = tonumber(args.start_level),
			respawn = tonumber(args.respawn),
			creeps = Array.parseCommaSeparatedString(args.creeps),
			capturepoint = args.capture_point,
			globalbuff = args.global_buff,
		},
	})
end

---@param data string[]
---@return string[]
function CustomBuilding:_parseSubfactionData(data)
	local parsedElements = Array.map(data, function(dataElement)
		return Array.parseCommaSeparatedString(dataElement, ':')
	end)

	return Array.sortBy(parsedElements, function(element)
		return Array.indexOf(SORT_TABLE, function(sortElement)
			return sortElement == string.lower(element[1])
		end)
	end)
end

---@param inputString string?
---@param sep string?
---@return string[]
function CustomBuilding:_csvToPageList(inputString, sep)
	return Array.map(Array.parseCommaSeparatedString(inputString, sep), function(value)
		return Page.makeInternalLink(value)
	end)
end

---@param input string?
---@param sep string?
---@return string
function CustomBuilding:_displayCsvAsPageCsv(input, sep)
	return table.concat(self:_csvToPageList(input, sep), ', ')
end

---@param key string
function CustomBuilding:_processPatchFromId(key)
	local args = self.args
	local input = Table.extract(args, key)
	if String.isEmpty(input) then return end

	local patches = mw.ext.LiquipediaDB.lpdb('datapoint', {
		conditions = '[[type::patch]]',
		limit = 5000,
	})

	args[key] = (Array.filter(patches, function(patch)
		return String.endsWith(patch.pagename, '/' .. input)
	end)[1] or {}).pagename
	assert(args[key], 'Invalid patch "' .. input .. '"')

	args[key .. 'Display'] = Page.makeInternalLink(input, args[key])
end

---@param patch string?
---@return VNode?
function CustomBuilding._deprecatedWarning(patch)
	if not patch then return end

	return WarningBox{text = 'This has been removed with Patch ' .. patch}
end

---@param id string
---@param widgets Renderable[]
---@return Renderable[]
function CustomBuilding:_parseForCreeps(id, widgets)
	local args = self.args
	local startLevel = args.start_level == '1' and args.start_level or
		args.start_level and "'''" .. args.start_level .. "'''"
	local creeps = {}
	Array.forEach(Array.parseCommaSeparatedString(args.creeps), function(creep)
		local unit = mw.ext.LiquipediaDB.lpdb('datapoint', {
			conditions = '[[information::n]] AND [[type::Unit]] AND [[name::' .. creep .. ']]',
			limit = 1,
		})[1] or {}
		Array.appendWith(creeps, unit)
	end)

	if id ~= 'custom' then return {} end

	return {
		Cell{name = 'Start Level', children = {startLevel}},
		Cell{name = 'Defenders', children = {self._displayCreepDefenders(creeps)}},
		Cell{name = 'Respawn', children = {args.respawn and args.respawn .. 's'}},
		Title{children = 'Tower Rewards'},
		Cell{name = 'Capture Point', children = {args.capture_point}},
		Cell{name = 'Global Buff', children = {args.global_buff}},
	}
end

---@param creeps table
---@return string
function CustomBuilding._displayCreepDefenders(creeps)
	local display = {}
	local groupedCreeps = Array.groupBy(creeps, function(creep) return creep.name end)

	Array.forEach(groupedCreeps, function(group)
		local bounty = CostDisplay.run{
			luminite = group[1].extradata.bountyluminite or 0,
			therium = group[1].extradata.bountytherium or 0,
		}
		Array.appendWith(display,
			Page.makeInternalLink(group[1].name) ..
			(bounty and (' (' .. bounty .. ')') or '') ..
			(#group > 1 and (' x' .. #group) or ''))
	end)

	return table.concat(display, '<br>')
end

return CustomBuilding
