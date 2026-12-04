---
-- @Liquipedia
-- page=Module:Infobox/Team/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Class = Lua.import('Module:Class')
local Flags = Lua.import('Module:Flags')
local Injector = Lua.import('Module:Widget/Injector')
local String = Lua.import('Module:StringUtils')
local Team = Lua.import('Module:Infobox/Team')
local UpcomingTournaments = Lua.import('Module:Infobox/Extension/UpcomingTournaments')

local Widgets = Lua.import('Module:Widget/All')
local Cell = Widgets.Cell

---@class EVAInfoboxTeam: InfoboxTeam
---@operator call(Frame): EVAInfoboxTeam
local CustomTeam = Class.new(Team)

---@class EVAInfoboxTeamWidgetInjector: WidgetInjector
---@field caller EVAInfoboxTeam
local CustomInjector = Class.new(Injector)

---@param frame Frame
---@return VNode
function CustomTeam.run(frame)
	local team = CustomTeam(frame)
	team:setWidgetInjector(CustomInjector(team))

	return team:createInfobox()
end

---@param id string
---@param widgets Renderable[]
---@return Renderable[]
function CustomInjector:parse(id, widgets)
	local args = self.caller.args

	-- EVA is played in arenas: the city where the team plays can differ
	-- from the location of the organisation (e.g. a Danish org playing in Troyes)
	if id == 'region' then
		table.insert(widgets, Cell{name = 'Arena', children = Array.map(self.caller:_getArenaData(args), function(arenaData)
			return Flags.Icon{flag = arenaData.country, shouldLink = true} .. '&nbsp;' .. arenaData.arena
		end)})
	end

	return widgets
end

---@param args table
---@return {country: string, arena: string}[]
function CustomTeam:_getArenaData(args)
	local countries = self:getAllArgsForBase(args, 'arenacountry')

	return Array.map(self:getAllArgsForBase(args, 'arena'), function(arena, arenaIndex)
		local suffix = arenaIndex == 1 and '' or arenaIndex
		local country = countries[arenaIndex]
		if String.isEmpty(country) then
			return
		end

		-- normalize country input
		country = Flags.CountryCode{flag = country}
		assert(String.isNotEmpty(country), 'Invalid input in "arenacountry' .. suffix .. '"')

		return {country = country, arena = arena}
	end)
end

---@return VNode?
function CustomTeam:createBottomContent()
	return UpcomingTournaments.team{name = self.teamTemplate.templatename}
end

---@param lpdbData table
---@param args table
---@return table
function CustomTeam:addToLpdb(lpdbData, args)
	lpdbData.extradata.arena = self:_getArenaData(args)

	return lpdbData
end

return CustomTeam
