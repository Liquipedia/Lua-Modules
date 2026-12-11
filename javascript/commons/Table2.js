/*******************************************************************************
 * Description: Wraps each rowspan group of a Table2 in its own tbody, so CSS
 *              can style and stripe it as one block.
 ******************************************************************************/

const TABLE2_CONFIG = {
	SELECTORS: {
		TABLE: '.table2 .table2__table',
		OWN_ROWS: ':scope > tbody > tr'
	},
	CLASSES: {
		BODY: 'table2__row--body',
		GROUP: 'table2__group'
	}
};

class Table2Grouper {
	/**
	 * @param {HTMLTableElement} table
	 */
	constructor( table ) {
		this.table = table;
	}

	init() {
		// jquery.tablesorter only sorts the first tbody and splits rowspans, so its tables stay flat
		if ( this.table.classList.contains( 'sortable' ) ) {
			return;
		}

		this.groupRows();
	}

	groupRows() {
		const rows = Array.from( this.table.querySelectorAll( TABLE2_CONFIG.SELECTORS.OWN_ROWS ) );
		if ( !rows.some( ( row ) => row.dataset.rowspanCount ) ) {
			return;
		}

		const fragment = document.createDocumentFragment();
		let body;
		let groupRemaining = 0;

		rows.forEach( ( row ) => {
			const isBodyRow = row.classList.contains( TABLE2_CONFIG.CLASSES.BODY );
			// Consecutive header rows share a tbody, so header rowspans keep spanning them
			const startsBody = isBodyRow ?
				groupRemaining === 0 :
				!body || body.classList.contains( TABLE2_CONFIG.CLASSES.GROUP );

			if ( startsBody ) {
				body = document.createElement( 'tbody' );
				body.classList.toggle( TABLE2_CONFIG.CLASSES.GROUP, isBodyRow );
				fragment.appendChild( body );
			}
			if ( !isBodyRow ) {
				groupRemaining = 0;
			}
			body.appendChild( row );

			if ( isBodyRow ) {
				const rowspanCount = parseInt( row.dataset.rowspanCount, 10 ) || 1;
				groupRemaining = Math.max( groupRemaining, rowspanCount ) - 1;
			}
		} );

		const oldBodies = Array.from( this.table.tBodies );
		oldBodies[ 0 ].before( fragment );
		oldBodies.forEach( ( oldBody ) => oldBody.remove() );
	}
}

class Table2Module {
	static init() {
		const tables = document.querySelectorAll( TABLE2_CONFIG.SELECTORS.TABLE );

		tables.forEach( ( table ) => {
			new Table2Grouper( table ).init();
		} );
	}
}

liquipedia.table2 = Table2Module;
liquipedia.core.modules.push( 'table2' );
