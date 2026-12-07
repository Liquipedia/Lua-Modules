---
-- @Liquipedia
-- page=Module:Infobox/Unit/Champion/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local CharacterWinLoss = Lua.import('Module:CharacterWinLoss')
local Class = Lua.import('Module:Class')
local DisplayIcon = Lua.import('Module:DisplayIcon')
local Math = Lua.import('Module:MathUtil')
local Namespace = Lua.import('Module:Namespace')
local String = Lua.import('Module:StringUtils')

local Injector = Lua.import('Module:Widget/Injector')
local Unit = Lua.import('Module:Infobox/Unit')

local Widgets = Lua.import('Module:Widget/All')
local Breakdown = Widgets.Breakdown
local Cell = Widgets.Cell
local Center = Widgets.Center
local Header = Widgets.Header
local Title = Widgets.Title

---@class WildRiftUnitInfobox: UnitInfobox
local CustomChampion = Class.new(Unit)
local CustomInjector = Class.new(Injector)

local BLUE_MOTES_ICON = '[[File:Blue Motes icon.png|20px|Blue Motes|link=Blue Motes]]'
local WILD_CORES_ICON = '[[File:Wild Cores icon.png|20px|Wild Cores|link=Wild Cores]]'

---@param frame Frame
---@return VNode
function CustomChampion.run(frame)
	local unit = CustomChampion(frame)
	unit:setWidgetInjector(CustomInjector(unit))
	unit.args.informationType = 'Champion'
	return unit:createInfobox()
end

---@param id string
---@param widgets Renderable[]
---@return Renderable[]
function CustomInjector:parse(id, widgets)
	local args = self.caller.args
	if id == 'header' then
		return {
			Header{
				name = args.championname,
				subHeader = args.title,
				image = args.image,
				imageDefault = args.default,
				imageDark = args.imagedark or args.imagedarkmode,
				imageDefaultDark = args.defaultdark or args.defaultdarkmode,
			},
		}
	elseif id == 'caption' then
		table.insert(widgets, Center{children = {args.quote}})
	elseif id == 'type' then
		local toBreakDownCell = function(key, title, dataModule)
			if String.isEmpty(args[key]) then return end
			return '<b>' .. title .. '</b><br>' .. DisplayIcon.run{data = 'Module:' .. dataModule, icon = args[key]}
		end
		local breakDownContents = Array.append({},
			toBreakDownCell('region', 'Region', 'RegionIcon'),
			toBreakDownCell('primaryrole', 'Primary Role', 'ClassIcon'),
			toBreakDownCell('secondaryrole', 'Secondary Role', 'ClassIcon')
		)
		return {
			Breakdown{classes = {'infobox-center'}, children = breakDownContents},
			Cell{name = 'Real Name', children = {args.realname}},
		}
	elseif id == 'cost' then
		local cost = Array.append({},
			String.isNotEmpty(args.costbe) and (args.costbe .. ' ' .. BLUE_MOTES_ICON) or nil,
			String.isNotEmpty(args.costrp ) and (args.costrp .. ' ' .. WILD_CORES_ICON) or nil
		)
		return {
			Cell{name = 'Price', children = {table.concat(cost, '&emsp;&ensp;')}},
		}
	elseif id == 'custom' then
		return self.caller:getCustomCells(widgets)
	end

	return widgets
end

---@param widgets Renderable[]
---@return Renderable[]
function CustomChampion:getCustomCells(widgets)
	local args = self.args
	Array.appendWith(
		widgets,
		Cell{name = 'Resource Bar', children = {args.secondarybar}},
		Cell{name = 'Secondary Bar', children = {args.secondarybar1}},
		Cell{name = 'Secondary Attributes', children = {args.secondaryattributes1}},
		Cell{name = 'Release Date', children = {args.releasedate}}
	)

	if Array.any({'hp', 'hplvl', 'hpreg', 'hpreglvl'}, function(key) return String.isNotEmpty(args[key]) end) then
		table.insert(widgets, Title{children = 'Base Statistics'})
	end

	Array.appendWith(
		widgets,
		Cell{name = 'Health', children = {args.hp}},
		Cell{name = 'Health Regen', children = {args.hpreg}},
		Cell{name = 'Courage', children = {args.courage}},
		Cell{name = 'Rage', children = {args.rage}},
		Cell{name = 'Fury', children = {args.fury}},
		Cell{name = 'Heat', children = {args.heat}},
		Cell{name = 'Ferocity', children = {args.ferocity}},
		Cell{name = 'Bloodthirst', children = {args.bloodthirst}},
		Cell{name = 'Mana', children = {args.mana}},
		Cell{name = 'Mana Regen', children = {args.manareg}},
		Cell{name = 'Cooldown Reduction', children = {args.cdr}},
		Cell{name = 'Energy', children = {args.energy}},
		Cell{name = 'Energy Regen', children = {args.energyreg}},
		Cell{name = 'Attack Type', children = {args.attacktype}},
		Cell{name = 'Attack Damage', children = {args.damage}},
		Cell{name = 'Attack Speed', children = {args.attackspeed}},
		Cell{name = 'Attack Range', children = {args.attackrange}},
		Cell{name = 'Ability Power', children = {args.ap}},
		Cell{name = 'Armor', children = {args.armor}},
		Cell{name = 'Magic Resistance', children = {args.magicresistance}},
		Cell{name = 'Movement Speed', children = {args.movespeed}}
	)

	local wins, loses = CharacterWinLoss.run()
	if wins + loses == 0 then return widgets end

	local winPercentage = Math.round(wins * 100 / (wins + loses), 2)

	return Array.append(widgets,
		Title{children = 'Esports Statistics'},
		Cell{name = 'Win Rate', children = {wins .. 'W : ' .. loses .. 'L (' .. winPercentage .. '%)'}}
	)
end

---@param args table
---@return string[]
function CustomChampion:getWikiCategories(args)
	if not Namespace.isMain() then return {} end
	return Array.appendWith({'Champions'},
		String.isNotEmpty(args.attacktype) and (args.attacktype .. ' Champions') or nil,
		String.isNotEmpty(args.primaryrole) and (args.primaryrole .. ' Champions') or nil
	)
end

---@param args table
function CustomChampion:setLpdbData(args)
	local lpdbData = {
		type = 'hero',
		name = args.championname or self.pagename,
		information = args.primaryrole,
		image = args.image,
		date = args.releasedate,
		extradata = mw.ext.LiquipediaDB.lpdb_create_json{
			costbe = args.costbe,
			costrp = args.costrp,
		}
	}
	mw.ext.LiquipediaDB.lpdb_datapoint('hero_' .. (args.championname or self.pagename), lpdbData)
end

return CustomChampion
