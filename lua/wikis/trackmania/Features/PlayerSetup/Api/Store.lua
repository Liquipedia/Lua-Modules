---
-- @Liquipedia
-- page=Module:Features/PlayerSetup/Api/Store
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Lpdb = Lua.import('Module:Lpdb')
local Namespace = Lua.import('Module:Namespace')

local Types = Lua.import('Module:Features/PlayerSetup/Types')

local Store = {}

---@param data TrackmaniaPlayerSetupData
function Store.save(data)
	if not Namespace.isMain() or Lpdb.isStorageDisabled() then
		return
	end

	local title = mw.title.getCurrentTitle().text

	mw.ext.LiquipediaDB.lpdb_settings(Types.LPDB_OBJECT_PREFIX .. title, {
		name = Types.LPDB_NAME,
		reference = data.ref,
		lastupdated = data.lastUpdated,
		gamesettings = mw.ext.LiquipediaDB.lpdb_create_json({
			input = data.input,
			camera = data.camera,
			aspectratio = data.aspectRatio,
		}),
	})
end

return Store
