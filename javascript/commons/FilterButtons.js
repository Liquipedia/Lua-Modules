/*******************************************************************************
 Template(s): Filter buttons
 Author(s): Elysienna (original), iMarbot (refactor), SyntacticSalt (template expansion)
 *******************************************************************************/
/**
 * ### Liquipedia Filter Buttons
 * #### Filter buttons/groups
 * ```html
 * <span data-filter data-filter-effect="fade" data-filter-group="group1">
 *   <span data-filter-on="all">All</span>
 *   <span data-filter-on="cat1" class="filter-button--active">Category 1</span>
 *   <span data-filter-on="cat2">Category 2</span>
 * </span>
 * ```
 *
 * - `data-filter` (required): property on the container to group the buttons within into the given group
 * - `data-filter-group` (encouraged): unique identifier for group, used to determine which items to filter on the page.
 *     Note: this attribute is technically not required as long as one instance of the module is being used.
 *           When using multiple on a single page, ALWAYS use this attribute to distinguish between button/item groups
 * - `data-filter-effect` (optional): options are [fade,bounce,none]. When omitted, no effect is used.
 * - `data-filter-on` (required): clicking this element will toggle the items with the passed category
 *     (matching on `data-filter-category` on the items). Can also be 'all' to toggle all items.
 * Note: the class 'filter-button--active' may be given to pre-filter items on load.
 *
 * #### Filterable items
 * ```html
 * <span data-filter-group="group1" data-filter-category="cat1">cat1</span>
 * <span data-filter-group="group1" data-filter-category="cat2">cat2</span>
 * <span data-filter-group="group1" data-filter-categories="cat1,cat2">cat1 and cat2</span>
 * ```
 *
 * - `data-filter-group` (encouraged): group identifier for which the button group can interact with the item.
 *     Note: See data-filter-group in Filter buttons above as to why it is encouraged to always provide.
 * - `data-filter-category` (required†): single identifier for 'data-filter-on'
 * - `data-filter-categories` (required†): comma-separated list of identifiers for 'data-filter-on'
 *
 * † either one of these are required, but not both, though both can be used and will be appended together.
 *
 * #### Replacement by template with filter options
 * ```html
 * <div data-filter-expansion-template="TemplateName" data-filter-groups="group1,group2">Default content</div>
 * ```
 * - `data-filter-expansion-template` (required): The template to expand with the current filter options.
 *   Expanded template will replace default content.
 * - `data-filter-groups` (required): Identify which filter groups the template will receive current parameters from.
 *   Should correspond to appropriate filter button groups used on the page.
 *   For each group, the template will receive a parameter groupName holding the currently active group settings.
 *
 * #### Self-hiding filterable item groups
 * Just adding this data attribute (no actual value needed) will create a group of filterable items. This group will
 * then hide itself entierly if all the items contained within it are also hidden. Useful to hide categorizing heading
 * items. Optionally can also add an effect type as with items which will be used on the whole group as well. The groups
 * can also be nested, but, this will still check filterable items and not whether child groups themselves are hidden.
 * Can also add a fallback item as a direct child of the group using `data-filter-hideable-group-fallback`; this item
 * will instead be shown when the group is determined to be hidden instead of hiding the actual group element. Finally,
 * optionally, can set a custom class to use when the group is hidden with `data-filter-hidden-class`; defaults to class
 * `filter-category--hidden-group` otherwise.
 * ```html
 * <div data-filter-hideable-group data-filter-effect="fade" data-filter-hidden-class="filter-category--hidden-group">
 *   <span data-filter-group="group1" data-filter-category="cat1">cat1</span>
 *   <span data-filter-group="group1" data-filter-category="cat2">cat2</span>
 *   <span data-filter-hideable-group-fallback>DEFAULT CONTENT</span>
 * </div>
 * ```
 *
 * #### Filter popover with staged changes
 * Filter groups can be placed in a popover, where they are shown as checkboxes and only applied once confirmed.
 * A group with nothing checked selects nothing; template expansions receive `none` for it.
 * ```html
 * <div data-filter-popover>
 *   <div data-filter-popover-toggle>Filter <span data-filter-popover-count></span></div>
 *   <div class="filter-popover__panel">
 *     <span data-filter-popover-category-count="group1"></span>
 *     <span data-filter-popover-toggle-all="group1" data-label-clear="Clear" data-label-select-all="Select all"></span>
 *     <div data-filter data-filter-staged data-filter-group="group1">
 *       <div data-filter-on="cat1" data-filter-default="true" role="checkbox">Category 1</div>
 *       <div data-filter-on="cat2" role="checkbox">Category 2</div>
 *     </div>
 *     <div data-filter-popover-action="reset">Reset</div>
 *     <div data-filter-popover-action="cancel">Cancel</div>
 *     <div data-filter-popover-action="apply">Apply</div>
 *   </div>
 * </div>
 * ```
 * - `data-filter-staged` (required): marks a filter group as part of a popover. Its buttons are the direct children
 *     with `data-filter-on`; there is no 'all' button. A button is only active by default if it has
 *     `data-filter-default="true"`. A 'curated' button shows only curated items instead of the other filters of
 *     the group, and is checked by default with `data-filter-default-curated="true"` on the group.
 * - `data-filter-popover-toggle` (required): replaced by a button opening the popover.
 * - `data-filter-popover-count` (optional): shows the number of applied filters.
 * - `data-filter-popover-category-count` / `data-filter-popover-toggle-all` (optional): the number of checked
 *     filters of a group, and a control to check all of them, or to clear them once all are checked.
 *
 * #### Filterable items counters
 * Filterable items can be counted and the value updated in a separate counter location.
 *
 * Counting can be done using a hideable group where only top-level hidable items will be counted.
 * ```html
 * <span data-filter-counter="counter1">0</span>
 * <div data-filter-hideable-group data-filter-effect="fade" data-filter-count="counter1">
 *   <span data-filter-group="group1" data-filter-category="cat1">cat1</span>
 *   <span data-filter-group="group1" data-filter-category="cat2">cat2</span>
 * </div>
 * ```
 * Counting can also be done on a per-item level where any item is tied to a counter.
 * ```html
 * <span data-filter-counter="counter2">0</span>
 * <div>
 *   <span data-filter-group="group1" data-filter-category="cat1" data-filter-count="counter2">cat1</span>
 *   <span data-filter-group="group1" data-filter-category="cat2" data-filter-count="counter2">cat2</span>
 * </div>
 * ```
 */

/**
 * A button toggling one filter of its group, or all of them ('all'), or only curated items ('curated').
 */
class FilterButton {
	/**
	 * @param {HTMLElement} element
	 */
	constructor( element ) {
		this.element = element;
		this.filter = element.dataset.filterOn ?? '';
		this.active = true;
		element.setAttribute( 'tabindex', '0' );
	}

	/**
	 * @return {boolean?} the default declared with `data-filter-default`, if any
	 */
	get filterDefault() {
		switch ( this.element.dataset.filterDefault ) {
			case 'true':
				return true;
			case 'false':
				return false;
			default:
				return null;
		}
	}

	/**
	 * @param {boolean} staged whether the button belongs to a staged group
	 * @return {boolean}
	 */
	isActiveByDefault( staged ) {
		// Buttons of staged groups are not styled as active, so they declare their default explicitly
		if ( staged ) {
			return this.filterDefault === true;
		}
		return this.filterDefault !== false && this.element.classList.contains( 'filter-button--active' );
	}

	/**
	 * @param {string} activeClass
	 */
	render( activeClass ) {
		this.element.classList.toggle( activeClass, this.active );
	}
}

/**
 * An element shown or hidden depending on the filters of its group.
 */
class FilterableItem {
	/**
	 * @param {HTMLElement} element
	 */
	constructor( element ) {
		this.element = element;
		/** @type {string[]} */
		this.categories = element.dataset.filterCategories?.split( ',' ) ?? [];
		if ( element.dataset.filterCategory ) {
			this.categories.push( element.dataset.filterCategory );
		}
		this.curated = element.dataset.curated !== undefined;
		/** @type {string|undefined} */
		this.counter = element.dataset.filterCount;
		this.hidden = false;
	}

	/**
	 * @param {Object<string, boolean>} filterStates
	 * @param {boolean} curated whether only curated items are shown
	 */
	update( filterStates, curated ) {
		if ( curated ) {
			this.hidden = !this.curated;
		} else {
			this.hidden = !this.categories.every( ( category ) => filterStates[ category ] );
		}
	}

	/**
	 * @param {string} hiddenClass
	 * @param {string} effectClass
	 */
	render( hiddenClass, effectClass ) {
		if ( this.hidden ) {
			this.element.classList.remove( effectClass );
			this.element.classList.add( hiddenClass );
		} else {
			this.element.classList.replace( hiddenClass, effectClass );
		}
	}
}

/**
 * A group of filter buttons and the filterable items they control.
 */
class FilterGroup {
	// Template parameter for a staged group with nothing checked; keep in sync with Module:MatchTicker/Custom
	static NOTHING_SELECTED = 'none';

	/**
	 * @param {HTMLElement} buttonsDiv
	 * @param {string} name
	 * @param {Object|undefined} storedState the group's entry in local storage
	 * @param {string} fallbackFilterEffect
	 */
	constructor( buttonsDiv, name, storedState, fallbackFilterEffect ) {
		this.name = name;
		this.staged = buttonsDiv.dataset.filterStaged !== undefined;
		/** @type {Object<string, FilterButton>} */
		this.buttons = {};
		/** @type {FilterButton|undefined} */
		this.allButton = undefined;
		/** @type {FilterButton|undefined} */
		this.curatedButton = undefined;
		/** @type {string[]} */
		this.alwaysActive = buttonsDiv.dataset.filterAlwaysActive?.split( ',' ) ?? [];
		this.effectClass = 'filter-effect-' + ( buttonsDiv.dataset.filterEffect ?? fallbackFilterEffect );
		/** @type {Object<string, boolean>} */
		this.filterStates = {};
		/** @type {Object<string, boolean>} */
		this.defaultStates = {};
		this.defaultCurated = buttonsDiv.dataset.filterDefaultCurated === 'true';
		this.curated = storedState?.curated ?? this.defaultCurated;
		/** @type {FilterableItem[]} */
		this.filterableItems = [];
		/** @type {Object<string, boolean>} checked states of a staged group while it is being edited */
		this.pendingStates = {};
		this.pendingCurated = false;

		const buttonSelector = this.staged ? ':scope > [data-filter-on]' : ':scope > .filter-button';
		buttonsDiv.querySelectorAll( buttonSelector ).forEach( ( buttonElement ) => {
			this.addButton( buttonElement, storedState );
		} );
	}

	/**
	 * @param {HTMLElement} buttonElement
	 * @param {Object|undefined} storedState
	 */
	addButton( buttonElement, storedState ) {
		const button = new FilterButton( buttonElement );
		const filter = button.filter;
		switch ( filter ) {
			case 'curated':
			case 'all':
				this[ filter + 'Button' ] = button;
				break;
			default: {
				const defaultState = button.isActiveByDefault( this.staged );
				this.buttons[ filter ] = button;
				this.filterStates[ filter ] = storedState?.filterStates[ filter ] ?? defaultState;
				this.defaultStates[ filter ] = defaultState;
			}
		}
	}

	/**
	 * @return {FilterButton[]}
	 */
	getButtons() {
		return [ ...Object.values( this.buttons ), this.allButton, this.curatedButton ]
			.filter( ( button ) => button !== undefined );
	}

	/**
	 * Applies a click on one of the group's buttons to the filter states.
	 *
	 * @param {FilterButton} button
	 */
	toggle( button ) {
		switch ( button.filter ) {
			case 'all':
				Object.keys( this.filterStates ).forEach( ( filter ) => {
					if ( !this.alwaysActive.includes( filter ) ) {
						this.filterStates[ filter ] = !button.active;
					}
				} );
				this.curated = false;
				break;
			case 'curated':
				this.curated = !button.active;
				break;
			default:
				this.filterStates[ button.filter ] = !button.active;
				this.curated = false;
		}
	}

	/**
	 * Derives the state of the buttons and filterable items from the filter states.
	 */
	update() {
		let allState = true;

		Object.values( this.buttons ).forEach( ( button ) => {
			if ( this.curated ) {
				button.active = false;
				allState = false;
			} else {
				button.active = this.filterStates[ button.filter ];
				allState = allState && button.active;
			}
		} );

		if ( this.allButton ) {
			this.allButton.active = allState;
		}
		if ( this.curatedButton ) {
			this.curatedButton.active = this.curated;
		}

		this.filterableItems.forEach( ( filterableItem ) => {
			filterableItem.update( this.filterStates, this.curated );
		} );
	}

	/**
	 * @return {boolean}
	 */
	isDefault() {
		if ( this.curated || this.defaultCurated ) {
			return this.curated === this.defaultCurated;
		}
		return Object.keys( this.filterStates ).every(
			( filter ) => this.filterStates[ filter ] === this.defaultStates[ filter ]
		);
	}

	/**
	 * @return {string} the group's current settings as a template parameter
	 */
	toTemplateParameter() {
		if ( this.curated ) {
			return this.name + '=curated';
		}
		const activeFilters = Object.keys( this.filterStates ).filter( ( filter ) => this.filterStates[ filter ] );
		// A blank parameter would read as unrestricted
		if ( activeFilters.length === 0 && this.staged ) {
			return this.name + '=' + FilterGroup.NOTHING_SELECTED;
		}
		return this.name + '=' + activeFilters.toString();
	}

	/**
	 * @return {Object} the group's entry in local storage
	 */
	toStoredState() {
		return { filterStates: this.filterStates, curated: this.curated };
	}

	/**
	 * @param {Object<string, boolean>} checkedStates
	 * @return {number}
	 */
	static countChecked( checkedStates ) {
		return Object.values( checkedStates ).filter( Boolean ).length;
	}

	/**
	 * Only curated items are shown instead of the other filters, so they are unchecked while curated is checked.
	 *
	 * @param {Object<string, boolean>} checkedStates
	 * @param {boolean} curated
	 */
	setPendingStates( checkedStates, curated ) {
		this.pendingCurated = curated;
		this.pendingStates = Object.fromEntries(
			Object.entries( checkedStates ).map( ( [ filter, checked ] ) => [ filter, !curated && checked ] )
		);
	}

	/**
	 * Starts editing a staged group from its applied filters.
	 */
	loadPendingStates() {
		this.setPendingStates( this.filterStates, this.curated );
	}

	resetPendingStates() {
		this.setPendingStates( this.defaultStates, this.defaultCurated );
	}

	/**
	 * @param {string} filter
	 */
	togglePending( filter ) {
		this.pendingStates[ filter ] = !this.pendingStates[ filter ];
		if ( this.pendingStates[ filter ] ) {
			this.pendingCurated = false;
		}
	}

	togglePendingCurated() {
		this.setPendingStates( this.pendingStates, !this.pendingCurated );
	}

	/**
	 * Clears every filter if all are checked, and checks them all otherwise; curated is unchecked either way.
	 */
	togglePendingAll() {
		const newState = !this.isAllPending();
		Object.keys( this.pendingStates ).forEach( ( filter ) => {
			this.pendingStates[ filter ] = newState;
		} );
		this.pendingCurated = false;
	}

	/**
	 * @return {boolean}
	 */
	isAllPending() {
		return Object.values( this.pendingStates ).every( Boolean );
	}

	/**
	 * @return {number} the number of checked options, curated included
	 */
	countPending() {
		return FilterGroup.countChecked( this.pendingStates ) + ( this.pendingCurated ? 1 : 0 );
	}

	/**
	 * @return {number} the number of applied options, curated included
	 */
	countApplied() {
		return this.curated ? 1 : FilterGroup.countChecked( this.filterStates );
	}

	applyPendingStates() {
		Object.assign( this.filterStates, this.pendingStates );
		this.curated = this.pendingCurated;
	}
}

/**
 * Filter groups shown as checkboxes in a popover.
 * See "Filter popover with staged changes" above.
 */
class FilterButtonsPopover {
	static count = 0;

	static supportsPopover() {
		return Object.prototype.hasOwnProperty.call( HTMLElement.prototype, 'popover' );
	}

	static supportsAnchorPositioning() {
		return CSS.supports( 'position-area: block-end' );
	}

	/**
	 * @param {HTMLElement} element
	 * @param {Object} filterButtons the filter buttons module holding the filter groups
	 * @return {FilterButtonsPopover|null}
	 */
	static create( element, filterButtons ) {
		const panel = element.querySelector( '.filter-popover__panel' );
		const toggleDiv = element.querySelector( '[data-filter-popover-toggle]' );
		const groups = Array.from(
			element.querySelectorAll( '[data-filter][data-filter-staged]' ),
			( groupElement ) => filterButtons.filterGroups[ groupElement.dataset.filterGroup ]
		).filter( ( group ) => group !== undefined );
		if ( !panel || !toggleDiv || groups.length === 0 ) {
			return null;
		}

		const popover = new FilterButtonsPopover( element, panel, toggleDiv, groups, filterButtons );
		popover.initialize();
		return popover;
	}

	/**
	 * @param {HTMLElement} element
	 * @param {HTMLElement} panel
	 * @param {HTMLElement} toggleDiv
	 * @param {FilterGroup[]} groups
	 * @param {Object} filterButtons
	 */
	constructor( element, panel, toggleDiv, groups, filterButtons ) {
		this.element = element;
		this.panel = panel;
		this.toggleDiv = toggleDiv;
		this.groups = groups;
		this.filterButtons = filterButtons;
		this.isOpen = false;
		this.usesPopoverApi = FilterButtonsPopover.supportsPopover();
		this.name = 'filter-popover-' + ( ++FilterButtonsPopover.count );
	}

	initialize() {
		this.toggle = this.createToggle();
		if ( !this.panel.id ) {
			this.panel.id = this.name;
		}
		this.toggle.setAttribute( 'aria-controls', this.panel.id );

		if ( this.usesPopoverApi ) {
			this.setupNativePopover();
		} else {
			this.setupFallbackPopover();
		}
		this.setupControls();

		this.loadPendingStates();
		this.render();
	}

	/**
	 * The parser does not allow <button>, so the toggle is swapped in here.
	 *
	 * @return {HTMLButtonElement}
	 */
	createToggle() {
		const toggle = document.createElement( 'button' );
		toggle.type = 'button';
		toggle.className = this.toggleDiv.className;
		toggle.setAttribute( 'aria-haspopup', 'dialog' );
		toggle.setAttribute( 'aria-expanded', 'false' );
		toggle.append( ...this.toggleDiv.childNodes );
		this.toggleDiv.replaceWith( toggle );
		return toggle;
	}

	setupNativePopover() {
		this.panel.setAttribute( 'popover', 'auto' );
		// Making the toggle the invoker also exempts it from light dismiss
		this.toggle.setAttribute( 'popovertarget', this.panel.id );
		if ( FilterButtonsPopover.supportsAnchorPositioning() ) {
			this.element.classList.add( 'filter-popover--anchored' );
			this.toggle.style.setProperty( 'anchor-name', '--' + this.name );
			this.panel.style.setProperty( 'position-anchor', '--' + this.name );
		}
		// Also fires on light dismiss and Escape
		this.panel.addEventListener( 'beforetoggle', ( event ) => {
			this.onToggle( event.newState === 'open' );
		} );
	}

	setupFallbackPopover() {
		this.element.classList.add( 'filter-popover--fallback' );
		this.toggle.addEventListener( 'click', () => this.setOpen( !this.isOpen ) );
		document.addEventListener( 'click', ( event ) => {
			if ( this.isOpen && !this.element.contains( event.target ) ) {
				this.setOpen( false );
			}
		} );
		document.addEventListener( 'keydown', ( event ) => {
			if ( this.isOpen && event.key === 'Escape' ) {
				this.setOpen( false );
			}
		} );
	}

	setupControls() {
		this.groups.forEach( ( group ) => {
			Object.values( group.buttons ).forEach( ( button ) => {
				this.addActivationListener( button.element, () => {
					group.togglePending( button.filter );
					this.render();
				} );
			} );
			if ( group.curatedButton ) {
				this.addActivationListener( group.curatedButton.element, () => {
					group.togglePendingCurated();
					this.render();
				} );
			}
		} );

		this.element.querySelectorAll( '[data-filter-popover-toggle-all]' ).forEach( ( toggleAll ) => {
			const group = this.filterButtons.filterGroups[ toggleAll.dataset.filterPopoverToggleAll ];
			if ( !group ) {
				return;
			}
			this.addActivationListener( toggleAll, () => {
				group.togglePendingAll();
				this.render();
			} );
		} );

		const actions = {
			reset: () => this.reset(),
			cancel: () => this.setOpen( false ),
			apply: () => this.apply()
		};
		this.element.querySelectorAll( '[data-filter-popover-action]' ).forEach( ( actionElement ) => {
			const action = actions[ actionElement.dataset.filterPopoverAction ];
			if ( action ) {
				this.addActivationListener( actionElement, action );
			}
		} );
	}

	/**
	 * @param {HTMLElement} activatable
	 * @param {function(): void} callback
	 */
	addActivationListener( activatable, callback ) {
		const handler = ( event ) => {
			if ( event.type === 'keydown' && event.key !== 'Enter' && event.key !== ' ' ) {
				return;
			}
			event.preventDefault();
			if ( activatable.getAttribute( 'aria-disabled' ) !== 'true' ) {
				callback();
			}
		};
		activatable.addEventListener( 'click', handler );
		activatable.addEventListener( 'keydown', handler );
	}

	loadPendingStates() {
		this.groups.forEach( ( group ) => group.loadPendingStates() );
	}

	reset() {
		this.groups.forEach( ( group ) => group.resetPendingStates() );
		this.render();
	}

	apply() {
		this.groups.forEach( ( group ) => group.applyPendingStates() );
		liquipedia.tracker.track( 'Filter popover applied', true );
		this.filterButtons.performUpdate();
		this.setOpen( false );
	}

	/**
	 * @param {boolean} isOpen
	 */
	setOpen( isOpen ) {
		if ( this.isOpen === isOpen ) {
			return;
		}
		if ( this.usesPopoverApi ) {
			// Triggers onToggle() through the beforetoggle event
			if ( isOpen ) {
				this.panel.showPopover();
			} else {
				this.panel.hidePopover();
			}
			return;
		}
		// The native popover does this on its own
		if ( !isOpen && this.panel.contains( document.activeElement ) ) {
			this.toggle.focus();
		}
		this.onToggle( isOpen );
	}

	/**
	 * Pending changes are dropped whenever the popover opens or closes, so only applied changes stick.
	 *
	 * @param {boolean} isOpen
	 */
	onToggle( isOpen ) {
		this.isOpen = isOpen;
		this.element.classList.toggle( 'filter-popover--open', isOpen );
		this.toggle.setAttribute( 'aria-expanded', String( isOpen ) );
		this.loadPendingStates();
		this.render();
	}

	render() {
		this.groups.forEach( ( group ) => {
			Object.values( group.buttons ).forEach( ( button ) => {
				button.element.setAttribute( 'aria-checked', String( group.pendingStates[ button.filter ] ) );
			} );
			group.curatedButton?.element.setAttribute( 'aria-checked', String( group.pendingCurated ) );

			const checkedCount = group.countPending();
			this.element.querySelectorAll(
				'[data-filter-popover-category-count="' + group.name + '"]'
			).forEach( ( counter ) => {
				counter.textContent = String( checkedCount );
				counter.classList.toggle( 'filter-popover__category-count--empty', checkedCount === 0 );
			} );
			this.element.querySelectorAll(
				'[data-filter-popover-toggle-all="' + group.name + '"]'
			).forEach( ( toggleAll ) => {
				toggleAll.textContent = group.isAllPending() ?
					toggleAll.dataset.labelClear :
					toggleAll.dataset.labelSelectAll;
			} );
		} );

		// A category with nothing checked would select nothing at all
		const canApply = this.groups.every( ( group ) => group.countPending() > 0 );
		this.element.querySelectorAll( '[data-filter-popover-action="apply"]' ).forEach( ( apply ) => {
			apply.setAttribute( 'aria-disabled', String( !canApply ) );
		} );
		this.renderCount();
	}

	/**
	 * Shows the number of applied (not pending) filters on the toggle.
	 */
	renderCount() {
		const count = this.groups.reduce( ( sum, group ) => sum + group.countApplied(), 0 );
		this.element.querySelectorAll( '[data-filter-popover-count]' ).forEach( ( counter ) => {
			counter.textContent = count > 0 ? ' (' + count + ')' : '';
		} );
	}
}

/**
 * @typedef {Object} TemplateExpansion
 * @property {HTMLElement} element
 * @property {string[]} groups
 * @property {string} template
 * @property {Object<string, string>} cache rendered HTML keyed by template wikitext
 */

/**
 * @typedef {Object} HideableGroup
 * @property {HTMLElement} element
 * @property {string} hiddenClass
 * @property {string} effectClass
 * @property {HTMLElement|null} fallbackItem
 * @property {string|undefined} counter
 */

liquipedia.filterButtons = {
	fallbackFilterEffect: 'none',
	activeButtonClass: 'filter-button--active',
	hiddenCategoryClass: 'filter-category--hidden',
	hiddenGroupClass: 'filter-category--hidden-group',
	fallbackFilterGroup: 'filter-group-fallback-common',

	/** @type {Object<string, FilterGroup>} */
	filterGroups: {},
	/** @type {TemplateExpansion[]} */
	templateExpansions: [],
	/** @type {HideableGroup[]} */
	hideableGroups: [],
	filterCounters: {},
	/** @type {FilterButtonsPopover[]} */
	popovers: [],

	init: function() {
		const filterButtonGroups = Array.from(
			document.querySelectorAll( '.filter-buttons[data-filter], [data-filter][data-filter-staged]' )
		);
		if ( filterButtonGroups.length === 0 ) {
			return;
		}

		this.localStorageKey = this.buildLocalStorageKey();
		this.generateFilterGroups( filterButtonGroups );
		this.generateFilterableObjects();
		this.initializeButtons();
		this.initializePopovers();
		this.performUpdate();
	},

	/**
	 * @param {HTMLElement[]} filterButtonGroups
	 */
	generateFilterGroups: function( filterButtonGroups ) {
		const storedGroups = this.getLocalStorage();

		filterButtonGroups.forEach( ( buttonsDiv ) => {
			const name = buttonsDiv.dataset.filterGroup ?? this.fallbackFilterGroup;
			this.filterGroups[ name ] = new FilterGroup(
				buttonsDiv, name, storedGroups[ name ], this.fallbackFilterEffect
			);
		} );
	},

	generateFilterableObjects: function() {
		Array.from( document.querySelectorAll( '[data-filter-counter]' ) ).forEach(
			/** @param {HTMLElement} filterCounter */
			( filterCounter ) => {
				const counterName = filterCounter.dataset.filterCounter;
				const countableElements = document.querySelectorAll( '[data-filter-count="' + counterName + '"]' );
				this.filterCounters[ counterName ] = {
					element: filterCounter,
					name: counterName,
					count: countableElements.length
				};
			}
		);

		Array.from( document.querySelectorAll( '[data-filter-category], [data-filter-categories]' ) ).forEach(
			/** @param {HTMLElement} element */
			( element ) => {
				const filterGroup = this.filterGroups[ element.dataset.filterGroup ?? this.fallbackFilterGroup ];
				// Items of a group without buttons on the page stay unfiltered
				filterGroup?.filterableItems.push( new FilterableItem( element ) );
			}
		);

		this.templateExpansions = Array.from(
			document.querySelectorAll( '[data-filter-expansion-template]' ),
			/**
			 * @param {HTMLElement} templateExpansion
			 * @return {TemplateExpansion}
			 */
			( templateExpansion ) => ( {
				element: templateExpansion,
				groups: templateExpansion.dataset.filterGroups.split( ',' ),
				template: templateExpansion.dataset.filterExpansionTemplate,
				cache: {
					default: templateExpansion.innerHTML
				}
			} )
		);

		this.hideableGroups = Array.from(
			document.querySelectorAll( '[data-filter-hideable-group]' ),
			/**
			 * @param {HTMLElement} hideableGroup
			 * @return {HideableGroup}
			 */
			( hideableGroup ) => ( {
				element: hideableGroup,
				hiddenClass: hideableGroup.dataset.filterHiddenClass ?? this.hiddenGroupClass,
				effectClass: 'filter-effect-' + ( hideableGroup.dataset.filterEffect ?? this.fallbackFilterEffect ),
				fallbackItem: hideableGroup.querySelector( ':scope > [data-filter-hideable-group-fallback]' ),
				counter: hideableGroup.dataset.filterCount
			} )
		);
	},

	initializeButtons: function() {
		const handleClick = function( button, filterGroup, event ) {
			if ( ( event.type === 'click' ) || ( event.type === 'keypress' && event.key === 'Enter' ) ) {
				liquipedia.tracker.track( 'Filter button clicked: ' + button.element.textContent, true );
				filterGroup.toggle( button );
				this.performUpdate();
			}
		};

		Object.values( this.filterGroups ).forEach( ( filterGroup ) => {
			// Buttons of staged groups are handled by their popover
			if ( filterGroup.staged ) {
				return;
			}

			filterGroup.getButtons().forEach( ( button ) => {
				const buttonEventHandler = handleClick.bind( this, button, filterGroup );
				button.element.addEventListener( 'click', buttonEventHandler );
				button.element.addEventListener( 'keypress', buttonEventHandler );
			} );
		} );
	},

	performUpdate: function() {
		this.updateFromFilterStates();
		this.setLocalStorage();
		this.updateDOM();
	},

	updateFromFilterStates: function() {
		Object.values( this.filterCounters ).forEach( ( filterCounter ) => {
			filterCounter.count = 0;
		} );

		Object.values( this.filterGroups ).forEach( ( filterGroup ) => {
			filterGroup.update();
			filterGroup.filterableItems.forEach( ( filterableItem ) => {
				if ( filterableItem.counter && !filterableItem.hidden ) {
					this.filterCounters[ filterableItem.counter ].count += 1;
				}
			} );
		} );
	},

	updateDOM: function() {
		Object.values( this.filterGroups ).forEach( ( filterGroup ) => {
			// Staged groups show their pending state instead, see FilterButtonsPopover
			if ( !filterGroup.staged ) {
				filterGroup.getButtons().forEach( ( button ) => button.render( this.activeButtonClass ) );
			}

			filterGroup.filterableItems.forEach(
				( filterableItem ) => filterableItem.render( this.hiddenCategoryClass, filterGroup.effectClass )
			);
		} );

		this.hideableGroups.forEach( ( hideableGroup ) => {
			const groupElement = hideableGroup.element;
			const filterableItems = this.getTopLevelFilterableItems( groupElement );
			if ( !filterableItems.some( this.isFilterableVisible, this ) ) {
				groupElement.classList.remove( hideableGroup.effectClass );
				groupElement.classList.add( hideableGroup.hiddenClass );
				hideableGroup.fallbackItem?.classList.add( hideableGroup.effectClass );
			} else {
				groupElement.classList.replace( hideableGroup.hiddenClass, hideableGroup.effectClass );
				hideableGroup.fallbackItem?.classList.remove( hideableGroup.effectClass );
			}
			if ( hideableGroup.counter && !groupElement.classList.contains( hideableGroup.hiddenClass ) ) {
				this.filterCounters[ hideableGroup.counter ].count += 1;
			}
		} );

		Object.values( this.filterCounters ).forEach( ( filterCounter ) => {
			filterCounter.element.innerHTML = filterCounter.count;
		} );

		this.popovers.forEach( ( popover ) => popover.renderCount() );

		Promise.all( this.templateExpansions.map( async ( templateExpansion ) => {
			const filterGroups = templateExpansion.groups
				.map( ( group ) => this.filterGroups[ group ] )
				.filter( ( filterGroup ) => filterGroup !== undefined );
			if ( filterGroups.every( ( filterGroup ) => filterGroup.isDefault() ) ) {
				templateExpansion.element.innerHTML = templateExpansion.cache.default;
				this.refreshScriptsAfterContentUpdate();
				return;
			}
			const parameters = filterGroups.map( ( filterGroup ) => filterGroup.toTemplateParameter() );
			const wikitext = '{{' + templateExpansion.template + '|' + parameters.join( '|' ) + '}}';

			if ( wikitext in templateExpansion.cache ) {
				templateExpansion.element.innerHTML = templateExpansion.cache[ wikitext ];
				this.refreshScriptsAfterContentUpdate();
				return;
			}

			await mw.loader.using( [ 'mediawiki.api' ] );

			const api = new mw.Api();
			const data = await api.get( {
				action: 'parse',
				format: 'json',
				contentmodel: 'wikitext',
				maxage: 600,
				smaxage: 600,
				disablelimitreport: true,
				uselang: 'content',
				prop: 'text',
				text: wikitext
			} );
			if ( data.parse?.text?.[ '*' ] ) {
				templateExpansion.element.innerHTML = data.parse.text[ '*' ];
				templateExpansion.cache[ wikitext ] = data.parse.text[ '*' ];
				this.refreshScriptsAfterContentUpdate();
			}
		} ) );
	},

	initializePopovers: function() {
		this.popovers = Array.from(
			document.querySelectorAll( '[data-filter-popover]' ),
			( element ) => FilterButtonsPopover.create( element, this )
		).filter( ( popover ) => popover !== null );
	},

	refreshScriptsAfterContentUpdate: function() {
		liquipedia.countdown.init();
		liquipedia.collapse.init();
		liquipedia.switchButtons.init();
		liquipedia.carousel.init();
		liquipedia.matchticker.init();
	},

	buildLocalStorageKey: function() {
		const base = 'LiquipediaFilterButtonsV2';
		const scriptPath = mw.config.get( 'wgScriptPath' ).replace( /[\W]/g, '' );
		const pageName = mw.config.get( 'wgPageName' );

		return base + '-' + scriptPath + '-' + pageName;
	},

	getLocalStorage: function() {
		return liquipedia.storage.getJson( this.localStorageKey, {} );
	},

	setLocalStorage: function() {
		const filterGroups = {};
		Object.values( this.filterGroups ).forEach( ( filterGroup ) => {
			filterGroups[ filterGroup.name ] = filterGroup.toStoredState();
		} );
		liquipedia.storage.setJson( this.localStorageKey, filterGroups );
	},

	/**
	 * @param {HTMLElement} element
	 * @return {HTMLElement[]}
	 */
	getTopLevelFilterableItems: function ( element ) {
		return Array.from(
			element.querySelectorAll(
				':scope [data-filter-category]:not(:scope [data-filter-category] [data-filter-category])' +
					':not(:scope [data-filter-categories] [data-filter-categories]),' +
				':scope [data-filter-categories]:not(:scope [data-filter-category] [data-filter-category])' +
					':not(:scope [data-filter-categories] [data-filter-categories])'
			)
		);
	},

	/**
	 * @param {HTMLElement} filterableItem
	 * @return {boolean}
	 */
	isFilterableVisible: function ( filterableItem ) {
		if ( filterableItem.classList.contains( this.hiddenCategoryClass ) ) {
			return false;
		} else {
			const filterableChildren = this.getTopLevelFilterableItems( filterableItem );
			return filterableChildren.length === 0 ? true : filterableChildren.some( this.isFilterableVisible, this );
		}
	}
};

liquipedia.filterButtonsPopover = FilterButtonsPopover;
liquipedia.core.modules.push( 'filterButtons' );
