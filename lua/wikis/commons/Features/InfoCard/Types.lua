---
-- @Liquipedia
-- page=Module:Features/InfoCard/Controller
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

---@class InfoCardDataField
---@field key string
---@field displayKey? (Renderable|Renderable[])
---@field displayKeyFunction? fun(args: table):(Renderable|Renderable[])
---@field displayItem? fun(args: table, input: string, index: integer):Renderable
---@field inline boolean?

---@class InfoCardCustomProps
---@field dataFields InfoCardDataField[]
---@field headerClasses? fun(args:table):string[]

---@class InfoCardCardProps
---@field name string
---@field link? string
---@field headerClasses string[]
---@field image string
---@field imageDark? string
---@field description string
---@field dataDisplay? Renderable[]
