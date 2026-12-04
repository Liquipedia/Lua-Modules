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
 *
 * With a mouse, the content can also be scrolled by dragging it. Touch input scrolls natively.
 */
class LiquipediaCarousel {
	/**
	 * @type {LiquipediaCarousel[]}
	 */
	static carousels = [];

	/**
	 * Distance in pixels the pointer has to move before a press turns into a drag
	 */
	static DRAG_THRESHOLD = 5;

	/**
	 * Time span in milliseconds over which the velocity at the end of a drag is measured
	 */
	static VELOCITY_WINDOW = 100;

	/**
	 * Velocity in pixels per millisecond from which the end of a drag counts as a fling
	 */
	static FLING_THRESHOLD = 0.2;

	/**
	 * Share of the velocity a fling keeps per millisecond, which determines how far it glides
	 */
	static DECELERATION = 0.997;

	/**
	 * Duration in milliseconds of the scroll to an item when there is no fling
	 */
	static SNAP_DURATION = 300;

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
	 * Let a mouse scroll the content by dragging it.
	 * Listeners are delegated from the carousel element so that replaced content keeps working.
	 */
	bindDragScroll() {
		const carousel = this.carouselElement;

		/**
		 * @param {EventTarget} target
		 * @return {HTMLElement?}
		 */
		const getScrollableContent = ( target ) => {
			const content = target instanceof Element ? target.closest( '.carousel-content' ) : null;
			if ( !content || !this.ownsContent( content ) || content.scrollWidth <= content.clientWidth ) {
				return null;
			}
			return content;
		};

		carousel.addEventListener( 'pointerdown', ( event ) => {
			if ( event.pointerType !== 'mouse' ) {
				// Touch and pen scroll natively
				this.stopGlide();
				return;
			} else if ( event.button !== 0 ) {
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
				this.startDrag( content, event );
			}
		} );

		// Native drag and drop of links and images would take over the pointer
		carousel.addEventListener( 'dragstart', ( event ) => {
			if ( getScrollableContent( event.target ) ) {
				event.preventDefault();
			}
		} );

		// Other ways of scrolling take over from a glide
		carousel.addEventListener( 'wheel', () => this.stopGlide(), { passive: true } );
	}

	/**
	 * @param {HTMLElement} content
	 * @param {PointerEvent} startEvent
	 */
	startDrag( content, startEvent ) {
		const pointerId = startEvent.pointerId;
		let startX = startEvent.clientX;
		let startScrollLeft = content.scrollLeft;
		let samples = [ { time: startEvent.timeStamp, x: startEvent.clientX } ];
		let isDragging = false;

		const beginDrag = () => {
			isDragging = true;
			this.pendingTarget = null;
			content.classList.add( 'carousel-content--dragging' );
			content.setPointerCapture( pointerId );
		};

		// Like with touch, grabbing a gliding carousel stops it and holds on to it
		if ( this.glide?.content === content ) {
			beginDrag();
			this.stopGlide();
			startScrollLeft = content.scrollLeft;
		}

		const onMove = ( event ) => {
			if ( event.pointerId !== pointerId ) {
				return;
			}
			samples.push( { time: event.timeStamp, x: event.clientX } );
			samples = samples.filter(
				( sample ) => event.timeStamp - sample.time <= LiquipediaCarousel.VELOCITY_WINDOW
			);

			if ( !isDragging ) {
				// Below the threshold the press stays a regular click
				if ( Math.abs( event.clientX - startX ) < LiquipediaCarousel.DRAG_THRESHOLD ) {
					return;
				}
				// Rebase, so the content jumps neither by the threshold nor back from a running smooth scroll
				startX = event.clientX;
				startScrollLeft = content.scrollLeft;
				beginDrag();
			}
			const selection = window.getSelection();
			if ( selection && !selection.isCollapsed ) {
				selection.removeAllRanges();
			}
			content.scrollLeft = startScrollLeft - ( event.clientX - startX );
		};

		const onEnd = ( event ) => {
			if ( event.pointerId !== pointerId ) {
				return;
			}
			document.removeEventListener( 'pointermove', onMove );
			document.removeEventListener( 'pointerup', onEnd );
			document.removeEventListener( 'pointercancel', onEnd );
			if ( !isDragging ) {
				return;
			}
			if ( event.type === 'pointerup' ) {
				LiquipediaCarousel.suppressNextClick();
			}
			// The content scrolls against the pointer
			const velocity = event.type === 'pointerup' ?
				-LiquipediaCarousel.getVelocity( samples, event.timeStamp ) :
				0;
			this.release( content, velocity );
			content.classList.remove( 'carousel-content--dragging' );
		};

		document.addEventListener( 'pointermove', onMove );
		document.addEventListener( 'pointerup', onEnd );
		document.addEventListener( 'pointercancel', onEnd );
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
	 * Velocity of the pointer in pixels per millisecond over the last moments of a drag.
	 * It is 0 if the pointer was held still before release.
	 *
	 * @param {{time: number, x: number}[]} samples
	 * @param {number} now
	 * @return {number}
	 */
	static getVelocity( samples, now ) {
		const recent = samples.filter( ( sample ) => now - sample.time <= LiquipediaCarousel.VELOCITY_WINDOW );
		if ( recent.length < 2 ) {
			return 0;
		}
		const first = recent[ 0 ];
		const last = recent[ recent.length - 1 ];
		const duration = last.time - first.time;
		return duration > 0 ? ( last.x - first.x ) / duration : 0;
	}

	/**
	 * Let the content glide on with the velocity it was released with and come to rest on an item, like a touch
	 * scroll does. Snapping is disabled while dragging and stays disabled during the glide, as the browser would
	 * otherwise snap on its own.
	 *
	 * @param {HTMLElement} content
	 * @param {number} velocity scroll velocity in pixels per millisecond
	 */
	release( content, velocity ) {
		const start = content.scrollLeft;
		const target = LiquipediaCarousel.getSnapTarget( content, velocity );
		if ( target === null || Math.abs( target - start ) < 1 ) {
			return;
		}

		if ( LiquipediaCarousel.getScrollBehavior() === 'instant' ) {
			content.scrollLeft = target;
			return;
		}

		const distance = target - start;
		const isFling = Math.abs( velocity ) >= LiquipediaCarousel.FLING_THRESHOLD &&
			Math.sign( velocity ) === Math.sign( distance );
		// An ease-out cubic starts at 3 * distance / duration, so this continues at the release velocity
		const duration = isFling ?
			Math.min( Math.max( 3 * Math.abs( distance / velocity ), 200 ), 1500 ) :
			LiquipediaCarousel.SNAP_DURATION;

		let startTime = null;
		const step = ( now ) => {
			startTime ??= now;
			const progress = Math.min( ( now - startTime ) / duration, 1 );
			content.scrollLeft = start + distance * ( 1 - ( 1 - progress ) ** 3 );
			if ( progress < 1 ) {
				this.glide.frame = window.requestAnimationFrame( step );
			} else {
				this.stopGlide();
			}
		};

		this.stopGlide();
		content.classList.add( 'carousel-content--settling' );
		this.glide = { content, frame: window.requestAnimationFrame( step ) };
	}

	/**
	 * Stop a glide where it is. Snapping takes over again from there.
	 */
	stopGlide() {
		if ( !this.glide ) {
			return;
		}
		window.cancelAnimationFrame( this.glide.frame );
		this.glide.content.classList.remove( 'carousel-content--settling' );
		this.glide = null;
	}

	/**
	 * The item position nearest to where the content would come to rest if it decelerated from the given velocity.
	 * A fling never comes to rest against its direction.
	 *
	 * @param {HTMLElement} content
	 * @param {number} velocity scroll velocity in pixels per millisecond
	 * @return {number?}
	 */
	static getSnapTarget( content, velocity ) {
		const { scrollLeft } = content;
		const positions = LiquipediaCarousel.getSnapPositions( content );
		if ( !positions.length ) {
			return null;
		}

		const isFling = Math.abs( velocity ) >= LiquipediaCarousel.FLING_THRESHOLD;
		const deceleration = LiquipediaCarousel.DECELERATION;
		const restingPoint = isFling ? scrollLeft + velocity * deceleration / ( 1 - deceleration ) : scrollLeft;

		const ahead = positions.filter( ( position ) => ( position - scrollLeft ) * velocity >= 0 );
		const candidates = isFling && ahead.length ? ahead : positions;
		const distance = ( position ) => Math.abs( position - restingPoint );
		return candidates.reduce(
			( closest, position ) => ( distance( position ) < distance( closest ) ? position : closest )
		);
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

		this.stopGlide();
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
