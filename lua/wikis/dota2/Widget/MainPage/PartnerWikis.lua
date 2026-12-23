---
-- @Liquipedia
-- page=Module:Widget/MainPage/PartnerWikis
--
-- Please see https://github.com/Liquipedia/Lua-Modules to contribute
--

local Lua = require('Module:Lua')

local Array = Lua.import('Module:Array')

local Link = Lua.import('Module:Widget/Basic/Link')
local Component = Lua.import('Module:Widget/Component')
local IconImage = Lua.import('Module:Widget/Image/Icon/Image')
local Html = Lua.import('Module:Widget/Html')
local ListWidgets = Lua.import('Module:Widget/List')
local TableWidgets = Lua.import('Module:Widget/Table2/All')

---@param props {image: string, link: string, caption: string, description: string}
---@return VNode
local function createCellHeader(props)
	return TableWidgets.CellHeader{
		width = '17%',
		children = {
			IconImage{
				imageLight = props.image,
				link = props.link,
				size = '60px',
				caption = props.caption,
			},
			Html.Br{},
			Html.Small{
				children = Html.I{children = props.description}
			}
		}
	}
end

---@return VNode
local function Dota2PartnerWikis()
	return TableWidgets.Table{
		css = {width = '100%'},
		columns = Array.rep({align = 'center'}, 6),
		children = {
			TableWidgets.TableHeader{children = {TableWidgets.Row{children = {
				TableWidgets.CellHeader{
					rowspan = 2,
					width = '15%',
					children = IconImage{
						imageLight = 'Dota 2 Partners VWN.png',
						link = 'Valve Wiki Network',
						size = '100px',
					}
				},
				createCellHeader{
					image = 'Dota 2 Partners VWN Combine OverWiki.png',
					link = 'https://combineoverwiki.net/wiki/Main_Page',
					caption = 'Combine OverWiki',
					description = 'Half-Life / Portal',
				},
				createCellHeader{
					image = 'Dota 2 Partners VWN Left 4 Dead Wiki.png',
					link = 'https://left4deadwiki.com/wiki/Left_4_Dead_Wiki',
					caption = 'Left 4 Dead Wiki',
					description = 'Left 4 Dead',
				},
				createCellHeader{
					image = 'Dota 2 Partners VWN Portal Wiki.png',
					link = 'https://theportalwiki.com/wiki/Main_Page',
					caption = 'Portal Wiki',
					description = 'Portal',
				},
				createCellHeader{
					image = 'Dota 2 Partners VWN Team Fortress 2 Wiki.png',
					link = 'https://wiki.teamfortress.com/wiki/Main_Page',
					caption = 'Official Team Fortress 2 Wiki',
					description = 'Team Fortress 2',
				},
				createCellHeader{
					image = 'Dota 2 default allmode.png',
					link = 'Main Page',
					caption = 'Dota 2 Wiki',
					description = 'Dota 2 Game + E-Sports',
				},
			}}}},
			TableWidgets.TableBody{children = {
				TableWidgets.Row{children = {
					TableWidgets.Cell{children = Link{
						linktype = 'external',
						link = 'https://combineoverwiki.net/wiki/Main_Page',
						children = 'Combine OverWiki',
					}},
					TableWidgets.Cell{children = Link{
						linktype = 'external',
						link = 'https://left4deadwiki.com/wiki/Left_4_Dead_Wiki',
						children = 'Left 4 Dead Wiki',
					}},
					TableWidgets.Cell{children = Link{
						linktype = 'external',
						link = 'https://theportalwiki.com/wiki/Main_Page',
						children = 'Portal Wiki',
					}},
					TableWidgets.Cell{children = Link{
						linktype = 'external',
						link = 'https://wiki.teamfortress.com/wiki/Main_Page',
						children = 'Team Fortress Wiki',
					}},
					TableWidgets.Cell{children = Link{
						link = 'Main Page',
						children = 'Dota 2 Wiki'
					}}
				}},
				TableWidgets.Row{children = {
					TableWidgets.CellHeader{
						children = Link{link = 'Dota 2 Wiki Partners', children = 'Other Partners'}
					},
					TableWidgets.Cell{
						colspan = 5,
						align = 'left',
						children = ListWidgets.Unordered{children = {
							{
								IconImage{
									imageLight = 'Dota 2 Partners IWF.png',
									link = 'https://indiewikifederation.org/',
									caption = 'Indie Wiki Federation',
								},
								' ',
								Link{
									linktype = 'external',
									link = 'https://indiewikifederation.org/',
									children = 'Indie Wiki Federation',
								}
							}
						}}
					}
				}},
			}},
		},
	}
end

return Component.component(Dota2PartnerWikis)
