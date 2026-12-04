/**
 * @jest-environment jsdom
 */

const { test, expect, beforeAll, beforeEach, describe } = require( '@jest/globals' );

const STORAGE_KEY = 'LiquipediaSwitchButtons_hide-results';

describe( 'HideResults', () => {
	beforeAll( () => {
		globalThis.liquipedia = {
			core: {
				modules: []
			}
		};
		require( '../commons/Storage.js' );
		require( '../commons/SwitchButtons.js' );
		require( '../commons/HideResults.js' );
	} );

	beforeEach( () => {
		window.localStorage.clear();
		document.body.className = '';
		document.body.innerHTML = '';
	} );

	const isShown = () => document.body.classList.contains( 'show-results' );

	test( 'registers as a core module', () => {
		expect( globalThis.liquipedia.core.modules ).toContain( 'hideResults' );
	} );

	test( 'keeps results hidden by default', () => {
		globalThis.liquipedia.hideResults.init();
		expect( isShown() ).toBe( false );
	} );

	test( 'shows results when stored as off, even without a switch on the page', () => {
		globalThis.liquipedia.storage.set( STORAGE_KEY, 'false' );
		globalThis.liquipedia.hideResults.init();
		expect( isShown() ).toBe( true );
	} );

	test( 'keeps results hidden when stored as on', () => {
		globalThis.liquipedia.storage.set( STORAGE_KEY, 'true' );
		globalThis.liquipedia.hideResults.init();
		expect( isShown() ).toBe( false );
	} );

	test( 'follows the switch', () => {
		document.body.innerHTML = '<div class="switch-toggle switch-toggle-active" ' +
			'data-switch-group="hide-results" data-store-value="true" data-sync-level="site"></div>';
		globalThis.liquipedia.hideResults.init();
		globalThis.liquipedia.switchButtons.init();
		const toggle = document.querySelector( '.switch-toggle' );

		toggle.click();
		expect( isShown() ).toBe( true );
		expect( globalThis.liquipedia.storage.get( STORAGE_KEY ) ).toBe( 'false' );

		toggle.click();
		expect( isShown() ).toBe( false );
	} );

	test( 'ignores other switch groups', () => {
		document.body.innerHTML = '<div class="switch-toggle" data-switch-group="countdown"></div>';
		globalThis.liquipedia.hideResults.init();
		globalThis.liquipedia.switchButtons.init();
		document.querySelector( '.switch-toggle' ).click();
		expect( isShown() ).toBe( false );
	} );
} );
