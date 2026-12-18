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
		if ( liquipedia.gallery.isHandledByMediaWiki() ) {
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
	 * Core's gallery script already justifies packed galleries where it is loaded
	 *
	 * @return {boolean}
	 */
	isHandledByMediaWiki: function() {
		if ( typeof mw === 'undefined' || !mw.loader || typeof mw.loader.getState !== 'function' ) {
			return false;
		}
		const state = mw.loader.getState( 'mediawiki.page.gallery' );
		return [ 'loading', 'loaded', 'executing', 'ready' ].includes( state );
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
		const media = box.querySelector( '.thumb img, .thumb video' );
		const thumb = box.querySelector( '.thumb' );
		const data = box.dataset;
		if ( !data.galleryBoxWidth ) {
			data.galleryBoxWidth = String( parseFloat( box.style.width ) || box.offsetWidth );
			data.galleryWidth = String( media && Number( media.getAttribute( 'width' ) ) || 0 );
			data.galleryHeight = String( media && Number( media.getAttribute( 'height' ) ) || 0 );
			data.galleryThumbWidth = String( thumb && parseFloat( thumb.style.width ) || 0 );
			const caption = box.querySelector( '.gallerytextwrapper' );
			if ( caption && caption.style.width ) {
				data.galleryCaptionWidth = String( parseFloat( caption.style.width ) );
			}
		}

		const style = window.getComputedStyle( box );
		const margins = ( parseFloat( style.marginLeft ) || 0 ) + ( parseFloat( style.marginRight ) || 0 );
		const boxWidth = Number( data.galleryBoxWidth );
		let width = Number( data.galleryWidth );
		// Without a sized image, or with one held at the minimum thumb width, the item keeps its width
		if ( !Number( data.galleryHeight ) || Number( data.galleryThumbWidth ) > width ) {
			width = 0;
		}
		return {
			box: box,
			media: Number( data.galleryHeight ) ? media : null,
			thumb: thumb,
			width: width,
			fixed: boxWidth - width + margins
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
		const fillScale = ( rowItems ) => {
			const fixed = rowItems.reduce( ( sum, item ) => sum + item.fixed, 0 );
			const scalable = rowItems.reduce( ( sum, item ) => sum + item.width, 0 );
			if ( scalable === 0 ) {
				return fixed <= available ? Infinity : 0;
			}
			return Math.max( 0, available - fixed ) / scalable;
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
		if ( !item.media || !item.thumb ) {
			return;
		}
		const originalWidth = Number( data.galleryWidth );
		const width = Math.floor( originalWidth * scale );
		const change = width - originalWidth;
		item.media.setAttribute( 'width', String( width ) );
		item.media.setAttribute( 'height', String( Math.round( Number( data.galleryHeight ) * scale ) ) );

		const originalThumbWidth = Number( data.galleryThumbWidth );
		// Only thumbs MediaWiki widened to its minimum keep a width of their own
		const thumbWidth = originalThumbWidth > originalWidth ?
			Math.max( width, originalThumbWidth ) :
			width + originalThumbWidth - originalWidth;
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
