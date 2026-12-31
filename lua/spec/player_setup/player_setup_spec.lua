--- Triple Comment to Enable our LLS Plugin
insulate('Trackmania PlayerSetup', function()
	local ParseInput
	local PlayerSetup
	local Types
	local Json
	local LpdbSettingsStub

	setup(function()
		SetActiveWiki('trackmania')
		ParseInput = require('Module:Features/PlayerSetup/Lib/ParseInput')
		PlayerSetup = require('Module:Features/PlayerSetup/Custom')
		Types = require('Module:Features/PlayerSetup/Types')
		Json = require('Module:Json')
	end)

	teardown(function()
		SetActiveWiki()
	end)

	describe('Lib/ParseInput', function()
		it('parses valid inputs case-insensitively', function()
			local data = ParseInput.parse{
				input = 'Gamepad',
				camera = 'ALT1',
				aspect_ratio = '16:9',
				ref = 'https://example.com/setup',
				date = '2026-04-01',
			}

			assert.are_same({
				input = 'Gamepad',
				camera = '1 (Alternate)',
				aspectRatio = '16:9',
				ref = 'https://example.com/setup',
				isInsideSource = false,
				date = '2026-04-01',
				lastUpdated = '2026-04-01',
				formattedDate = 'April 1, 2026',
			}, data)
		end)

		it('ignores unknown values and invalid dates', function()
			local data = ParseInput.parse{
				input = 'touchscreen',
				camera = '4',
				aspect_ratio = '99:1',
				date = 'not-a-date',
			}

			assert.is_nil(data.input)
			assert.is_nil(data.camera)
			assert.is_nil(data.aspectRatio)
			assert.is_nil(data.lastUpdated)
			assert.is_nil(data.formattedDate)
			assert.are_same({}, ParseInput.getVisibleColumns(data))
		end)

		it('returns only non-empty visible columns in defined order', function()
			local data = ParseInput.parse{
				input = 'kbm',
				camera = 'invalid',
				aspect_ratio = '21:9',
			}

			assert.are_same({
				{title = 'Input Device', value = 'Keyboard & Mouse'},
				{title = 'Aspect Ratio', value = '21:9'},
			}, ParseInput.getVisibleColumns(data))
		end)

		it('computes warnings for missing or invalid ref/date', function()
			assert.are_equal(Types.WARNING_NO_REF, ParseInput.getWarning(ParseInput.parse{date = '2026-04-01'}))
			assert.are_equal(Types.WARNING_NO_DATE, ParseInput.getWarning(ParseInput.parse{ref = 'src'}))
			assert.are_equal(
				Types.WARNING_INVALID_DATE,
				ParseInput.getWarning(ParseInput.parse{ref = 'src', date = 'not-a-date'})
			)
			assert.is_nil(ParseInput.getWarning(ParseInput.parse{ref = 'src', date = '2026-04-01'}))
		end)
	end)

	describe('Custom.run', function()
		before_each(function()
			LpdbSettingsStub = stub(mw.ext.LiquipediaDB, 'lpdb_settings')
		end)

		after_each(function()
			if LpdbSettingsStub then
				LpdbSettingsStub:revert()
			end
		end)

		it('renders the title, headers and shared footer ref/date', function()
			local html = tostring(PlayerSetup.run{
				input = 'Gamepad',
				camera = 'ALT1',
				aspect_ratio = '16:9',
				ref = 'https://example.com/setup',
				date = '2026-04-01',
			})

			assert.is_truthy(html:find('table2__title', 1, true))
			assert.is_truthy(html:find('Player Setup', 1, true))
			assert.is_truthy(html:find('Input Device', 1, true))
			assert.is_truthy(html:find('Main Camera', 1, true))
			assert.is_truthy(html:find('Aspect Ratio', 1, true))
			assert.is_truthy(html:find('Gamepad', 1, true))
			assert.is_truthy(html:find('1 (Alternate)', 1, true))
			assert.is_truthy(html:find('16:9', 1, true))
			assert.is_truthy(html:find('table2__footer', 1, true))
			assert.is_truthy(html:find('https://example.com/setup', 1, true))
			assert.is_truthy(html:find('Last updated on April 1, 2026', 1, true))
			assert.is_falsy(html:find('ambox-wrapper', 1, true))
		end)

		it('shows a warning box above the setup when the reference is missing', function()
			local html = tostring(PlayerSetup.run{input = 'gamepad'})

			assert.is_truthy(html:find('ambox-wrapper', 1, true))
			assert.is_truthy(html:find(Types.WARNING_NO_REF, 1, true))
			assert.is_truthy(html:find('Gamepad', 1, true))
			assert.is_falsy(html:find('table2__footer', 1, true))
		end)

		it('saves the setup to LPDB', function()
			PlayerSetup.run{
				input = 'Gamepad',
				camera = 'ALT1',
				aspect_ratio = '16:9',
				ref = 'https://example.com/setup',
				date = '2026-04-01',
			}

			assert.stub(LpdbSettingsStub).was.called(1)
			local objectName = LpdbSettingsStub.calls[1].vals[1]
			local lpdbData = LpdbSettingsStub.calls[1].vals[2]
			assert.are_equal('setup_' .. mw.title.getCurrentTitle().text, objectName)
			assert.are_equal('setup', lpdbData.name)
			assert.is_nil(lpdbData.type)
			assert.are_equal('https://example.com/setup', lpdbData.reference)
			assert.are_equal('2026-04-01', lpdbData.lastupdated)
			assert.are_same({
				input = 'Gamepad',
				camera = '1 (Alternate)',
				aspectratio = '16:9',
			}, Json.parse(lpdbData.gamesettings))
		end)

		it('returns nil and skips LPDB when no valid fields are provided', function()
			assert.is_nil(PlayerSetup.run{})
			assert.is_nil(PlayerSetup.run{
				input = 'touchscreen',
				camera = '4',
				aspect_ratio = '99:1',
				ref = 'https://example.com',
				date = '2026-04-01',
			})
			assert.stub(LpdbSettingsStub).was.not_called()
		end)

		it('does not save to LPDB when LPDB storage is disabled', function()
			local Variables = require('Module:Variables')
			Variables.varDefine('disable_LPDB_storage', 'true')

			local result = PlayerSetup.run{
				input = 'gamepad',
				camera = '2',
				aspect_ratio = '16:9',
				ref = 'https://example.com',
				date = '2026-04-01',
			}

			assert.is_not_nil(result)
			assert.stub(LpdbSettingsStub).was.not_called()
		end)

		it('does not save to LPDB outside main namespace', function()
			local Namespace = require('Module:Namespace')
			local isMainStub = stub(Namespace, 'isMain', function() return false end)

			local result = PlayerSetup.run{
				input = 'gamepad',
				ref = 'https://example.com',
				date = '2026-04-01',
			}

			isMainStub:revert()
			assert.is_not_nil(result)
			assert.stub(LpdbSettingsStub).was.not_called()
		end)
	end)
end)
