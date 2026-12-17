---
-- @Liquipedia
-- page=Module:MatchGroup/Display/Helper
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')
local Date = Lua.import('Module:Date/Ext')
local Flags = Lua.import('Module:Flags')
local FnUtil = Lua.import('Module:FnUtil')
local I18n = Lua.import('Module:I18n')
local Image = Lua.import('Module:Image')
local Links = Lua.import('Module:Links')
local Logic = Lua.import('Module:Logic')
local Page = Lua.import('Module:Page')
local PlayerDisplay = Lua.import('Module:Player/Display')
local String = Lua.import('Module:StringUtils')
local Table = Lua.import('Module:Table')
local Template = Lua.import('Module:Template')
local TeamTemplate = Lua.import('Module:TeamTemplate')

local Info = Lua.import('Module:Info', {loadData = true})

local MatchUtil = Lua.import('Module:MatchGroup/Util/Match')
local Opponent = Lua.import('Module:Opponent/Custom')

local DisplayHelper = {}
local MATCH_LINK_PRIORITY = Lua.import('Module:Links/MatchPriorityGroups', {loadData = true})
local NONBREAKING_SPACE = '&nbsp;'

local Html = Lua.import('Module:Widget/Html')
local Link = Lua.import('Module:Widget/Basic/Link')
local ReferenceTag = Lua.import('Module:Widget/ReferenceTag')

---@param node Html
---@param opponent standardOpponent
---@return Html
function DisplayHelper.addOpponentHighlight(node, opponent)
	if Opponent.isTbd(opponent) then
		return node
	end
	return node
		:addClass('brkts-opponent-hover')
		:attr('aria-label', Opponent.toName(opponent))
end

---@generic T: HtmlNodeProps
---@param props T
---@param opponent standardOpponent?
---@return T
function DisplayHelper.addOpponentHighlightToProps(props, opponent)
	if not opponent or Opponent.isTbd(opponent) then
		return props
	end
	props.classes = props.classes or {}
	table.insert(props.classes, 'brkts-opponent-hover')

	props.attributes = props.attributes or {}
	props.attributes['aria-label'] = Opponent.toName(opponent)

	return props
end

-- Expands a header code by making a RPC call.
---@param headerCode string
---@return string[]
function DisplayHelper.expandHeaderCode(headerCode)
	headerCode = headerCode:gsub('$', '!')
	local args = mw.text.split(headerCode, '!')
	local response = I18n.translate('brkts-header-' .. args[2], {round = args[3]})
	return mw.text.split(response, ',')
end

--[[
Expands a header code or comma demlimited string into an array of header texts
of different lengths. Used for displaying different header texts depending on
the screen width.

Examples:
DisplayHelper.expandHeader('!ux!2') -- returns {'Upper Semi-Finals', 'UB SF'}
DisplayHelper.expandHeader('Qualified,Qual.,Q') -- returns {'Qualified', 'Qual.', 'Q'}
]]
---@param header string
---@return string[]
function DisplayHelper.expandHeader(header)
	local isCode = Table.includes({'$', '!'}, header:sub(1, 1))
	return isCode
		and DisplayHelper.expandHeaderCode(header)
		or mw.text.split(header, ',')
end

--[[
Determines whether a match summary popup shall be enabled for a match.

This is the default policy for Bracket and Matchlist. Wikis may specify a
different policy by setting props.matchHasDetails in the Bracket and Matchlist
components.
]]
---@param match MatchGroupUtilMatch
---@return boolean
function DisplayHelper.defaultMatchHasDetails(match)
	return match.dateIsExact
		or (match.timestamp and not Date.isDefaultTimestamp(match.timestamp))
		or Logic.isNotEmpty(match.vod)
		or Table.isNotEmpty(match.links)
		or Logic.isNotEmpty(match.comment)
		or Array.any(match.games, function(game)
			return MatchUtil.gameIsFilled(game) or Logic.isNotEmpty(game.vod)
		end)
		or Info.config.match2.matchPage
end

---Creates comments that describe substitute player(s) of the match.
---@param match table
---@return string[]
function DisplayHelper.createSubstitutesComment(match)
	local comment = {}
	Array.forEach(match.opponents, function(opponent)
		local substitutions = (opponent.extradata or {}).substitutions
		if Logic.isEmpty(substitutions) then
			return
		end
		---@cast substitutions MatchGroupInputSubstituteInformation[]

		Array.forEach(substitutions, function(substitution)
			if substitution.hideComment or Logic.isEmpty(substitution.substitute) then
				return
			end

			local subString = {}
			table.insert(subString, string.format('%s stands in',
				tostring(PlayerDisplay.InlinePlayer{player = substitution.substitute})
			))

			if Logic.isNotEmpty(substitution.player) then
				table.insert(subString, string.format('for %s',
					tostring(PlayerDisplay.InlinePlayer{player = substitution.player})
				))
			end

			if opponent.type == Opponent.team then
				local team = TeamTemplate.getRawOrNil(opponent.template)
				if team then
					table.insert(subString, string.format('on <b>%s</b>', Page.makeInternalLink(team.shortname, team.page)))
				end
			end

			if Table.isNotEmpty(substitution.games) then
				local gamesNoun = Logic.emptyOr(Info.config.match2.gameNoun, 'game') .. (#substitution.games > 1 and 's' or '')
				table.insert(subString, string.format('on %s %s', gamesNoun, mw.text.listToText(substitution.games)))
			end

			if String.isNotEmpty(substitution.reason) then
				table.insert(subString, string.format('due to %s', substitution.reason))
			end

			table.insert(
				comment,
				table.concat(subString, ' ') .. '.' .. DisplayHelper._createSubstituteReferences(substitution.references)
			)
		end)
	end)

	return comment
end

---@private
---@param references table[]?
---@return string
function DisplayHelper._createSubstituteReferences(references)
	if Logic.isEmpty(references) then
		return ''
	end
	---@cast references -nil
	local frame = mw.getCurrentFrame()
	return tostring(Html.Fragment{children = Array.map(references, function (reference)
		local refName = Table.extract(reference, 'name')
		return ReferenceTag{
			frame = frame,
			children = Template.safeExpand(frame, 'Cite web', reference),
			name = String.nilIfEmpty(refName)
		}
	end)})
end

---Creates display components for caster(s).
---@param casters {name: string?, displayName: string?, flag: string?}[]
---@return (string|VNode|nil)[]
function DisplayHelper.createCastersDisplay(casters)
	return Array.map(casters, function(caster)
		if not caster.name then
			return nil
		end

		local casterLink = Link{children = caster.displayName, link = caster.name}
		if not caster.flag then
			return casterLink
		end

		return Html.Fragment{children = {
			Flags.Icon{flag = caster.flag},
			NONBREAKING_SPACE,
			casterLink,
		}}
	end)
end

---Displays the map name and link, and the status of the match if it had an unusual status.
---@param game MatchGroupUtilGame
---@param config {noLink: boolean?}?
---@return string
function DisplayHelper.MapAndStatus(game, config)
	local mapText = DisplayHelper.Map(game, config)

	local walkoverType = (Array.find(game.opponents or {}, function(opponent)
		return opponent.status == 'FF'
			or opponent.status == 'DQ'
			or opponent.status == 'L'
	end) or {}).status

	if not walkoverType then return mapText end

	---@param walkoverDisplay string
	---@return string
	local toDisplay = function(walkoverDisplay)
		return mapText .. NONBREAKING_SPACE .. '<i>(' .. walkoverDisplay .. ')</i>'
	end

	if walkoverType == 'L' then
		return toDisplay('w/o')
	else
		return toDisplay(walkoverType:lower())
	end
end

---Displays the map name and map-mode.
---@param game MatchGroupUtilGame
---@param config {noLink: boolean?}?
---@return string
function DisplayHelper.MapAndMode(game, config)
	local MapModes = Lua.import('Module:MapModes')

	local mapText = DisplayHelper.Map(game, config)

	if Logic.isEmpty(game.mode) then
		return mapText
	end
	return MapModes.get{mode = game.mode} .. mapText
end

---Displays the map name and link.
---@param game MatchGroupUtilGame
---@param config {noLink: boolean?}?
---@return string
function DisplayHelper.Map(game, config)
	config = config or {}
	local mapText
	if game.map and game.mapDisplayName then
		mapText = '[[' .. game.map .. '|' .. game.mapDisplayName .. ']]'
	elseif game.map and not config.noLink then
		mapText = '[[' .. game.map .. ']]'
	else
		mapText = game.map or 'Unknown'
	end
	if game.status == 'notplayed' then
		mapText = '<s>' .. mapText .. '</s>'
	end
	return mapText
end

---@param opponent table
---@param gameStatus string?
---@return string
function DisplayHelper.MapScore(opponent, gameStatus)
	if gameStatus == 'notplayed' then
		return ''
	elseif opponent.status and opponent.status ~= 'S' then
		return opponent.status
	end
	return opponent.score and tostring(opponent.score) or ''
end

---@param link string
---@param icon string
---@param iconDark string?
---@param text string
---@param class string?
---@return string?
function DisplayHelper.makeLinkDisplay(link, icon, iconDark, text, class)
	return Image.display(icon, iconDark, {
		link = link, size = '32px', caption = text, alt = link, class = class
	})
end

---@param links table<string, string|table>
---@return Renderable[]
function DisplayHelper.makeLinksDisplay(links)
	local linkDisplays = {}

	local makeAndSaveLink = function(link, icon, iconDark, text, class)
		local display = DisplayHelper.makeLinkDisplay(link, icon, iconDark, text, class)
		table.insert(linkDisplays, display)
	end

	local processLink = function(linkType, link)
		local currentLinkData = Links.getMatchIconData(linkType)
		if not currentLinkData then
			mw.log('Unknown link: ' .. linkType)
		elseif type(link) == 'table' then
			for gameIdx, gameLink in Table.iter.spairs(link) do
				local newText = currentLinkData.text .. ' on Game ' .. gameIdx
				makeAndSaveLink(gameLink, currentLinkData.icon, currentLinkData.iconDark, newText)
			end
		else
			-- Temporary during MW/LH Migrations
			local class
			if linkType == 'headtohead_lh' then
				class = 'hide-when-mediawiki'
			elseif linkType == 'headtohead' then
				class = 'hide-when-lighthouse'
			end
			makeAndSaveLink(link, currentLinkData.icon, currentLinkData.iconDark, currentLinkData.text, class)
		end
	end

	local processedLinks = {}
	Array.forEach(MATCH_LINK_PRIORITY, function(linkType)
		for linkKey, link in Table.iter.pairsByPrefix(links, linkType, {requireIndex = false}) do
			processLink(linkKey, link)
			processedLinks[linkKey] = true
		end
	end)

	for linkKey, link in Table.iter.spairs(links) do
		-- Handle links not already processed via priority list
		if not processedLinks[linkKey] then
			processLink(linkKey, link)
		end
	end

	return linkDisplays
end

--[[
Display component showing the detailed summary of a match. The component will
appear as a popup from the Matchlist and Bracket components. This is a
container component, so it takes in the match ID and bracket ID as inputs,
which it uses to fetch the match data from LPDB and page variables.

This is the default implementation. Specific wikis may override this by passing
in a different props.MatchSummaryContainer in the Bracket and Matchlist
components.
]]
---@param props table
---@return Renderable
function DisplayHelper.DefaultMatchSummaryContainer(props)
	local MatchSummaryModule = Lua.import('Module:MatchSummary')

	assert(MatchSummaryModule.getByMatchId, 'Expected MatchSummary.getByMatchId to be a function')

	return MatchSummaryModule.getByMatchId(props)
end

---@param props table
---@return Renderable
function DisplayHelper.DefaultFfaMatchSummaryContainer(props)
	local MatchSummaryModule = Lua.import('Module:MatchSummary/Ffa')

	assert(MatchSummaryModule.getByMatchId, 'Expected MatchSummary/Ffa.getByMatchId to be a function')

	return MatchSummaryModule.getByMatchId(props)
end

---@param props table
---@return Renderable
function DisplayHelper.DefaultGameSummaryContainer(props)
	local GameSummaryModule = Lua.import('Module:GameSummary')

	assert(
		type(GameSummaryModule.getGameByMatchId) == 'function',
		'Expected GameSummary.getGameByMatchId to be a function'
	)

	return GameSummaryModule.getGameByMatchId(props)
end

---@param props table
---@return Renderable
function DisplayHelper.DefaultMatchPageContainer(props)
	local MatchPageModule = Lua.import('Module:MatchPage')

	assert(MatchPageModule.getByMatchId, 'Expected MatchPage.getByMatchId to be a function')

	return MatchPageModule.getByMatchId(props)
end

---Retrieves the wiki specific global bracket config.
---@return table
DisplayHelper.getGlobalConfig = FnUtil.memoize(function()
	local defaultConfig = {
		forceShortName = false,
		headerHeight = 25,
		headerMargin = 8,
		lineWidth = 2,
		matchWidth = 150,
		matchWidthMobile = 88,
		opponentHeight = 24,
		roundHorizontalMargin = 20,
		scoreWidth = 22,
	}
	local wikiConfig = Info.config.match2
	local config = {}
	for paramName, defaultValue in pairs(defaultConfig) do
		config[paramName] = wikiConfig[paramName] or defaultValue
	end
	return config
end)

---Merges a grand finals match with results of its bracket reset match.
---@param match table
---@param bracketResetMatch table
---@return table
function DisplayHelper.mergeBracketResetMatch(match, bracketResetMatch)
	local mergedMatch = Table.merge(match, {
		opponents = {},
		games = Table.copy(match.games),
	})

	for ix, opponent in ipairs(match.opponents) do
		local resetOpponent = bracketResetMatch.opponents[ix]
		mergedMatch.opponents[ix] = Table.merge(opponent, {
			score2 = resetOpponent.score,
			status2 = resetOpponent.status,
			placement2 = resetOpponent.placement,
		})
	end

	Array.extendWith(mergedMatch.games, bracketResetMatch.games)

	return mergedMatch
end

return DisplayHelper
