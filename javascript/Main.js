/*
 This file is only used for testing purpose and have no impact on actual production.
 The equivalent to this file on production is Special:RLA, and should be kept in sync with it.
*/

// Mock MediaWiki APIs for testing
window.mw = window.mw || {
	config: {
		get: function ( key ) {
			const mockConfig = {
				wgPageName: 'Test_Page',
				wgNamespaceNumber: 0,
				wgServer: 'https://liquipedia.net',
				wgScriptPath: ''
			};
			return mockConfig[ key ];
		}
	},
	user: {
		isAnon: function () {
			return false;
		},
		options: {
			get: function () {
				return null;
			}
		}
	},
	loader: {
		using: function () {
			return Promise.resolve();
		}
	},
	Api: function () {
		return {
			get: function () {
				return Promise.resolve( {
					query: {
						logevents: [],
						pages: {}
					}
				} );
			}
		};
	}
};

// List of JavaScript modules to include
const jsModules = [
	'UseStrict',
	'Core',
	'Storage',
	'HideResults',
	'Analytics',
	'AudioButtonDownload',
	'BattleRoyale',
	'Bracket',
	'Brackets',
	'Carousel',
	'Collapse',
	'Commons_mainpage',
	'Commons_tools',
	'CopyToClipboard',
	'Countdown',
	'Crosstable',
	'Dialog',
	'Dropdown',
	'ExportImage',
	'FilterButtons',
	'Gallery',
	'Liquipedia_links',
	'Mainpage',
	'MatchTicker',
	'Miscellaneous',
	'Prizepooltable',
	'RankingTable',
	'Selectall',
	'Slider',
	'SwitchButtons',
	'Tabs',
	'Table2',
	'CoreEnd'
];

// Dynamically load JavaScript modules
jsModules.forEach( ( module ) => {
	const script = document.createElement( 'script' );
	script.src = `../../javascript/commons/${ module }.js`;
	script.async = false; // Ensure scripts load in order
	document.head.appendChild( script );
} );
