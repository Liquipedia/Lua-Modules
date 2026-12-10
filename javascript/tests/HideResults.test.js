/**
 * @jest-environment jsdom
 */

const { test, expect, beforeAll, beforeEach, describe, jest: jestGlobals } = require( '@jest/globals' );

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

	// The two classes must always agree
	const isShown = () => {
		const { classList } = document.body;
		expect( classList.contains( 'hide-results' ) ).toBe( !classList.contains( 'show-results' ) );
		return classList.contains( 'show-results' );
	};

	test( 'registers as a core module', () => {
		expect( globalThis.liquipedia.core.modules ).toContain( 'hideResults' );
	} );

	test( 'applies the stored state on load, before init', () => {
		globalThis.liquipedia.storage.set( STORAGE_KEY, 'false' );
		jestGlobals.isolateModules( () => require( '../commons/HideResults.js' ) );
		expect( isShown() ).toBe( true );

		globalThis.liquipedia.storage.set( STORAGE_KEY, 'true' );
		jestGlobals.isolateModules( () => require( '../commons/HideResults.js' ) );
		expect( isShown() ).toBe( false );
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

	describe( 'revealResult', () => {
		const setUpCard = () => {
			document.body.innerHTML = '<div class="match-ticker-card"><div class="match-ticker-card__opponents">' +
				'<a href="#team">Team</a><div class="match-ticker-card__reveal" role="button" tabindex="0"></div>' +
				'</div></div>';
			return {
				card: document.querySelector( '.match-ticker-card' ),
				button: document.querySelector( '.match-ticker-card__reveal' )
			};
		};

		test( 'marks the card as revealed', () => {
			const { card, button } = setUpCard();
			globalThis.liquipedia.hideResults.revealResult( '.match-ticker-card', button );
			expect( card.classList.contains( 'revealed-result' ) ).toBe( true );
		} );

		test( 'moves focus to a link in the card when the button had it', () => {
			const { button } = setUpCard();
			button.focus();
			globalThis.liquipedia.hideResults.revealResult( '.match-ticker-card', button );
			expect( document.activeElement ).toBe( document.querySelector( 'a[href="#team"]' ) );
		} );

		test( 'leaves focus alone when the button did not have it', () => {
			const { button } = setUpCard();
			globalThis.liquipedia.hideResults.revealResult( '.match-ticker-card', button );
			expect( document.activeElement ).toBe( document.body );
		} );

		test( 'ignores buttons outside a card', () => {
			document.body.innerHTML = '<div class="match-ticker-card__reveal"></div>';
			const button = document.body.firstChild;
			const reveal = () => globalThis.liquipedia.hideResults.revealResult( '.match-ticker-card', button );
			expect( reveal ).not.toThrow();
			expect( document.querySelector( '.revealed-result' ) ).toBeNull();
		} );
	} );
} );
