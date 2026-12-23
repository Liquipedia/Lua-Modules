/*******************************************************************************
 * Template(s): AudioButton download menu
 ******************************************************************************/

liquipedia.audiobuttondownload = {
	isInitialized: false,
	activeMenu: null,
	menu: null,
	init: function() {
		if ( this.isInitialized ) {
			return;
		}

		this.isInitialized = true;

		// Create the dropdown menu
		liquipedia.audiobuttondownload.menu = document.createElement( 'div' );
		liquipedia.audiobuttondownload.menu.className = 'dropdown-widget__menu';
		liquipedia.audiobuttondownload.menu.setAttribute( 'role', 'menu' );
		liquipedia.audiobuttondownload.menu.style.display = 'none';

		const downloadItem = document.createElement( 'div' );
		downloadItem.className = 'dropdown-widget__item';
		downloadItem.setAttribute( 'tabindex', '0' );
		downloadItem.setAttribute( 'role', 'menuitem' );
		downloadItem.textContent = 'Download';

		liquipedia.audiobuttondownload.menu.appendChild( downloadItem );
		document.body.appendChild( liquipedia.audiobuttondownload.menu );

		// Open menu on right-click
		document.addEventListener( 'contextmenu', ( event ) => {
			const audioLink = event.target.closest( 'a.ext-audiobutton' );

			if ( !audioLink ) {
				liquipedia.audiobuttondownload.closeMenu();
				return;
			}

			event.preventDefault();

			liquipedia.audiobuttondownload.activeMenu = audioLink;

			liquipedia.audiobuttondownload.menu.style.display = 'block';
			liquipedia.audiobuttondownload.menu.style.position = 'fixed';
			liquipedia.audiobuttondownload.menu.style.left = `${ event.clientX }px`;
			liquipedia.audiobuttondownload.menu.style.top = `${ event.clientY }px`;
		} );

		// Handle download click
		downloadItem.addEventListener( 'click', liquipedia.audiobuttondownload.downloadAudio );

		// Keyboard accessibility
		downloadItem.addEventListener( 'keydown', ( event ) => {
			if ( event.key === 'Enter' || event.key === ' ' ) {
				event.preventDefault();
				liquipedia.audiobuttondownload.downloadAudio();
			}
		} );

		document.addEventListener( 'click', ( event ) => {
			if ( !liquipedia.audiobuttondownload.menu.contains( event.target ) ) {
				liquipedia.audiobuttondownload.closeMenu();
			}
		} );

		document.addEventListener( 'keydown', ( event ) => {
			if ( event.key === 'Escape' ) {
				liquipedia.audiobuttondownload.closeMenu();
			}
		} );

	},

	// Download the associated audio file
	downloadAudio: function() {
		if ( !liquipedia.audiobuttondownload.activeMenu ) {
			return;
		}

		const audio = liquipedia.audiobuttondownload.activeMenu.previousElementSibling;

		if ( !audio || audio.tagName !== 'AUDIO' ) {
			mw.notify( 'Associated audio element not found.', { type: 'warn' } );
			liquipedia.audiobuttondownload.closeMenu();
			return;
		}

		const source = audio.currentSrc || audio.querySelector( 'source' )?.src || audio.src;

		if ( !source ) {
			mw.notify( 'Audio source not found.', { type: 'warn' } );
			liquipedia.audiobuttondownload.closeMenu();
			return;
		}

		const downloadLink = document.createElement( 'a' );
		downloadLink.href = source;
		downloadLink.download = source.split( '/' ).pop().split( '?' )[ 0 ];

		document.body.appendChild( downloadLink );
		downloadLink.click();
		downloadLink.remove();

		liquipedia.audiobuttondownload.closeMenu();
	},

	// Close menu
	closeMenu: function () {
		liquipedia.audiobuttondownload.menu.style.display = 'none';
		liquipedia.audiobuttondownload.activeMenu = null;
	}
};

liquipedia.core.modules.push( 'audiobuttondownload' );
