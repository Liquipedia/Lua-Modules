/**
 * Page-wide state of the "Hide results" switch.
 * The body only gets a class while results are shown, so cached pages hide them before JS runs.
 */
class LiquipediaHideResults {
	static get SWITCH_GROUP() {
		return 'hide-results';
	}

	static get SHOWN_CLASS() {
		return 'show-results';
	}

	static get DEFAULT_HIDDEN() {
		return true;
	}

	static init() {
		const storedValue = LiquipediaHideResults.#getStoredValue();
		LiquipediaHideResults.#update( storedValue ?? LiquipediaHideResults.DEFAULT_HIDDEN );
		document.addEventListener( liquipedia.switchButtons.triggerEventName, ( event ) => {
			const switchGroup = event.detail.data;
			if ( switchGroup.name === LiquipediaHideResults.SWITCH_GROUP ) {
				LiquipediaHideResults.#update( switchGroup.value );
			}
		} );
	}

	/**
	 * Read from storage, as not every page has the switch
	 *
	 * @return {boolean?}
	 */
	static #getStoredValue() {
		return liquipedia.switchButtons.getLocalStorageValue( {
			name: LiquipediaHideResults.SWITCH_GROUP,
			type: 'toggle',
			syncLevel: liquipedia.switchButtons.syncLevels.SITE
		} );
	}

	/**
	 * @param {boolean} isHidden
	 */
	static #update( isHidden ) {
		document.body.classList.toggle( LiquipediaHideResults.SHOWN_CLASS, !isHidden );
	}
}

liquipedia.hideResults = LiquipediaHideResults;
liquipedia.core.modules.push( 'hideResults' );
