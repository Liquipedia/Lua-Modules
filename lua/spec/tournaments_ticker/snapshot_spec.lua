--- Triple Comment to Enable our LLS Plugin
insulate('Tournaments ticker', function()
	local RECORDS = {
		-- name, tier, tier type, start and end in days from now, prize pool, status
		{'Major Championship', '1', '', -10, 20, 1250000, ''},
		{'Pro League Season 21', '2', '', -10, 30, 750000, ''},
		{'Regional Qualifier', '3', 'Qualifier', -2, 3, 5000, ''},
		{'Weekly Cup 42', '-1', '', 0, 0, 0, ''},
		{'Summer Masters', '2', 'Monthly', 2, 4, 25000, ''},
		{'Autumn Invitational', '4', 'Showmatch', 6, 8, 0, ''},
		{'Spring Finals', '1', '', -20, -3, 2000000, 'finished'},
		{'Community Cup', '5', '', -8, -4, 500, 'finished'},
	}

	---@param wiki string
	---@return string collapsed
	---@return string expanded
	local function renderTicker(wiki)
		SetActiveWiki(wiki)
		local Array = require('Module:Array')
		local DateExt = require('Module:Date/Ext')
		local Tournament = require('Module:Tournament')
		local Ticker = require('Module:Widget/Tournaments/Ticker')

		local now = DateExt.readTimestamp('2026-06-15')
		---@cast now -nil
		local function date(offset)
			return DateExt.formatTimestamp('Y-m-d', now + offset * 86400)
		end

		local nowStub = stub(DateExt, 'getCurrentTimestamp', now)
		local tournamentsStub = stub(Tournament, 'getAllTournaments', function()
			return Array.map(RECORDS, function(record)
				---@diagnostic disable-next-line: missing-fields
				return Tournament.tournamentFromRecord{
					pagename = record[1]:gsub(' ', '_'),
					name = record[1],
					liquipediatier = record[2],
					liquipediatiertype = record[3],
					startdate = date(record[4]),
					enddate = date(record[5]),
					prizepool = record[6],
					status = record[7],
					icon = 'Tournament icon.png',
				}
			end)
		end)

		local collapsed = tostring(Ticker{})
		-- Completed starts collapsed; the desktop snapshot shows it expanded
		local expanded = collapsed:gsub('general%-collapsible collapsed', 'general-collapsible')

		nowStub:revert()
		tournamentsStub:revert()

		return collapsed, expanded
	end

	-- One wiki with letter tiers, one with numbered tiers; each in its own insulate so modules reload per wiki
	for _, wiki in ipairs{'counterstrike', 'dota2'} do
		insulate(wiki, function()
			it('snapshot', function()
				local collapsed, expanded = renderTicker(wiki)
				local Html = require('Module:Widget/Html')
				GoldenTest('tournaments_ticker_' .. wiki, tostring(Html.Div{css = {width = '720px'}, children = expanded}))
				-- Two-line layout below 576px, compact below 360px
				GoldenTest('tournaments_ticker_' .. wiki .. '_mobile', collapsed, nil, 375)
				GoldenTest('tournaments_ticker_' .. wiki .. '_compact', collapsed, nil, 359)
			end)
		end)
	end

	teardown(function()
		SetActiveWiki()
	end)
end)
