---
-- @Liquipedia
-- page=Module:MatchTicker/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Arguments = Lua.import('Module:Arguments')
local Array = Lua.import('Module:Array')
local FilterButtonsUtil = Lua.import('Module:FilterButtons/Util')
local FilterConfig = Lua.import('Module:FilterButtons/Config')
local Logic = Lua.import('Module:Logic')
local Table = Lua.import('Module:Table')

local MatchTicker = Lua.import('Module:MatchTicker/Controller')
local InfoboxHeader = Lua.import('Module:Widget/Infobox/Header')

local CustomMatchTicker = {}

local DEFAULT_FILTER_GROUP_PREFIX = 'filterbuttons'
-- Sent by FilterButtons.js for a filter popover category with nothing selected
local NOTHING_SELECTED = 'none'
local GENERAL_TIER_TYPE = FilterButtonsUtil.GENERAL_TIER_TYPE

---Entry point for display on the main page
---@param frame Frame|table|nil
---@return Renderable?
function CustomMatchTicker.mainPage(frame)
	local args = Arguments.getArgs(frame)

	local filterGroupPrefix = args.filterGroupPrefix or DEFAULT_FILTER_GROUP_PREFIX
	---@param filterName string
	---@return string?
	local function getFilterValue(filterName)
		return args[filterGroupPrefix .. '-' .. filterName]
	end

	args.tiers = getFilterValue('liquipediatier')
	if args.tiers == 'curated' then
		args.tiers = nil
		args.featuredOnly = true
	end

	args.tiertypes = getFilterValue('liquipediatiertype')
	local offersGeneralTierType = Array.any(FilterConfig.categories, function(category)
		return category.name == 'liquipediatiertype' and category.defaultItem == GENERAL_TIER_TYPE
	end)
	if args.tiertypes and offersGeneralTierType then
		local tierTypes = Array.parseCommaSeparatedString(args.tiertypes)
		args.emptyTierType = Table.includes(tierTypes, GENERAL_TIER_TYPE)
		args.tiertypes = Logic.nilIfEmpty(table.concat(Array.filter(tierTypes, function(tierType)
			return tierType ~= GENERAL_TIER_TYPE
		end), ','))
	end
	args.regions = getFilterValue('region')
	args.games = getFilterValue('game')
	args.noMatches = Array.any(FilterConfig.categories, function(category)
		return getFilterValue(category.name) == NOTHING_SELECTED
	end)

	if args.type == 'upcoming' then
		return MatchTicker.makeMatchTicker(Table.merge(args, {ongoing = true, upcoming = true}))
	elseif args.type == 'recent' then
		return MatchTicker.makeMatchTicker(Table.merge(args, {recent = true}))
	end
end

---Entry point for display on player pages
---Upcoming and ongoing matches are now automatically displayed via the entity match ticker
---@param frame Frame|table|nil
---@return Renderable?
function CustomMatchTicker.player(frame)
	local args = Arguments.getArgs(frame)
	args.player = args.player or mw.title.getCurrentTitle().text
	return CustomMatchTicker.recent(args)
end

---Displays recent matches for a player or team.
---@param args table
---@return Renderable?
function CustomMatchTicker.recent(args)
	--adjusting args
	args.infoboxClass = Logic.nilOr(Logic.readBoolOrNil(args.infoboxClass), true)
	args.recent = true
	args.limit = args.limit or args.recentLimit or 5
	args.header = InfoboxHeader{name = 'Recent Matches', displayButtons = false}

	return MatchTicker.makeMatchTicker(args)
end

return CustomMatchTicker
