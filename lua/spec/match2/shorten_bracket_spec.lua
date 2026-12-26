--- Triple Comment to Enable our LLS Plugin

--- The fixtures below name only the fields each test is about, rather than whole records.
---@diagnostic disable: missing-fields

--[[
Tests for Module:MatchGroup/ShortenBracket, the id mapping of a full bracket onto a short template.
]]

insulate('MatchGroup/ShortenBracket', function()
	local Array = require('Module:Array')
	local Set = require('Module:Set')
	local Table = require('Module:Table')

	---@param ids string[]
	---@return match2[]
	local function makeMatches(ids)
		return Array.map(ids, function(id) return {match2id = 'ABC_' .. id} end)
	end

	---@param ids string[]
	---@return table<string, table>
	local function makeBracketDatas(ids)
		return Table.map(ids, function(_, id) return id, {} end)
	end

	describe('_buildIdMap', function()
		it('shifts whole rounds like before when nothing is hidden', function()
			local ShortenBracket = require('Module:MatchGroup/ShortenBracket')
			local matches = makeMatches{'R01-M001', 'R01-M002', 'R02-M001', 'R02-M002', 'R03-M001', 'RxMBR'}
			local bracketDatas = makeBracketDatas{'R01-M001', 'R01-M002', 'R02-M001'}

			assert.are_same({
				['R02-M001'] = 'R01-M001',
				['R02-M002'] = 'R01-M002',
				['R03-M001'] = 'R02-M001',
			}, ShortenBracket._buildIdMap(matches, 1, bracketDatas, Set()))
		end)

		it('maps the lower matches of a column onto the template once its upper matches are hidden', function()
			local ShortenBracket = require('Module:MatchGroup/ShortenBracket')
			local matches = makeMatches{
				'R01-M001', 'R01-M002',
				'R02-M001', 'R02-M002', 'R02-M003',
				'R03-M001', 'RxMTP',
			}
			local bracketDatas = makeBracketDatas{'R01-M001', 'R01-M002', 'R02-M001'}

			assert.are_same({
				['R02-M002'] = 'R01-M001',
				['R02-M003'] = 'R01-M002',
				['R03-M001'] = 'R02-M001',
			}, ShortenBracket._buildIdMap(matches, 1, bracketDatas, Set{'R02-M001'}))
		end)

		it('errors when a round keeps a different number of matches than the template has', function()
			local ShortenBracket = require('Module:MatchGroup/ShortenBracket')
			local matches = makeMatches{'R01-M001', 'R02-M001', 'R02-M002', 'R02-M003', 'R03-M001'}
			local bracketDatas = makeBracketDatas{'R01-M001', 'R01-M002', 'R02-M001'}

			assert.has_error(function()
				ShortenBracket._buildIdMap(matches, 1, bracketDatas, Set())
			end, 'bracket <--> short bracket mismatch: round 1 of the short template has 2 matches,'
				.. ' but 3 matches remain (R02-M001, R02-M002, R02-M003)')
		end)
	end)

	describe('_parseHiddenMatches', function()
		it('builds a set of match ids from comma separated match keys', function()
			local ShortenBracket = require('Module:MatchGroup/ShortenBracket')
			assert.is_true(Set{'R02-M001', 'R02-M012'}:equals(ShortenBracket._parseHiddenMatches('R2M1, R2M12')))
			assert.is_true(ShortenBracket._parseHiddenMatches(nil):isEmpty())
		end)
	end)
end)
