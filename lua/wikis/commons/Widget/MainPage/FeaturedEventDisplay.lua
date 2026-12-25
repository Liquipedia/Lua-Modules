---
-- @Liquipedia
-- page=Module:Widget/MainPage/FeaturedEventDisplay
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Arguments = Lua.import('Module:Arguments')
local Array = Lua.import('Module:Array')
local DateExt = Lua.import('Module:Date/Ext')
local Logic = Lua.import('Module:Logic')
local Opponent = Lua.import('Module:Opponent/Custom')
local OpponentDisplay = Lua.import('Module:OpponentDisplay/Custom')
local Page = Lua.import('Module:Page')
local Tournament = Lua.import('Module:Tournament')

local Condition = Lua.import('Module:Condition')
local ConditionTree = Condition.Tree
local ConditionNode = Condition.Node
local Comparator = Condition.Comparator
local BooleanOperator = Condition.BooleanOperator
local ColumnName = Condition.ColumnName
local ConditionUtil = Condition.Util

local Countdown = Lua.import('Module:Widget/Countdown')
local Html = Lua.import('Module:Widget/Html')
local IconFa = Lua.import('Module:Widget/Image/Icon/Fontawesome')
local Image = Lua.import('Module:Widget/Image/Icon/Image')
local Link = Lua.import('Module:Widget/Basic/Link')
local WidgetUtil = Lua.import('Module:Widget/Util')

local DEFAULT_ICON = 'InfoboxIcon_Tournament.png'
local SPOILER_DELAY = DateExt.daysToSeconds(3)
local YESTERDAY = DateExt.getCurrentTimestamp() - DateExt.daysToSeconds(1)

local MainPageSeasonEvents = {}

---@param frame Frame
---@return VNode
function MainPageSeasonEvents.run(frame)
	local args = Arguments.getArgs(frame)

	local pageName = assert(args.event, 'No event specified')
	pageName = pageName:gsub(' ', '_')

	local tournamentData = MainPageSeasonEvents._fetchTournamentData(args, pageName)

	local iconDisplay = Html.Div{
		css = {
			height = '70px',
			display = 'flex',
			['justify-content'] = 'center',
			['align-items'] = 'center',
		},
		children = {
			Image{
				imageLight = tournamentData.icon,
				imageDark = tournamentData.iconDark,
				link = tournamentData.pageName or pageName,
				alt = tournamentData.displayName,
				size = '140x70px',
			},
		},
	}

	return Html.Div{
		css = {['text-align'] = 'center'},
		children = {
			iconDisplay,
			Html.Br{},
			Link{link = pageName, children = tournamentData.displayName},
			tournamentData.status == 'finished'
				and MainPageSeasonEvents._winnerDisplay(tournamentData)
				or MainPageSeasonEvents._countdown(tournamentData, args),
		}
	}
end

---@private
---@param args table
---@param pageName string
---@return StandardTournament
function MainPageSeasonEvents._fetchTournamentData(args, pageName)
	local tournament = Tournament.getTournament(pageName) or {}
	-- fallbacks and overwrites
	tournament.displayName = args.displayname or tournament.displayName
	tournament.icon = Logic.emptyOr(tournament.icon, args.icon, DEFAULT_ICON)
	tournament.iconDark = Logic.emptyOr(tournament.iconDark, args.icondark)

	return tournament
end

---@private
---@param tournamentData StandardTournament
---@return VNode[]
function MainPageSeasonEvents._winnerDisplay(tournamentData)
	local conditions = ConditionTree(BooleanOperator.all):add{
		ConditionNode(ColumnName('parent'), Comparator.eq, tournamentData.pageName),
		ConditionNode(ColumnName('placement'), Comparator.eq, 1),
	}
	local winnerPlacement = mw.ext.LiquipediaDB.lpdb('placement', {
		conditions = tostring(conditions),
		query = 'opponentplayers, opponenttemplate, opponenttype',
		limit = 1,
	})[1]

	local winner = winnerPlacement and Opponent.fromLpdbStruct(winnerPlacement)
	local dateDiff = DateExt.getCurrentTimestamp() - (DateExt.readTimestamp(tournamentData.endDate) or 0)
	local showWinner = winner and dateDiff > SPOILER_DELAY

	return WidgetUtil.collect(
		Html.Br{},
		showWinner and {
			IconFa{
				iconName = 'tournament_winner',
				size = '18px',
				alt = 'Winner',
			},
			'&nbsp;',
			OpponentDisplay.InlineOpponent{opponent = winner}
		} or Html.Span{
			classes = {'forest-green-text'},
			children = Html.B{children = 'Completed'},
		}
	)
end

---@private
---@param tournamentData StandardTournament
---@param args table
---@return VNode[]?
function MainPageSeasonEvents._countdown(tournamentData, args)
	local pages = Array.mapIndexes(function(index)
		return Page.pageifyLink(args['additional_page' .. index])
	end)
	table.insert(pages, tournamentData.pageName)

	local conditions = ConditionTree(BooleanOperator.all):add{
		ConditionUtil.anyOf(ColumnName('parent'), pages),
		ConditionNode(ColumnName('finished'), Comparator.eq, 0),
		ConditionNode(ColumnName('date'), Comparator.gt, YESTERDAY),
		ConditionNode(ColumnName('dateexact'), Comparator.eq, 1),
	}

	local matches = mw.ext.LiquipediaDB.lpdb('match2', {
		conditions = tostring(conditions),
		query = 'date, extradata',
		order = 'date asc',
		limit = 1,
	})

	if #matches == 0 then
		return
	end

	local extradata = matches[1].extradata

	return {
		Html.Br{},
		Countdown{date = DateExt.toCountdownArg(extradata.timestamp, extradata.timezoneid), rawcountdown = true},
	}
end

return MainPageSeasonEvents
