/**
 * @jest-environment jsdom
 */

const { test, expect, beforeAll, beforeEach, describe } = require( '@jest/globals' );

describe( 'Gallery module', () => {
	beforeAll( () => {
		globalThis.liquipedia = {
			core: { modules: [] }
		};
		globalThis.ResizeObserver = class {
			observe() {}
		};
		require( '../commons/Gallery.js' );
	} );

	beforeEach( () => {
		document.body.innerHTML = '';
		document.body.className = '';
	} );

	const item = ( width, fixed = 0, minWidth = 0 ) => ( { width: width, fixed: fixed, minWidth: minWidth } );

	function packedBox( width, height, caption ) {
		const captionMarkup = caption ?
			`<div class="gallerytextwrapper" style="width: ${ width - 20 }px"><div class="gallerytext">x</div></div>` :
			'';
		return `<li class="gallerybox" style="width: ${ width + 2 }px"><div style="width: ${ width + 2 }px">
			<div class="thumb" style="width: ${ width }px;"><div style="margin:0px auto;">
				<a href="#" class="image"><img src="x.png" width="${ width }" height="${ height }"></a>
			</div></div>${ captionMarkup }
		</div></li>`;
	}

	function renderGallery( mode, boxes, width ) {
		document.body.innerHTML = `<ul class="gallery mw-gallery-${ mode }">${ boxes.join( '' ) }</ul>`;
		const gallery = document.querySelector( 'ul' );
		Object.defineProperty( gallery, 'clientWidth', { value: width, configurable: true } );
		return gallery;
	}

	test( 'registers itself as a core module', () => {
		expect( liquipedia.core.modules ).toContain( 'gallery' );
	} );

	test( 'stretches a full row to the available width', () => {
		const rows = liquipedia.gallery.splitRows( [ item( 100 ), item( 100 ), item( 100 ) ], 230 );
		expect( rows.map( ( row ) => row.items.length ) ).toEqual( [ 2, 1 ] );
		expect( rows[ 0 ].scale ).toBeCloseTo( 1.15 );
	} );

	test( 'shrinks a row when that is closer to the original size than stretching', () => {
		const rows = liquipedia.gallery.splitRows( [ item( 100 ), item( 100 ), item( 100 ) ], 280 );
		expect( rows.map( ( row ) => row.items.length ) ).toEqual( [ 3 ] );
		expect( rows[ 0 ].scale ).toBeCloseTo( 280 / 300 );
	} );

	test( 'never stretches the last row', () => {
		const rows = liquipedia.gallery.splitRows( [ item( 100 ), item( 100 ) ], 1000 );
		expect( rows ).toHaveLength( 1 );
		expect( rows[ 0 ].scale ).toBe( 1 );
	} );

	test( 'stretches the last row only as far as the row before it', () => {
		const rows = liquipedia.gallery.splitRows( [ item( 100 ), item( 100 ), item( 100 ), item( 100 ) ], 230 );
		expect( rows.map( ( row ) => row.items.length ) ).toEqual( [ 2, 2 ] );
		expect( rows[ 1 ].scale ).toBeCloseTo( rows[ 0 ].scale );
	} );

	test( 'counts items without a scalable image as fixed width', () => {
		const rows = liquipedia.gallery.splitRows( [ item( 0, 150 ), item( 100 ), item( 100 ) ], 300 );
		expect( rows[ 0 ].items ).toHaveLength( 3 );
		expect( rows[ 0 ].scale ).toBeCloseTo( 150 / 200 );
	} );

	test( 'counts narrow images at their minimum width until they outgrow it', () => {
		const narrow = () => item( 50, 4, 60 );
		// At 1.25 the images are 62.67px wide: 3 * ( 4 + 62.67 ) = 200
		const rows = liquipedia.gallery.splitRows( [ narrow(), narrow(), narrow(), narrow() ], 200 );
		expect( rows.map( ( row ) => row.items.length ) ).toEqual( [ 3, 1 ] );
		expect( rows[ 0 ].scale ).toBeCloseTo( 188 / 150 );

		// The other image fills the row before the narrow one outgrows its minimum
		const mixed = liquipedia.gallery.splitRows( [ item( 30, 0, 60 ), item( 100 ), item( 100 ) ], 170 );
		expect( mixed[ 0 ].items ).toHaveLength( 2 );
		expect( mixed[ 0 ].scale ).toBeCloseTo( 1.1 );
	} );

	test( 'does not stretch beyond the served image resolution', () => {
		const rows = liquipedia.gallery.splitRows( [ item( 100 ), item( 400 ) ], 200 );
		expect( rows[ 0 ].items ).toHaveLength( 1 );
		expect( rows[ 0 ].scale ).toBe( liquipedia.gallery.MAX_SCALE );
	} );

	test( 'keeps space that does not scale out of the scaled width', () => {
		const rows = liquipedia.gallery.splitRows( [ item( 100, 10 ), item( 100, 10 ), item( 100, 10 ) ], 250 );
		expect( rows[ 0 ].scale ).toBeCloseTo( 230 / 200 );
	} );

	test( 'resizes image, thumb, item and caption together', () => {
		const gallery = renderGallery( 'packed-overlay', [ packedBox( 100, 50, true ), packedBox( 100, 50, true ),
			packedBox( 100, 50, true ) ], 240 );
		liquipedia.gallery.layout( gallery );

		const box = gallery.querySelector( 'li' );
		expect( box.querySelector( 'img' ).getAttribute( 'width' ) ).toBe( '118' );
		expect( box.querySelector( 'img' ).getAttribute( 'height' ) ).toBe( '59' );
		expect( box.querySelector( '.thumb' ).style.width ).toBe( '118px' );
		expect( box.style.width ).toBe( '120px' );
		expect( box.querySelector( ':scope > div' ).style.width ).toBe( '120px' );
		expect( box.querySelector( '.gallerytextwrapper' ).style.width ).toBe( '98px' );
	} );

	test( 'scales from the original size when the width changes again', () => {
		const gallery = renderGallery( 'packed', [ packedBox( 100, 50 ), packedBox( 100, 50 ),
			packedBox( 100, 50 ) ], 254 );
		liquipedia.gallery.layout( gallery );
		Object.defineProperty( gallery, 'clientWidth', { value: 1000, configurable: true } );
		liquipedia.gallery.layout( gallery );

		gallery.querySelectorAll( 'img' ).forEach( ( img ) => {
			expect( img.getAttribute( 'width' ) ).toBe( '100' );
		} );
	} );

	test( 'keeps the minimum thumb width for narrow images', () => {
		document.body.innerHTML = `<ul class="gallery mw-gallery-packed"><li class="gallerybox" style="width: 62px">
			<div style="width: 62px"><div class="thumb" style="width: 60px;">
				<img src="x.png" width="30" height="120"></div></div></li></ul>`;
		const box = document.querySelector( 'li' );
		const narrowItem = liquipedia.gallery.readItem( box );
		expect( narrowItem.minWidth ).toBe( 60 );
		liquipedia.gallery.resizeItem( narrowItem, 1.5 );
		expect( box.querySelector( 'img' ).getAttribute( 'width' ) ).toBe( '45' );
		expect( box.querySelector( '.thumb' ).style.width ).toBe( '60px' );
		expect( box.style.width ).toBe( '62px' );
	} );

	test( 'resizes separate light and dark mode images', () => {
		document.body.innerHTML = `<ul class="gallery mw-gallery-packed"><li class="gallerybox" style="width: 104px">
			<div style="width: 104px"><div class="thumb" style="width: 100px;"><div>
				<span class="show-when-light-mode"><img src="x.png" width="100" height="50"></span>
				<span class="show-when-dark-mode"><img src="y.png" width="100" height="60"></span>
			</div></div></div></li></ul>`;
		const box = document.querySelector( 'li' );
		liquipedia.gallery.resizeItem( liquipedia.gallery.readItem( box ), 1.5 );
		liquipedia.gallery.resizeItem( liquipedia.gallery.readItem( box ), 1.2 );
		expect( Array.from( box.querySelectorAll( 'img' ) ).map( ( img ) => [ img.getAttribute( 'width' ),
			img.getAttribute( 'height' ) ] ) ).toEqual( [ [ '120', '60' ], [ '120', '72' ] ] );
		expect( box.querySelector( '.thumb' ).style.width ).toBe( '120px' );
	} );

	test( 'lets other thumbs shrink below the minimum with their image', () => {
		const gallery = renderGallery( 'packed', [ packedBox( 60, 120 ) ], 300 );
		const box = gallery.querySelector( 'li' );
		liquipedia.gallery.resizeItem( liquipedia.gallery.readItem( box ), 0.5 );
		expect( box.querySelector( '.thumb' ).style.width ).toBe( '30px' );
		expect( box.style.width ).toBe( '32px' );
	} );

	test( 'observes each gallery once when initialised again', () => {
		const observed = [];
		liquipedia.gallery.observer = { observe: ( element ) => observed.push( element ) };
		renderGallery( 'packed', [ packedBox( 100, 50 ) ], 300 );
		liquipedia.gallery.init();
		liquipedia.gallery.init();
		expect( observed ).toHaveLength( 1 );
	} );

	test( 'leaves hidden galleries alone', () => {
		const gallery = renderGallery( 'packed', [ packedBox( 100, 50 ) ], 0 );
		liquipedia.gallery.layout( gallery );
		expect( gallery.querySelector( 'img' ).getAttribute( 'width' ) ).toBe( '100' );
	} );

	test( 'leaves galleries on LakesideView alone', () => {
		document.body.className = 'skin-lakesideview';
		const gallery = renderGallery( 'packed', [ packedBox( 100, 50 ), packedBox( 100, 50 ),
			packedBox( 100, 50 ) ], 240 );
		liquipedia.gallery.init();
		expect( gallery.dataset.galleryObserved ).toBeUndefined();
		expect( gallery.querySelector( 'img' ).getAttribute( 'width' ) ).toBe( '100' );
	} );
} );
