/*******************************************************************************
 * Template(s): <gallery> tag (packed modes) and Module:Gallery
 *
 * Packed galleries are rendered with every image at the same height. This fits
 * them into justified rows: the images of each row are scaled together so the
 * row fills the gallery's width, and items are laid out again when it changes.
 ******************************************************************************/
liquipedia.gallery = {
	SELECTOR: 'ul.mw-gallery-packed, ul.mw-gallery-packed-hover, ul.mw-gallery-packed-overlay',

	// MediaWiki serves packed thumbnails at 1.5 times their displayed size
	MAX_SCALE: 1.5,

	/** @type {ResizeObserver|null} */
	observer: null,

	init: function() {
		// LakesideView has its own gallery styles and uses MediaWiki's gallery script
		if ( document.body.classList.contains( 'skin-lakesideview' ) ) {
			return;
		}
		document.querySelectorAll( liquipedia.gallery.SELECTOR ).forEach( ( gallery ) => {
			// init runs again when other modules insert content
			if ( gallery.dataset.galleryObserved ) {
				return;
			}
			gallery.dataset.galleryObserved = 'true';
			liquipedia.gallery.layout( gallery );
			liquipedia.gallery.getObserver().observe( gallery );
		} );
	},

	/**
	 * @return {ResizeObserver}
	 */
	getObserver: function() {
		if ( !liquipedia.gallery.observer ) {
			liquipedia.gallery.observer = new ResizeObserver( ( entries ) => {
				entries.forEach( ( entry ) => liquipedia.gallery.layout( entry.target ) );
			} );
		}
		return liquipedia.gallery.observer;
	},

	/**
	 * @param {HTMLElement} gallery
	 */
	layout: function( gallery ) {
		const width = gallery.clientWidth;
		// Only width changes matter, and a hidden gallery has none to fill
		if ( width === 0 || width === Number( gallery.dataset.galleryLayoutWidth ) ) {
			return;
		}
		gallery.dataset.galleryLayoutWidth = String( width );

		const items = Array.from( gallery.querySelectorAll( ':scope > li.gallerybox' ) )
			.map( liquipedia.gallery.readItem );

		liquipedia.gallery.splitRows( items, width ).forEach( ( row ) => {
			row.items.forEach( ( item ) => liquipedia.gallery.resizeItem( item, row.scale ) );
		} );
	},

	/**
	 * Sizes are taken from the server rendered markup once and kept on the element,
	 * so every layout scales from the original size.
	 *
	 * @param {HTMLElement} box
	 * @return {Object}
	 */
	readItem: function( box ) {
		// Separate light and dark mode images both get resized
		const media = Array.from( box.querySelectorAll( '.thumb img, .thumb video' ) );
		const thumb = box.querySelector( '.thumb' );
		const data = box.dataset;
		if ( !data.galleryBoxWidth ) {
			data.galleryBoxWidth = String( parseFloat( box.style.width ) || box.offsetWidth );
			media.forEach( ( element ) => {
				element.dataset.galleryWidth = String( Number( element.getAttribute( 'width' ) ) || 0 );
				element.dataset.galleryHeight = String( Number( element.getAttribute( 'height' ) ) || 0 );
			} );
			data.galleryThumbWidth = String( thumb && parseFloat( thumb.style.width ) || 0 );
			const caption = box.querySelector( '.gallerytextwrapper' );
			if ( caption && caption.style.width ) {
				data.galleryCaptionWidth = String( parseFloat( caption.style.width ) );
			}
		}

		const style = window.getComputedStyle( box );
		const margins = ( parseFloat( style.marginLeft ) || 0 ) + ( parseFloat( style.marginRight ) || 0 );
		const sized = media.filter( ( element ) => Number( element.dataset.galleryWidth ) &&
			Number( element.dataset.galleryHeight ) );
		// An item without a sized image keeps its width
		const width = Math.max( 0, ...sized.map( ( element ) => Number( element.dataset.galleryWidth ) ) );
		const thumbWidth = Number( data.galleryThumbWidth );
		// MediaWiki widens the thumbs of narrow images to a minimum
		const minWidth = width > 0 && thumbWidth > width ? thumbWidth : 0;
		return {
			box: box,
			media: sized,
			thumb: thumb,
			width: width,
			minWidth: minWidth,
			fixed: Number( data.galleryBoxWidth ) - ( minWidth || width ) + margins
		};
	},

	/**
	 * Fills rows greedily. When an item would overflow a row, it joins the row if shrinking
	 * the row is a smaller change than stretching it without the item.
	 * The last row is only stretched as far as the row before it.
	 *
	 * @param {Object[]} items
	 * @param {number} available
	 * @return {Object[]}
	 */
	splitRows: function( items, available ) {
		const rows = [];
		let row = [];
		const widthAt = ( rowItems, scale ) => rowItems.reduce(
			( sum, item ) => sum + item.fixed + Math.max( item.minWidth, item.width * scale ), 0 );
		const fillScale = ( rowItems ) => {
			// Items held at their minimum width only scale if the row still has room when they outgrow it
			const scaling = rowItems.filter( ( item ) => item.width > 0 &&
				widthAt( rowItems, item.minWidth / item.width ) <= available );
			const scalable = scaling.reduce( ( sum, item ) => sum + item.width, 0 );
			const fixed = rowItems.reduce( ( sum, item ) => sum + item.fixed +
				( scaling.includes( item ) ? 0 : item.minWidth ), 0 );
			if ( scalable === 0 ) {
				return fixed <= available ? Infinity : 0;
			}
			return ( available - fixed ) / scalable;
		};
		const closeRow = ( rowItems, limit ) => {
			const scale = Math.min( fillScale( rowItems ), limit );
			// Items too wide to fit at all are left to the stylesheet's max-width
			rows.push( { items: rowItems, scale: scale > 0 ? scale : 1 } );
		};

		items.forEach( ( item ) => {
			const withItem = row.concat( item );
			if ( row.length === 0 || fillScale( withItem ) >= 1 ) {
				row = withItem;
				return;
			}
			if ( 1 / fillScale( withItem ) < fillScale( row ) ) {
				closeRow( withItem, liquipedia.gallery.MAX_SCALE );
				row = [];
			} else {
				closeRow( row, liquipedia.gallery.MAX_SCALE );
				row = [ item ];
			}
		} );
		if ( row.length > 0 ) {
			const previous = rows.length > 0 ? rows[ rows.length - 1 ].scale : 1;
			closeRow( row, Math.max( 1, previous ) );
		}
		return rows;
	},

	/**
	 * @param {Object} item
	 * @param {number} scale
	 */
	resizeItem: function( item, scale ) {
		const data = item.box.dataset;
		if ( item.media.length === 0 || !item.thumb ) {
			return;
		}
		item.media.forEach( ( element ) => {
			const original = element.dataset;
			element.setAttribute( 'width', String( Math.floor( Number( original.galleryWidth ) * scale ) ) );
			element.setAttribute( 'height', String( Math.round( Number( original.galleryHeight ) * scale ) ) );
		} );
		const width = Math.floor( item.width * scale );
		const change = width - item.width;

		const originalThumbWidth = Number( data.galleryThumbWidth );
		const thumbWidth = item.minWidth ? Math.max( width, item.minWidth ) : originalThumbWidth + change;
		const boxWidth = Number( data.galleryBoxWidth ) + thumbWidth - originalThumbWidth + 'px';
		item.thumb.style.width = thumbWidth + 'px';
		item.box.style.width = boxWidth;
		const wrapper = item.box.querySelector( ':scope > div' );
		if ( wrapper && wrapper !== item.thumb ) {
			wrapper.style.width = boxWidth;
		}
		const caption = item.box.querySelector( '.gallerytextwrapper' );
		if ( caption && data.galleryCaptionWidth ) {
			caption.style.width = Math.max( 0, Number( data.galleryCaptionWidth ) + change ) + 'px';
		}
	}
};
liquipedia.core.modules.push( 'gallery' );
