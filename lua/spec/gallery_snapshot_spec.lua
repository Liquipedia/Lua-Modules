--- Triple Comment to Enable our LLS Plugin
-- Markup follows what MediaWiki's <gallery> tag renders for each mode, in the legacy
-- and the new media DOM, with inline SVG images so the layout does not depend on image hosting
insulate('Gallery snapshots', function()
	local Array = require('Module:Array')

	local IMAGES = {
		{width = 400, height = 300, caption = 'Landscape'},
		{width = 200, height = 400, caption = 'Portrait with a caption that wraps over several lines'},
		{width = 600, height = 200, caption = 'Wide'},
		{width = 300, height = 300, caption = 'Square'},
		{width = 500, height = 250, caption = 'Banner'},
		{width = 240, height = 360, caption = "''Formatted'' caption"},
		{width = 800, height = 200, caption = 'Panorama'},
		{width = 360, height = 300, caption = 'Last'},
	}

	local COLOURS = {'3a6ea5', 'a5573a', '3aa56e', '8a3aa5', 'a5913a', '3a9aa5', 'a53a6e', '5f6b73'}

	---@param index integer
	---@param width number
	---@param height number
	---@param newDom boolean?
	---@return string
	local function imageTag(index, width, height, newDom)
		local svg = table.concat{
			"<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 ", width, ' ', height, "'>",
			"<rect width='100%' height='100%' fill='%23", COLOURS[index], "'/></svg>",
		}
		return table.concat{
			'<img src="data:image/svg+xml;utf8,', svg, '" width="', width, '" height="', height, '"',
			newDom and ' class="mw-file-element"' or '', '>',
		}
	end

	-- The legacy DOM wraps the thumb in a classless div and centres the image with an
	-- inline margin; the new media DOM sets the thumb height instead
	---@param item {box: number, thumb: number, thumbHeight: number?, verticalMargin: number,
	---image: string, text: string, newDom: boolean?}
	---@return string
	local function galleryBox(item)
		if item.newDom then
			local height = item.thumbHeight and (' height: ' .. item.thumbHeight .. 'px;') or ''
			return table.concat{
				'<li class="gallerybox" style="width: ', item.box, 'px">',
				'<div class="thumb" style="width: ', item.thumb, 'px;', height, '">',
				'<span typeof="mw:File"><a href="#" class="mw-file-description">', item.image, '</a></span></div>',
				item.text,
				'</li>',
			}
		end
		return table.concat{
			'<li class="gallerybox" style="width: ', item.box, 'px"><div style="width: ', item.box, 'px">',
			'<div class="thumb" style="width: ', item.thumb, 'px;"><div style="margin:', item.verticalMargin, 'px auto;">',
			'<a href="#" class="image">', item.image, '</a></div></div>',
			item.text,
			'</div></li>',
		}
	end

	---@param size {width: integer, height: integer}
	---@return string
	local function missingFileBox(size)
		return table.concat{
			'<li class="gallerybox" style="width: ', size.width + 35, 'px">',
			'<div class="thumb" style="height: ', size.height + 30, 'px;"><span typeof="mw:Error mw:File">',
			'<a href="#" class="new"><span class="mw-file-element mw-broken-media" data-width="', size.width,
			'" data-height="', size.height, '">Missing file.png</span></a></span></div>',
			'<div class="gallerytext">Missing file</div>',
			'</li>',
		}
	end

	---@param mode string
	---@param items string[]
	---@param options {caption: string?, style: string?}?
	---@return string
	local function gallery(mode, items, options)
		options = options or {}
		return table.concat{
			'<ul class="gallery mw-gallery-', mode, '"', options.style and (' style="' .. options.style .. '"') or '', '>',
			options.caption and ('<li class="gallerycaption">' .. options.caption .. '</li>') or '',
			table.concat(items),
			'</ul>',
		}
	end

	-- Traditional and nolines fit each image into a widths x heights box
	---@param mode 'traditional'|'nolines'
	---@param size {width: integer, height: integer}
	---@param options {showFilename: boolean?, newDom: boolean?}?
	---@return string[]
	local function boxedItems(mode, size, options)
		options = options or {}
		local padding = mode == 'traditional' and 30 or 0
		return Array.map(IMAGES, function(image, index)
			local scale = math.min(size.width / image.width, size.height / image.height)
			local width = math.floor(image.width * scale + 0.5)
			local height = math.floor(image.height * scale + 0.5)
			local filename = options.showFilename
				and ('<a href="#" class="galleryfilename galleryfilename-truncate">Example image ' .. index .. '.png</a>\n')
				or ''
			return galleryBox{
				box = size.width + padding + 5,
				thumb = size.width + padding,
				thumbHeight = mode == 'traditional' and (size.height + padding) or nil,
				verticalMargin = mode == 'traditional' and (size.height + padding - height) / 2 or 0,
				image = imageTag(index, width, height, options.newDom),
				text = '<div class="gallerytext">' .. filename .. image.caption .. '</div>',
				newDom = options.newDom,
			}
		end)
	end

	-- Packed modes render every image at the gallery height
	---@param overlay boolean
	---@param newDom boolean?
	---@return string[]
	local function packedItems(overlay, newDom)
		local height = 120
		return Array.map(IMAGES, function(image, index)
			local width = math.floor(image.width * height / image.height + 0.5)
			local text = '<div class="gallerytext">' .. image.caption .. '</div>'
			if overlay then
				text = '<div class="gallerytextwrapper" style="width: ' .. (width - 20) .. 'px">' .. text .. '</div>'
			end
			return galleryBox{
				box = width + 2,
				thumb = width,
				verticalMargin = 0,
				image = imageTag(index, width, height, newDom),
				text = text,
				newDom = newDom,
			}
		end)
	end

	-- The gallery styles and script only apply on Lighthouse
	---@param name string
	---@param html string
	---@param viewportWidth integer?
	local function snapshot(name, html, viewportWidth)
		GoldenTest(name, html, nil, viewportWidth, true)
	end

	it('traditional', function()
		snapshot('gallery_traditional', gallery(
			'traditional',
			boxedItems('traditional', {width = 120, height = 120}),
			{caption = 'Traditional'}
		))
	end)

	it('nolines', function()
		snapshot('gallery_nolines', gallery(
			'nolines',
			boxedItems('nolines', {width = 120, height = 120}),
			{caption = 'Nolines'}
		))
	end)

	it('perrow with file names', function()
		snapshot('gallery_perrow', gallery(
			'traditional',
			boxedItems('traditional', {width = 100, height = 80}, {showFilename = true}),
			{caption = 'Three per row', style = 'max-width: ' .. 3 * (100 + 43) .. 'px;'}
		))
	end)

	it('packed', function()
		snapshot('gallery_packed', gallery('packed', packedItems(false), {caption = 'Packed'}))
	end)

	it('packed overlay', function()
		snapshot('gallery_packed_overlay', gallery('packed-overlay', packedItems(true), {caption = 'Packed overlay'}))
	end)

	it('packed hover', function()
		snapshot('gallery_packed_hover', gallery('packed-hover', packedItems(true), {caption = 'Packed hover'}))
	end)

	it('packed overlay on mobile', function()
		snapshot(
			'gallery_packed_overlay_mobile',
			gallery('packed-overlay', packedItems(true), {caption = 'Packed overlay'}),
			375
		)
	end)

	it('traditional in the new media DOM', function()
		local size = {width = 120, height = 120}
		local items = boxedItems('traditional', size, {newDom = true})
		table.insert(items, missingFileBox(size))
		snapshot('gallery_traditional_new_media_dom', gallery('traditional', items, {caption = 'Traditional'}))
	end)

	it('packed overlay in the new media DOM', function()
		snapshot(
			'gallery_packed_overlay_new_media_dom',
			gallery('packed-overlay', packedItems(true, true), {caption = 'Packed overlay'})
		)
	end)

	it('Module:Gallery', function()
		local Gallery = require('Module:Gallery')
		local calculateWidth = stub(Gallery, '_calculateWidth', function(_, height)
			return height * 4 / 3
		end)

		snapshot('gallery_module', tostring(Gallery.run{
			{'Example landscape.png', caption = 'Caption'},
			{'Example square.png', caption = 'With a link', link = 'Main Page'},
			{'Example wide.png', caption = 'Caption', below = 'Below text instead of the caption'},
			height = 150,
		}))

		calculateWidth:revert()
	end)
end)
