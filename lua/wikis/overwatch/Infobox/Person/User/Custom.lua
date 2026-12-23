---
-- @Liquipedia
-- page=Module:Infobox/Person/User/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local CharacterIcon = Lua.import('Module:CharacterIcon')
local CharacterNames = Lua.import('Module:CharacterNames', {loadData = true})
local Class = Lua.import('Module:Class')
local String = Lua.import('Module:StringUtils')

local Injector = Lua.import('Module:Widget/Injector')
local User = Lua.import('Module:Infobox/Person/User')

local Widgets = Lua.import('Module:Widget/All')
local Cell = Widgets.Cell
local Title = Widgets.Title
local Center = Widgets.Center

local SIZE_HERO = '25x25px'

---@class OverwatchInfoboxUser: InfoboxUser
---@operator call(Frame): OverwatchInfoboxUser
local CustomUser = Class.new(User)

---@class OverwatchInfoboxUserWidgetInjector: WidgetInjector
---@operator call(OverwatchInfoboxUser): OverwatchInfoboxUserWidgetInjector
---@field caller OverwatchInfoboxUser
local CustomInjector = Class.new(Injector)

---@param frame Frame
---@return VNode
function CustomUser.run(frame)
	local user = CustomUser(frame)
	user:setWidgetInjector(CustomInjector(user))

	user.args.informationType = user.args.informationType or 'User'

	return user:createInfobox()
end

---@param id string
---@param widgets Renderable[]
---@return Renderable[]
function CustomInjector:parse(id, widgets)
	local args = self.caller.args

	if id == 'custom' then
		self.caller:addCustomCells(widgets)
	elseif
		id == 'history' and
		not (String.isEmpty(args.team_history) and String.isEmpty(args.clan_history))
	then
		return {
			Title{children = 'History' },
			Center{children = {args.team_history}},
			Center{children = {args.clan_history}},
		}
	end
	return widgets
end

---@param widgets Renderable[]
---@return Renderable[]
function CustomUser:addCustomCells(widgets)
	local args = self.args

	Array.appendWith(widgets,
		Cell{name = 'Gender', children = {args.gender}},
		Cell{name = 'Languages', children = {args.languages}},
		Cell{name = 'BattleTag', children = {args.battletag}},
		Cell{name = 'Main Hero', children = {self:_getHeroes()}},
		Cell{name = 'Favorite players', children = self:_getArgsfromBaseDefault('fav-player', 'fav-players')},
		Cell{name = 'Favorite casters', children = self:_getArgsfromBaseDefault('fav-caster', 'fav-casters')},
		Cell{name = 'Favorite teams', children = {args['fav-teams']}}
)

	if not String.isEmpty(args['fav-team-1']) then
		table.insert(widgets, Title{children = 'Favorite teams'})
		table.insert(widgets, Center{children = self:_getFavouriteTeams()})
	end

	if not String.isEmpty(args.s1high) then
		table.insert(widgets, Title{children = '[[Leaderboards|Skill Ratings]]'})
	end

	local index = 1
	while not String.isEmpty(args['s' .. index .. 'high']) do
		local display = args['s' .. index .. 'high']
		if not String.isEmpty(args['s' .. index .. 'final']) then
			display = display .. '&nbsp;<small>(Final: ' .. args['s' .. index .. 'final'] .. ')</small>'
		end
		table.insert(widgets, Cell{name = 'Season ' .. index, children = {display}})
		index = index + 1
	end

	table.insert(widgets, Cell{name = 'National teams', children = {args['nationalteams']}})

	return widgets
end

---@return string
function CustomUser:_getHeroes()
	local icons = Array.map(self:getAllArgsForBase(self.args, 'hero'), function(hero)
		return CharacterIcon.Icon{character = CharacterNames[hero:lower()], size = SIZE_HERO}
	end)

	return table.concat(icons, '&nbsp;')
end

return CustomUser
