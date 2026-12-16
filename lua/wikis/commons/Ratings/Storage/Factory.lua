---
-- @Liquipedia
-- page=Module:Ratings/Storage/Factory
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local RatingsStorageJson = Lua.import('Module:Ratings/Storage/Json')
local RatingsStorageRecords = Lua.import('Module:Ratings/Storage/Records')

---@alias RatingsProgression {date: string, rating: number?, rank: integer?}[]

---@class RatingsEntry
---@field name string
---@field rank integer
---@field rating number
---@field change integer? # nil = new, otherwise indicate change in rank
---@field progression RatingsProgression
---@field extradata table # the source record, for fields only some displays need

---@alias RatingsDisplayGetRankings fun(limit: integer):RatingsEntry[]

---@alias RatingsStorageProps {storageType: string?, dataPage: string?, getRankings: RatingsDisplayGetRankings?}

local RatingsStorageFactory = {}

---@type table<string, fun(props: RatingsStorageProps): RatingsDisplayGetRankings>
local STORAGES = {
	extension = function()
		return RatingsStorageRecords.createGetRankings(function()
			return mw.ext.Dota2Ranking.get()
		end)
	end,
	json = function(props)
		assert(props.dataPage, 'dataPage is required for storage type json')
		return RatingsStorageJson.createGetRankings(props.dataPage)
	end,
}

--- An injected `getRankings` takes precedence over `storageType`.
---@param props RatingsStorageProps
---@return RatingsDisplayGetRankings
function RatingsStorageFactory.createGetRankings(props)
	if props.getRankings then
		return props.getRankings
	end
	local createStorage = STORAGES[props.storageType]
	if not createStorage then
		error('Unknown storage type: ' .. (props.storageType or ''))
	end
	return createStorage(props)
end

return RatingsStorageFactory
