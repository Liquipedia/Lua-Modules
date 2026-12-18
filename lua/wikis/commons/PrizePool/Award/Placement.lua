---
-- @Liquipedia
-- page=Module:PrizePool/Award/Placement
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Class = Lua.import('Module:Class')
local Json = Lua.import('Module:Json')
local Logic = Lua.import('Module:Logic')
local Table = Lua.import('Module:Table')
local TeamTemplate = Lua.import('Module:TeamTemplate')

local BasePlacement = Lua.import('Module:PrizePool/Placement/Base')
local PrizePoolTypes = Lua.import('Module:Features/PrizePool/Types')
local PrizeType = PrizePoolTypes.PrizeType

local Opponent = Lua.import('Module:Opponent/Custom')

local _tbd_index = 0

--- An AwardPlacement is a set of opponents who all share the same award in the tournament.
--- Its input is generally a table created by `Template:Slot`.
--- @class AwardPlacement: BasePlacement
--- @operator call(...): AwardPlacement
--- @field parent AwardPrizePool
--- @field previousTotalNumberOfParticipants integer
--- @field currentTotalNumberOfParticipants integer
--- @field references table[]?
local AwardPlacement = Class.new(BasePlacement)

--- @param award string Award of this slot/placement
--- @return self
function AwardPlacement:create(award)
	self.award = award
	self.count = tonumber(self.args.count)
	self.opponents = self:parseOpponents(self.args)
	self.count = self.count or math.max(#self.opponents, 1)
	self.references = Logic.nilIfEmpty(Json.parseStringified(self.args.references))

	return self
end

--- No additionalData for awards so return empty table
---@param args table
---@return {}
function AwardPlacement:readAdditionalData(args)
	return {}
end

---@param ... string|number
---@return placement[]
function AwardPlacement:_getLpdbData(...)
	local entries = {}
	for _, opponent in ipairs(self.opponents) do
		local participant, image, imageDark, players
		local opponentType = opponent.opponentData.type

		if opponentType == Opponent.team then
			local teamTemplate = TeamTemplate.getRawOrNil(opponent.opponentData.template) or {}

			participant = teamTemplate.page or ''
			if self.parent.options.resolveRedirect then
				participant = mw.ext.TeamLiquidIntegration.resolve_redirect(participant)
			end

			image = teamTemplate.image
			imageDark = teamTemplate.imagedark
		elseif opponentType == Opponent.solo then
			participant = Opponent.toName(opponent.opponentData)
			local p1 = opponent.opponentData.players[1]
			players = {p1 = p1.pageName, p1dn = p1.displayName, p1flag = p1.flag, p1team = p1.team}
		else
			participant = Opponent.toName(opponent.opponentData)
		end

		local prizeMoney = tonumber(self:getPrizeRewardForOpponent(opponent, PrizeType.BASE_CURRENCY .. 1)) or 0
		local pointsReward = self:getPrizeRewardForOpponent(opponent, PrizeType.POINTS .. 1)
		local pointsReward2 = self:getPrizeRewardForOpponent(opponent, PrizeType.POINTS .. 2)
		local lpdbData = {
			date = opponent.date,
			prizemoney = prizeMoney,
			individualprizemoney = Opponent.typeIsParty(opponentType) and (prizeMoney / Opponent.partySize(opponentType)) or 0,
			mode = 'award_individual',
			weight = 0,
			extradata = {
				award = self.award,
				prizepoints = tostring(pointsReward or ''),
				prizepoints2 = tostring(pointsReward2 or ''),
				-- legacy
				participantteam = (opponentType == Opponent.solo and players.p1team)
									and Opponent.toName{template = players.p1team, type = 'team', extradata = {}}
									or nil,
				references = (#self.opponents > 1 and self.references ~= nil)
					--[[
					Directly inserting self.references to extradata fails with circular reference error from PHP
					when there are more than 1 opponents in this award placement. To work around this issue,
					we have to deep copy self.references.

					See https://github.com/Liquipedia/Lua-Modules/pull/8110.
					]]
					and Table.deepCopy(self.references)
					or self.references,
			},
			-- TODO: We need to create additional LPDB Field for Points struct (json?)

			-- legacy
			image = image,
			imagedark = imageDark,
			participant = participant,
			participantlink = Opponent.toName(opponent.opponentData),
			participantflag = opponentType == Opponent.solo and players.p1flag or nil,
			participanttemplate = opponent.opponentData.template,
			players = players,
		}

		lpdbData = Table.mergeInto(lpdbData, Opponent.toLpdbStruct(opponent.opponentData))

		lpdbData.objectName = self.parent:_lpdbObjectName(lpdbData, ...)
		if Opponent.isTbd(opponent.opponentData) then
			_tbd_index = _tbd_index + 1
			lpdbData.objectName = lpdbData.objectName .. _tbd_index
		end

		if self.parent._lpdbInjector then
			lpdbData = self.parent._lpdbInjector:adjust(lpdbData, self, opponent)
		end

		local adjustLpdbData = self.parent.customConfig.adjustLpdbData
		if adjustLpdbData then
			adjustLpdbData(lpdbData, self:view(), self:opponentView(opponent), self.parent:view())
		end

		table.insert(entries, lpdbData)
	end

	return entries
end

return AwardPlacement
