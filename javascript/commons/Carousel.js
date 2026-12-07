/**
 * A `.carousel` element holds the scroll controls (`.carousel-button--left/right`, optional `.carousel-fade--*`)
 * and one or more `.carousel-content` elements containing `.carousel-item`s.
 *
 * The controls act on whichever `.carousel-content` is currently displayed. This allows the controls to be placed
 * apart from the content (e.g. in a panel header), to drive several contents of which only one is shown at a time
 * (e.g. inside a toggle area) and to keep working when the content is replaced (e.g. by filter buttons).
 *
 * Set `data-carousel-controls="disable"` on the `.carousel` element to disable the buttons at either end instead of
 * hiding them.
 */
class LiquipediaCarousel {
	/**
	 * @type {LiquipediaCarousel[]}
	 */
	static carousels = [];

	/**
	 * Distance in pixels the pointer has to move before a press turns into a drag
	 *
	 * @return {number}
	 */
	static get DRAG_THRESHOLD() {
		return 5;
	}

	/**
	 * Velocity in pixels per millisecond from which the end of a drag counts as a fling
	 *
	 * @return {number}
	 */
	static get FLING_THRESHOLD() {
		return 0.3;
	}

	/**
	 * A fling comes to rest on the item nearest to where its velocity would carry it in this many milliseconds
	 *
	 * @return {number}
	 */
	static get FLING_DURATION() {
		return 300;
	}

	static resizeListenerAdded = false;

	static refreshScheduled = false;

	static scheduleRefresh() {
		if ( LiquipediaCarousel.refreshScheduled ) {
			return;
		}
		LiquipediaCarousel.refreshScheduled = true;
		const requestFrame = window.requestAnimationFrame || ( ( cb ) => setTimeout( cb, 0 ) );
		requestFrame( () => {
			LiquipediaCarousel.refreshScheduled = false;
			LiquipediaCarousel.handleResize();
		} );
	}

	static init() {
		const carouselElements = document.querySelectorAll( '.carousel' );
		if ( !carouselElements.length ) {
			return;
		}

		carouselElements.forEach( ( carousel ) => {
			new LiquipediaCarousel( carousel ).initialize();
		} );

		if ( !LiquipediaCarousel.resizeListenerAdded ) {
			let resizeTimeout;
			window.addEventListener( 'resize', () => {
				clearTimeout( resizeTimeout );
				resizeTimeout = setTimeout( LiquipediaCarousel.handleResize, 150 );
			} );
			LiquipediaCarousel.resizeListenerAdded = true;
		}

		// Content of already initialized carousels may have been replaced
		LiquipediaCarousel.scheduleRefresh();
	}

	/**
	 * @param {HTMLElement} element
	 */
	constructor( element ) {
		this.carouselElement = element;
	}

	isInitialized() {
		return this.carouselElement.dataset.carouselInitialized === 'true';
	}

	initialize() {
		if ( this.isInitialized() ) {
			return;
		}

		const carousel = this.carouselElement;

		this.controls = {
			left: [
				carousel.querySelector( '.carousel-button--left' ),
				carousel.querySelector( '.carousel-fade--left' )
			],
			right: [
				carousel.querySelector( '.carousel-button--right' ),
				carousel.querySelector( '.carousel-fade--right' )
			]
		};

		if ( !this.controls.left[ 0 ] || !this.controls.right[ 0 ] ) {
			return;
		}

		carousel.dataset.carouselInitialized = 'true';
		this.disableControls = carousel.dataset.carouselControls === 'disable';

		LiquipediaCarousel.carousels.push( this );
		this.updateButtonVisibility();

		LiquipediaCarousel.bindActivation( this.controls.left[ 0 ], () => this.scroll( -1 ) );
		LiquipediaCarousel.bindActivation( this.controls.right[ 0 ], () => this.scroll( 1 ) );

		// Scroll events do not bubble, so listen in the capture phase.
		// This also covers content that is inserted after initialization.
		let scrollTimeout;
		carousel.addEventListener( 'scroll', ( event ) => {
			if ( !this.ownsContent( event.target ) ) {
				return;
			}
			clearTimeout( scrollTimeout );
			scrollTimeout = setTimeout( () => {
				// Settled, so the next press starts from here
				this.pendingTarget = null;
				// A fling has arrived at its item, where snapping holds it
				event.target.classList.remove( 'carousel-content--settling' );
				this.updateButtonVisibility();
			}, 50 );
		}, true );

		// Switching tabs of a toggle area changes which content is displayed
		carousel.addEventListener( 'click', ( event ) => {
			if ( event.target instanceof Element && event.target.closest( '.toggle-area-button' ) ) {
				LiquipediaCarousel.scheduleRefresh();
			}
		} );

		this.bindDragScroll();

		// If the carousel is initialized while hidden (e.g. inside a collapsible or content switch),
		// its measurements are 0. Observe size changes so it self-heals once it becomes visible.
		const ro = new ResizeObserver( LiquipediaCarousel.scheduleRefresh );
		ro.observe( carousel );
		this.resizeObserver = ro;
	}

	/**
	 * Let a mouse scroll the content by dragging it. Touch input scrolls natively.
	 * Listeners are delegated from the carousel element so that replaced content keeps working.
	 */
	bindDragScroll() {
		/**
		 * @param {EventTarget} target
		 * @return {HTMLElement?}
		 */
		const getScrollableContent = ( target ) => {
			const content = target instanceof Element ? target.closest( '.carousel-content' ) : null;
			return content && this.ownsContent( content ) && content.scrollWidth > content.clientWidth ? content : null;
		};

		this.carouselElement.addEventListener( 'pointerdown', ( event ) => {
			if ( event.pointerType !== 'mouse' || event.button !== 0 ) {
				return;
			}
			// Popovers (e.g. dropdowns) are rendered on top but still live inside the items
			if ( event.target instanceof Element &&
				event.target.closest( '[popover], input, textarea, select, [contenteditable]' )
			) {
				return;
			}
			const content = getScrollableContent( event.target );
			if ( content ) {
				LiquipediaCarousel.drag( content, event );
			}
		} );

		// Native drag and drop of links and images would take over the pointer
		this.carouselElement.addEventListener( 'dragstart', ( event ) => {
			if ( getScrollableContent( event.target ) ) {
				event.preventDefault();
			}
		} );
	}

	/**
	 * Snapping is off while dragging. On release the browser snaps to the nearest item again, while a fling scrolls
	 * on to an item in its direction first. WebKit neither snaps programmatic scrolls nor keeps their start position
	 * when snapping is turned back on, so the fling's item is picked here and snapping stays off until it arrives.
	 *
	 * @param {HTMLElement} content
	 * @param {PointerEvent} startEvent
	 */
	static drag( content, startEvent ) {
		let startX = startEvent.clientX;
		let startScrollLeft = 0;
		let isDragging = false;
		let last = { time: startEvent.timeStamp, x: startEvent.clientX };
		let velocity = 0;

		const onMove = ( event ) => {
			if ( event.pointerId !== startEvent.pointerId ) {
				return;
			}
			if ( !isDragging ) {
				// Below the threshold the press stays a regular click
				if ( Math.abs( event.clientX - startX ) < LiquipediaCarousel.DRAG_THRESHOLD ) {
					return;
				}
				// Sampled here, as a smooth scroll may still have been running at pointerdown
				startX = event.clientX;
				startScrollLeft = content.scrollLeft;
				isDragging = true;
				content.classList.add( 'carousel-content--dragging' );
				window.getSelection()?.removeAllRanges();
			}
			const elapsed = event.timeStamp - last.time;
			if ( elapsed > 0 ) {
				velocity = 0.8 * ( event.clientX - last.x ) / elapsed + 0.2 * velocity;
			}
			last = { time: event.timeStamp, x: event.clientX };
			content.scrollLeft = startScrollLeft - ( event.clientX - startX );
		};

		const onEnd = ( event ) => {
			if ( event.pointerId !== startEvent.pointerId ) {
				return;
			}
			document.removeEventListener( 'pointermove', onMove );
			document.removeEventListener( 'pointerup', onEnd );
			document.removeEventListener( 'pointercancel', onEnd );
			if ( !isDragging ) {
				return;
			}
			// Holding still before release is no fling
			const isFling = event.type === 'pointerup' && event.timeStamp - last.time < 100 &&
				Math.abs( velocity ) >= LiquipediaCarousel.FLING_THRESHOLD;
			const target = isFling ? LiquipediaCarousel.getFlingTarget( content, -velocity ) : null;
			if ( target !== null ) {
				content.classList.add( 'carousel-content--settling' );
				content.scrollTo( { left: target, behavior: LiquipediaCarousel.getScrollBehavior() } );
			}
			content.classList.remove( 'carousel-content--dragging' );
			if ( event.type === 'pointerup' ) {
				LiquipediaCarousel.suppressNextClick();
			}
		};

		document.addEventListener( 'pointermove', onMove );
		document.addEventListener( 'pointerup', onEnd );
		document.addEventListener( 'pointercancel', onEnd );
	}

	/**
	 * The item position in the direction of a fling that is nearest to where its velocity would carry it.
	 *
	 * @param {HTMLElement} content
	 * @param {number} velocity scroll velocity in pixels per millisecond
	 * @return {number?}
	 */
	static getFlingTarget( content, velocity ) {
		const from = content.scrollLeft;
		const projected = from + velocity * LiquipediaCarousel.FLING_DURATION;
		return LiquipediaCarousel.getSnapPositions( content )
			.filter( ( position ) => ( position - from ) * velocity >= 1 )
			.reduce( ( closest, position ) => (
				closest === null || Math.abs( position - projected ) < Math.abs( closest - projected ) ?
					position : closest
			), null );
	}

	/**
	 * Swallow the click that follows a drag, so it does not activate a link or control in an item.
	 */
	static suppressNextClick() {
		const onClick = ( event ) => {
			event.preventDefault();
			event.stopPropagation();
		};
		window.addEventListener( 'click', onClick, { capture: true, once: true } );
		// No click follows if the pointer was released outside of the element it was pressed on
		setTimeout( () => window.removeEventListener( 'click', onClick, { capture: true } ), 0 );
	}

	/**
	 * Sorted scroll positions aligning each displayed item (not of nested carousels) with the start, plus both ends.
	 *
	 * @param {HTMLElement} content
	 * @return {number[]}
	 */
	static getSnapPositions( content ) {
		const contentLeft = content.getBoundingClientRect().left;
		const maxScrollLeft = content.scrollWidth - content.clientWidth;
		const positions = Array.from( content.querySelectorAll( '.carousel-item' ) )
			.filter( ( item ) => item.closest( '.carousel-content' ) === content && item.getClientRects().length > 0 )
			.map( ( item ) => {
				const scrollMargin = parseFloat( window.getComputedStyle( item ).scrollMarginLeft ) || 0;
				const position = item.getBoundingClientRect().left - contentLeft + content.scrollLeft - scrollMargin;
				return Math.round( Math.min( Math.max( position, 0 ), maxScrollLeft ) );
			} );
		if ( !positions.length ) {
			return [];
		}
		return [ ...new Set( [ 0, ...positions, maxScrollLeft ] ) ].sort( ( a, b ) => a - b );
	}

	/**
	 * An explicit 'smooth' would override the reduced-motion handling in CSS
	 *
	 * @return {string}
	 */
	static getScrollBehavior() {
		return window.matchMedia( '(prefers-reduced-motion: reduce)' ).matches ? 'instant' : 'smooth';
	}

	/**
	 * Activate a control by pointer and keyboard.
	 * The controls are `role="button"` elements, as MediaWiki does not allow `<button>`, so Enter and Space are
	 * handled here the way a native button does: Enter on keydown, Space on keyup (only if it was also pressed on
	 * the control), without Space scrolling the page.
	 *
	 * @param {HTMLElement} element
	 * @param {function(): void} callback
	 */
	static bindActivation( element, callback ) {
		const activate = () => {
			if ( element.getAttribute( 'aria-disabled' ) !== 'true' ) {
				callback();
			}
		};
		element.addEventListener( 'click', activate );

		// Native buttons already turn Enter and Space into clicks
		if ( element instanceof HTMLButtonElement ) {
			return;
		}

		let spacePressed = false;
		element.addEventListener( 'keydown', ( event ) => {
			if ( event.key === 'Enter' ) {
				event.preventDefault();
				activate();
			} else if ( event.key === ' ' ) {
				event.preventDefault();
				spacePressed = true;
			}
		} );
		element.addEventListener( 'keyup', ( event ) => {
			if ( event.key === ' ' && spacePressed ) {
				event.preventDefault();
				spacePressed = false;
				activate();
			}
		} );
		element.addEventListener( 'blur', () => {
			spacePressed = false;
		} );
	}

	/**
	 * @param {EventTarget} element
	 * @return {boolean}
	 */
	ownsContent( element ) {
		return element instanceof Element &&
			element.classList.contains( 'carousel-content' ) &&
			element.closest( '.carousel' ) === this.carouselElement;
	}

	/**
	 * The content currently displayed, falling back to the first one.
	 *
	 * @return {HTMLElement?}
	 */
	getContent() {
		const contents = Array.from( this.carouselElement.querySelectorAll( '.carousel-content' ) )
			.filter( ( content ) => this.ownsContent( content ) );
		return contents.find( ( content ) => content.getClientRects().length > 0 ) ?? contents[ 0 ] ?? null;
	}

	/**
	 * Scroll to the adjacent item. Repeated presses step on from the pending target.
	 *
	 * @param {number} direction -1 or 1
	 */
	scroll( direction ) {
		const content = this.getContent();
		if ( !content ) {
			return;
		}

		const from = this.pendingTarget?.content === content ? this.pendingTarget.left : content.scrollLeft;
		const positions = LiquipediaCarousel.getSnapPositions( content );
		const target = direction > 0 ?
			Math.min( ...positions.filter( ( position ) => position > from + 1 ) ) :
			Math.max( ...positions.filter( ( position ) => position < from - 1 ) );
		if ( !Number.isFinite( target ) ) {
			return;
		}

		this.pendingTarget = { content, left: target };
		content.scrollTo( { left: target, behavior: LiquipediaCarousel.getScrollBehavior() } );
	}

	updateButtonVisibility() {
		const content = this.getContent();
		let atStart = true;
		let atEnd = true;
		if ( content ) {
			const { scrollLeft, scrollWidth, clientWidth } = content;
			atStart = scrollLeft <= 0;
			atEnd = scrollLeft >= scrollWidth - clientWidth;
			content.classList.toggle( 'carousel-content--draggable', !( atStart && atEnd ) );
		}

		// Read before toggling: hiding a focused control drops focus to the document
		const focused = document.activeElement;
		this.toggleControls( this.controls.left, atStart );
		this.toggleControls( this.controls.right, atEnd );
		this.redirectFocus( focused, atStart, atEnd );
	}

	/**
	 * Keep focus within the controls when the focused one becomes inactive at either end.
	 *
	 * @param {Element?} focused
	 * @param {boolean} atStart
	 * @param {boolean} atEnd
	 */
	redirectFocus( focused, atStart, atEnd ) {
		const left = this.controls.left[ 0 ];
		const right = this.controls.right[ 0 ];
		if ( focused === left && atStart && !atEnd ) {
			right.focus( { preventScroll: true } );
		} else if ( focused === right && atEnd && !atStart ) {
			left.focus( { preventScroll: true } );
		}
	}

	/**
	 * @param {(HTMLElement|null)[]} elements
	 * @param {boolean} isInactive
	 */
	toggleControls( elements, isInactive ) {
		elements.forEach( ( element ) => {
			if ( !element ) {
				return;
			}
			if ( this.disableControls && element.classList.contains( 'carousel-button' ) ) {
				element.classList.toggle( 'carousel-button--disabled', isInactive );
				element.setAttribute( 'aria-disabled', String( isInactive ) );
				element.setAttribute( 'tabindex', isInactive ? '-1' : '0' );
				return;
			}
			element.style.display = isInactive ? 'none' : '';
		} );
	}

	static handleResize() {
		LiquipediaCarousel.carousels.forEach( ( carousel ) => {
			carousel.updateButtonVisibility();
		} );
	}
}

liquipedia.carousel = LiquipediaCarousel;
liquipedia.core.modules.push( 'carousel' );
