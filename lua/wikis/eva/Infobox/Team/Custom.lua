---
-- @Liquipedia
-- page=Module:Infobox/Team/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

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
		table.insert(widgets, Cell{name = 'Arena', children = {
			CustomTeam._createArena(args.arena, args.arenacountry),
			CustomTeam._createArena(args.arena2, args.arenacountry2),
		}})
	end

	return widgets
end

---@param arena string?
---@param country string?
---@return string?
function CustomTeam._createArena(arena, country)
	if String.isEmpty(arena) then
		return
	end

	if String.isEmpty(country) then
		return arena
	end

	return Flags.Icon{flag = country, shouldLink = true} .. '&nbsp;' .. arena
end

---@return VNode?
function CustomTeam:createBottomContent()
	return UpcomingTournaments.team{name = self.teamTemplate.templatename}
end

---@param lpdbData table
---@param args table
---@return table
function CustomTeam:addToLpdb(lpdbData, args)
	lpdbData.extradata.arena = args.arena
	lpdbData.extradata.arenacountry = args.arenacountry
	lpdbData.extradata.arena2 = args.arena2
	lpdbData.extradata.arenacountry2 = args.arenacountry2

	return lpdbData
end

return CustomTeam
