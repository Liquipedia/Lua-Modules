/**
 * Page-wide state of the "Hide results" switch.
 * Styles should hide results unless the body has the shown class, so cached pages hide them before JS runs.
 */
class LiquipediaHideResults {
	static get SWITCH_GROUP() {
		return 'hide-results';
	}

	static get HIDDEN_CLASS() {
		return 'hide-results';
	}

	static get SHOWN_CLASS() {
		return 'show-results';
	}

	static get DEFAULT_HIDDEN() {
		return true;
	}

	static get REVEALED_RESULT_CLASS() {
		return 'revealed-result';
	}

	static init() {
		LiquipediaHideResults.update( LiquipediaHideResults.isStoredHidden() );
		document.addEventListener( liquipedia.switchButtons.triggerEventName, ( event ) => {
			const switchGroup = event.detail.data;
			if ( switchGroup.name === LiquipediaHideResults.SWITCH_GROUP ) {
				LiquipediaHideResults.update( switchGroup.value );
			}
		} );
	}

	/**
	 * Read from storage, as not every page has the switch.
	 * SwitchButtons.js may not be loaded yet, so this uses its site-wide key directly.
	 *
	 * @return {boolean}
	 */
	static isStoredHidden() {
		const storedValue = liquipedia.storage.get( `LiquipediaSwitchButtons_${ LiquipediaHideResults.SWITCH_GROUP }` );
		return storedValue === null ? LiquipediaHideResults.DEFAULT_HIDDEN : storedValue === 'true';
	}

	/**
	 * @param {boolean} isHidden
	 */
	static update( isHidden ) {
		document.body.classList.toggle( LiquipediaHideResults.HIDDEN_CLASS, isHidden );
		document.body.classList.toggle( LiquipediaHideResults.SHOWN_CLASS, !isHidden );
	}

	/**
	 * @param {string} resultSelector
	 * @param {HTMLElement} button
	 */
	static revealResult( resultSelector, button ) {
		const result = button.closest( resultSelector );
		if ( !result ) {
			return;
		}
		const hadFocus = button === document.activeElement;
		result.classList.add( LiquipediaHideResults.REVEALED_RESULT_CLASS );
		// The button disappears, so keep focus within the result
		if ( hadFocus ) {
			button.parentElement.querySelector( 'a[href]' )?.focus();
		}
	}
}

// Applies the stored state as soon as this loads, ahead of the core modules
( () => {
	if ( document.body ) {
		LiquipediaHideResults.update( LiquipediaHideResults.isStoredHidden() );
	}
} )();

liquipedia.hideResults = LiquipediaHideResults;
liquipedia.core.modules.push( 'hideResults' );
