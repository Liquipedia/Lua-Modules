--- Triple Comment to Enable our LLS Plugin
-- Markup follows what MediaWiki's <gallery> tag renders for each mode, with inline
-- SVG images so the layout does not depend on image hosting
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
	---@return string
	local function imageTag(index, width, height)
		local svg = table.concat{
			"<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 ", width, ' ', height, "'>",
			"<rect width='100%' height='100%' fill='%23", COLOURS[index], "'/></svg>",
		}
		return '<img src="data:image/svg+xml;utf8,' .. svg .. '" width="' .. width .. '" height="' .. height .. '">'
	end

	---@param box number
	---@param thumb number
	---@param verticalMargin number
	---@param image string
	---@param text string
	---@return string
	local function galleryBox(box, thumb, verticalMargin, image, text)
		return table.concat{
			'<li class="gallerybox" style="width: ', box, 'px"><div style="width: ', box, 'px">',
			'<div class="thumb" style="width: ', thumb, 'px;"><div style="margin:', verticalMargin, 'px auto;">',
			'<a href="#" class="image">', image, '</a></div></div>',
			text,
			'</div></li>',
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
	---@param showFilename boolean?
	---@return string[]
	local function boxedItems(mode, size, showFilename)
		local padding = mode == 'traditional' and 30 or 0
		return Array.map(IMAGES, function(image, index)
			local scale = math.min(size.width / image.width, size.height / image.height)
			local width = math.floor(image.width * scale + 0.5)
			local height = math.floor(image.height * scale + 0.5)
			local filename = showFilename
				and ('<a href="#" class="galleryfilename galleryfilename-truncate">Example image ' .. index .. '.png</a>\n')
				or ''
			return galleryBox(
				size.width + padding + 5,
				size.width + padding,
				mode == 'traditional' and (size.height + padding - height) / 2 or 0,
				imageTag(index, width, height),
				'<div class="gallerytext">' .. filename .. image.caption .. '</div>'
			)
		end)
	end

	-- Packed modes render every image at the gallery height
	---@param overlay boolean
	---@return string[]
	local function packedItems(overlay)
		local height = 120
		return Array.map(IMAGES, function(image, index)
			local width = math.floor(image.width * height / image.height + 0.5)
			local text = '<div class="gallerytext">' .. image.caption .. '</div>'
			if overlay then
				text = '<div class="gallerytextwrapper" style="width: ' .. (width - 20) .. 'px">' .. text .. '</div>'
			end
			return galleryBox(width + 2, width, 0, imageTag(index, width, height), text)
		end)
	end

	it('traditional', function()
		GoldenTest('gallery_traditional', gallery(
			'traditional',
			boxedItems('traditional', {width = 120, height = 120}),
			{caption = 'Traditional'}
		))
	end)

	it('nolines', function()
		GoldenTest('gallery_nolines', gallery(
			'nolines',
			boxedItems('nolines', {width = 120, height = 120}),
			{caption = 'Nolines'}
		))
	end)

	it('perrow with file names', function()
		GoldenTest('gallery_perrow', gallery(
			'traditional',
			boxedItems('traditional', {width = 100, height = 80}, true),
			{caption = 'Three per row', style = 'max-width: ' .. 3 * (100 + 43) .. 'px;'}
		))
	end)

	it('packed', function()
		GoldenTest('gallery_packed', gallery('packed', packedItems(false), {caption = 'Packed'}))
	end)

	it('packed overlay', function()
		GoldenTest('gallery_packed_overlay', gallery('packed-overlay', packedItems(true), {caption = 'Packed overlay'}))
	end)

	it('packed hover', function()
		GoldenTest('gallery_packed_hover', gallery('packed-hover', packedItems(true), {caption = 'Packed hover'}))
	end)

	it('packed overlay on mobile', function()
		GoldenTest(
			'gallery_packed_overlay_mobile',
			gallery('packed-overlay', packedItems(true), {caption = 'Packed overlay'}),
			nil,
			375
		)
	end)

	it('Module:Gallery', function()
		local Gallery = require('Module:Gallery')
		local calculateWidth = stub(Gallery, '_calculateWidth', function(_, height)
			return height * 4 / 3
		end)

		GoldenTest('gallery_module', tostring(Gallery.run{
			{'Example landscape.png', caption = 'Caption'},
			{'Example square.png', caption = 'With a link', link = 'Main Page'},
			{'Example wide.png', caption = 'Caption', below = 'Below text instead of the caption'},
			height = 150,
		}))

		calculateWidth:revert()
	end)
end)
