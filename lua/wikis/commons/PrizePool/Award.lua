---
-- @Liquipedia
-- page=Module:PrizePool/Award
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Class = Lua.import('Module:Class')
local Json = Lua.import('Module:Json')
local Logic = Lua.import('Module:Logic')
local String = Lua.import('Module:StringUtils')
local Template = Lua.import('Module:Template')

local BasePrizePool = Lua.import('Module:PrizePool/Base')
local Placement = Lua.import('Module:PrizePool/Award/Placement')

local Opponent = Lua.import('Module:Opponent/Custom')

local AwardCell = Lua.import('Module:Features/PrizePool/Components/AwardCell')

--- @class AwardPrizePool: BasePrizePool
--- @operator call(...): AwardPrizePool
local AwardPrizePool = Class.new(BasePrizePool)

---@param args table
function AwardPrizePool:readPlacements(args)
	local numberOfParticipants = 0
	self.placements = Array.mapIndexes(function(placementIndex)
		if not args[placementIndex] then
			return
		end

		local placementInput = Json.parseIfString(args[placementIndex])
		if not placementInput.award then
			return
		end

		local placement = Placement(placementInput, self):create(placementInput.award)
		placement.previousTotalNumberOfParticipants = numberOfParticipants
		numberOfParticipants = numberOfParticipants + #placement.opponents
		placement.currentTotalNumberOfParticipants = numberOfParticipants

		return placement
	end)
end

---@protected
---@param placement AwardPlacement
---@return VNode
function AwardPrizePool:placeOrAwardCell(placement)
	local references
	if Logic.isNotEmpty(placement.references) then
		local frame = mw.getCurrentFrame()
		references = Array.map(placement.references, function (reference)
			return {name = reference.name, content = Template.safeExpand(frame, 'Cite web', reference)}
		end)
	end

	return AwardCell{
		award = placement.award,
		references = references,
		rowspan = #placement.opponents,
	}
end

---@protected
---@param placement AwardPlacement
---@return boolean
function AwardPrizePool:applyCollapseAfter(placement)
	return (placement.previousTotalNumberOfParticipants + 1) > self.options.collapseAfter
end

---@protected
---@return {opentext: string, closetext: string}?
function AwardPrizePool:_collapseText()
	return {opentext = 'Show more Awards', closetext = 'Show less Awards'}
end

-- Get the lpdbObjectName depending on opponenttype
---@param lpdbEntry placement
---@param prizePoolIndex integer|string
---@param lpdbPrefix string?
---@return string
function AwardPrizePool:_lpdbObjectName(lpdbEntry, prizePoolIndex, lpdbPrefix)
	local objectName = 'award'
	if String.isNotEmpty(lpdbPrefix) then
		objectName = objectName .. '_' .. lpdbPrefix
	end

	-- Append the award name in case there is a participant who gets several awards
	objectName = objectName .. '_' .. lpdbEntry.extradata.award

	if lpdbEntry.opponenttype == Opponent.team then
		return objectName .. '_' .. mw.ustring.lower(lpdbEntry.participant)
	end

	-- for non team opponents the pagename can be case sensitive
	-- so objectname needs to be case sensitive to avoid edge cases
	return objectName .. prizePoolIndex .. '_' .. lpdbEntry.participant
end

return AwardPrizePool
