/*******************************************************************************
 * Template(s): Commons main page
 * Author(s): FO-nTTaX, Clubfan
 ******************************************************************************/
liquipedia.commonsmainpage = {
	init: function() {
		liquipedia.commonsmainpage.redirectUpload();
		liquipedia.commonsmainpage.showRecentUploads();
	},
	redirectUpload: function() {
		window.addEventListener( 'load', () => {
			if (
				mw.config.get( 'wgPageName' ) === 'Special:Upload' &&
				mw.config.get( 'wgNamespaceNumber' ) === -1 &&
				typeof mw.user.isAnon === 'function' &&
				mw.user.isAnon()
			) {
				let url = document.querySelector( '#mw-content-text a' ).href;
				if ( !url.startsWith( 'http' ) ) {
					url = mw.config.get( 'wgServer' ) + url;
				}
				window.location.replace( url );
			}
		} );
	},
	showRecentUploads: function() {
		mw.loader.using( 'mediawiki.api' ).then( () => {
			const latestUploads = document.getElementById( 'latest-uploads' );
			if ( latestUploads !== null ) {
				const api = new mw.Api();
				api.get( {
					action: 'query',
					list: 'logevents',
					leaction: 'upload/upload',
					lelimit: 20,
					continue: '',
					format: 'json'
				} ).then( ( logEntries ) => {
					const imageNames = [ ];
					logEntries.query.logevents.forEach( ( title ) => {
						imageNames.push( title.title );
					} );
					api.get( {
						action: 'query',
						prop: 'imageinfo',
						titles: imageNames,
						iiprop: 'url',
						iiurlheight: 150,
						format: 'json'
					} ).then( ( imageData ) => {
						// let imageUrls = [ ];
						// imageUrls = imageUrls.reverse();
						let output = '';
						let counter = 0;
						Object.keys( imageData.query.pages ).reverse().forEach( ( key ) => {
							const image = imageData.query.pages[ key ];
							if ( typeof image.imageinfo !== 'undefined' ) {
								if ( counter++ < 10 ) {
									const info = image.imageinfo[ 0 ];
									output += '<div><a href="' + info.descriptionurl + '">' +
										'<img src="' + info.thumburl + '"><br>' +
										'<p>' + image.title + '</p></a></div>';
								}
							}
						} );
						latestUploads.innerHTML = output;
					} );
				} );
			}
		} );
	}
};
liquipedia.core.modules.push( 'commonsmainpage' );
