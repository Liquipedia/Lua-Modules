---
-- @Liquipedia
-- page=Module:Features/InfoCard/Custom
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Arguments = Lua.import('Module:Arguments')
local Buildtime = Lua.import('Module:Buildtime', {loadData = true})
local Faction = Lua.import('Module:Faction')
local Gas = Lua.import('Module:Gas', {loadData = true})
local Hotkey = Lua.import('Module:Hotkey')
local Logic = Lua.import('Module:Logic')
local Supply = Lua.import('Module:Supply', {loadData = true})

local Image = Lua.import('Module:Widget/Image/Icon/Image')
local Link = Lua.import('Module:Widget/Basic/Link')

local Controller = Lua.import('Module:Features/InfoCard/Controller')

---@type InfoCardDataField[]
local DATA_FIELDS = {
	{
		key = 'caster',
		displayKey = 'Caster:',
		displayItem = function(args, input, casterIndex)
			local display = args['caster' .. casterIndex] or (casterIndex == 1 and args.casterdn) or nil
			return Link{link = input, children = display}
		end,
	},
	{
		key = 'min',
		displayKey = Image{imageLight = 'Minerals.gif', link = 'Minerals', verticalAlignment = 'baseline'},
	},
	{key = 'gas', displayKeyFunction = function(args) return Gas[args.faction] end},
	{key = 'supply', displayKeyFunction = function(args) return Supply[args.faction] end},
	{key = 'duration', displayKeyFunction = function(args)
		if args.cardType == 'Upgrade' then
			return Buildtime[args.faction]
		end
		return {Link{link = 'Game Speed', children = 'Duration'}, ':'}
	end},
	{key = 'solarite', displayKey = 'Solarite:'},
	{key = 'energy', displayKey = Image{imageLight = 'EnergyIcon.gif', link = 'Energy'}},
	{key = 'range', displayKey = {Link{link = 'Range'}, ':'}},
	{key = 'cooldown', displayKey = {Link{link = 'Cooldown'}, ':'}},
	{key = 'effect-radius', displayKey = 'Radius:'},
	{key = 'damage', displayKey = 'Damage:'},
	{
		key = 'hotkey',
		displayKey = {Link{link = 'Hotkeys per Race', children = 'Hotkey'}, ':'},
		displayItem = function(args, input, index) return Hotkey.hotkey{hotkey = input} end,
	},
	{key = 'zerg', displayKey = Image{imageLight = 'Minimap research zerg.png', link = ''}},
	{key = 'protoss', displayKey = Image{imageLight = 'Minimap research protoss.png', link = ''}},
	{
		key = 'researched_from',
		displayKey = 'Researched from:',
		displayItem = function(args, input, index)
			local display = args['alt_researched_from' .. index] or (index == 1 and args.alt_researched_from) or nil
			return Link{link = input, children = display}
		end,
	},
	{key = 'requires', displayKey = 'Requires:'},
}

local CustomInfoCard = {}

---@param frame Frame
---@return VNode
function CustomInfoCard.run(frame)
	local args = Arguments.getArgs(frame)

	args.faction = Faction.read(args.faction or args.race)

	if args.cardType == 'Upgrade' and not Logic.readBool(args['no-cat']) then
		mw.ext.TeamLiquidIntegration.add_category('Upgrades')
		if args.faction then
			mw.ext.TeamLiquidIntegration.add_category(Faction.toName(args.faction) .. ' Upgrades')
		end
	end

	args.faction = args.faction or Faction.read('t')

	return Controller.run({
		dataFields = DATA_FIELDS,
		dataFieldsInDescription = true,
		headerClasses = function()
			return {Faction.bgClass(args.faction)}
		end,
	}, args)
end

return CustomInfoCard
