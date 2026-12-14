/*******************************************************************************
 * Description: Puts each row group of a Table2 (rows joined by rowspans, or a
 *              single row) in its own tbody, so CSS can stripe and style it as
 *              one block, and sorts those groups for sortable tables.
 ******************************************************************************/

const TABLE2_CONFIG = {
	SELECTORS: {
		TABLE: '.table2 .table2__table',
		OWN_ROWS: ':scope > tbody > tr'
	},
	CLASSES: {
		BODY: 'table2__row--body',
		GROUP: 'table2__group',
		HEAD: 'table2__row--head',
		SORTABLE: 'table2__table--sortable',
		SORT_BOTTOM: 'sortbottom',
		SORT_HEADER: 'table2__sort-header',
		UNSORTABLE: 'unsortable'
	}
};

const collator = new Intl.Collator( undefined, { numeric: true, sensitivity: 'base' } );

/**
 * Maps each cell of the rows to the first column it covers, taking rowspans and colspans into account.
 *
 * @param {HTMLTableRowElement[]} rows
 * @return {Map<HTMLTableCellElement, number>}
 */
function columnStarts( rows ) {
	const starts = new Map();
	const taken = rows.map( () => new Set() );

	rows.forEach( ( row, rowIndex ) => {
		let column = 0;
		Array.from( row.cells ).forEach( ( cell ) => {
			while ( taken[ rowIndex ].has( column ) ) {
				column++;
			}
			starts.set( cell, column );
			const lastRow = Math.min( rowIndex + cell.rowSpan, rows.length );
			for ( let spannedRow = rowIndex; spannedRow < lastRow; spannedRow++ ) {
				for ( let spannedColumn = column; spannedColumn < column + cell.colSpan; spannedColumn++ ) {
					taken[ spannedRow ].add( spannedColumn );
				}
			}
			column += cell.colSpan;
		} );
	} );

	return starts;
}

/**
 * @param {HTMLTableRowElement} row the first row of a group, which no earlier rowspan reaches into
 * @param {number} column
 * @return {string}
 */
function sortKey( row, column ) {
	let end = 0;
	const cell = Array.from( row.cells ).find( ( rowCell ) => {
		end += rowCell.colSpan;
		return end > column;
	} );
	if ( !cell ) {
		return '';
	}
	// An icon-only cell (flag, game) sorts by the image's alt text, as with jquery.tablesorter
	return cell.dataset.sortValue ?? ( cell.textContent.trim() || cell.querySelector( 'img' )?.alt || '' );
}

class Table2Sorter {
	/**
	 * @param {HTMLTableElement} table
	 */
	constructor( table ) {
		this.table = table;
		this.originalOrder = Array.from( table.tBodies );
		this.headers = [];
		this.sortedHeader = null;
		this.direction = null;
	}

	init() {
		const rows = Array.from( this.table.querySelectorAll( TABLE2_CONFIG.SELECTORS.OWN_ROWS ) );
		const firstBodyIndex = rows.findIndex( ( row ) => row.classList.contains( TABLE2_CONFIG.CLASSES.BODY ) );
		const headRows = ( firstBodyIndex === -1 ? rows : rows.slice( 0, firstBodyIndex ) )
			.filter( ( row ) => row.classList.contains( TABLE2_CONFIG.CLASSES.HEAD ) );

		// Headers reaching the last header row sort by their first column; title and group headers above don't
		columnStarts( headRows ).forEach( ( column, cell ) => {
			const reachesBody = headRows.indexOf( cell.parentElement ) + cell.rowSpan >= headRows.length;
			const unsortable = cell.classList.contains( TABLE2_CONFIG.CLASSES.UNSORTABLE );
			if ( cell.tagName !== 'TH' || !reachesBody || unsortable ) {
				return;
			}
			this.headers.push( cell );
			cell.classList.add( TABLE2_CONFIG.CLASSES.SORT_HEADER );
			cell.tabIndex = 0;
			cell.setAttribute( 'role', 'columnheader button' );
			cell.addEventListener( 'click', () => this.sort( cell, column ) );
			cell.addEventListener( 'keydown', ( event ) => {
				if ( event.key === 'Enter' || event.key === ' ' ) {
					event.preventDefault();
					this.sort( cell, column );
				}
			} );
		} );
	}

	/**
	 * Cycles the header through ascending, descending and the original order.
	 *
	 * @param {HTMLTableCellElement} header
	 * @param {number} column
	 */
	sort( header, column ) {
		if ( this.sortedHeader !== header ) {
			this.direction = 'ascending';
		} else {
			this.direction = this.direction === 'ascending' ? 'descending' : null;
		}
		this.sortedHeader = this.direction ? header : null;

		this.headers.forEach( ( cell ) => cell.removeAttribute( 'aria-sort' ) );

		if ( !this.direction ) {
			this.table.append( ...this.originalOrder );
			return;
		}

		header.setAttribute( 'aria-sort', this.direction );
		const sign = this.direction === 'ascending' ? 1 : -1;

		this.groupRuns().forEach( ( run ) => {
			const keyed = run.map( ( body ) => ( { body, key: sortKey( body.rows[ 0 ], column ) } ) );
			// Plain numbers, e.g. from data-sort-value, compare by value; the collator misorders 1.2 and -1
			const numeric = keyed.every( ( { key } ) => key !== '' && Number.isFinite( Number( key ) ) );
			const compare = numeric ? ( a, b ) => Number( a ) - Number( b ) : collator.compare;
			keyed.sort( ( a, b ) => sign * compare( a.key, b.key ) );

			const next = run[ run.length - 1 ].nextSibling;
			keyed.forEach( ( { body } ) => this.table.insertBefore( body, next ) );
		} );
	}

	/**
	 * The runs of group tbodies between subheaders, each sorted on its own.
	 *
	 * @return {HTMLTableSectionElement[][]}
	 */
	groupRuns() {
		const runs = [ [] ];
		Array.from( this.table.tBodies ).forEach( ( body ) => {
			if ( body.classList.contains( TABLE2_CONFIG.CLASSES.GROUP ) ) {
				runs[ runs.length - 1 ].push( body );
			} else if ( runs[ runs.length - 1 ].length > 0 ) {
				runs.push( [] );
			}
		} );
		return runs.filter( ( run ) => run.length > 1 );
	}
}

class Table2Grouper {
	/**
	 * @param {HTMLTableElement} table
	 */
	constructor( table ) {
		this.table = table;
	}

	init() {
		this.groupRows();

		if ( this.table.classList.contains( TABLE2_CONFIG.CLASSES.SORTABLE ) ) {
			new Table2Sorter( this.table ).init();
		}
	}

	/**
	 * Header-only and `sortbottom` body rows stay put between groups, like jquery.tablesorter's footer rows.
	 *
	 * @param {HTMLTableRowElement} row
	 * @return {boolean}
	 */
	static canStartGroup( row ) {
		return !row.classList.contains( TABLE2_CONFIG.CLASSES.SORT_BOTTOM ) &&
			row.querySelector( ':scope > td' ) !== null;
	}

	groupRows() {
		const rows = Array.from( this.table.querySelectorAll( TABLE2_CONFIG.SELECTORS.OWN_ROWS ) );
		if ( rows.length === 0 ) {
			return;
		}

		const fragment = document.createDocumentFragment();
		let body;
		let groupRemaining = 0;

		rows.forEach( ( row ) => {
			const isBodyRow = row.classList.contains( TABLE2_CONFIG.CLASSES.BODY ) &&
				( groupRemaining > 0 || Table2Grouper.canStartGroup( row ) );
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
