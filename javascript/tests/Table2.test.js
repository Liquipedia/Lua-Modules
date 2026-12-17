/**
 * @jest-environment jsdom
 */

const { test, expect, beforeAll, beforeEach, describe } = require( '@jest/globals' );

describe( 'Table2 module', () => {
	beforeAll( () => {
		globalThis.liquipedia = {
			core: {
				modules: []
			}
		};

		require( '../commons/Table2.js' );
	} );

	test( 'should register itself as a module', () => {
		expect( globalThis.liquipedia.core.modules ).toContain( 'table2' );
	} );

	test( 'should have init method', () => {
		expect( typeof globalThis.liquipedia.table2.init ).toBe( 'function' );
	} );

	const groupedTable = ( tableClasses = '' ) => `
		<div class="table2">
			<table class="table2__table ${ tableClasses }">
				<tbody>
					<tr class="table2__row--head"><th>head</th></tr>
					<tr class="table2__row--body" data-rowspan-count="3"><td rowspan="3">a</td><td>a1</td></tr>
					<tr class="table2__row--body"><td>a2</td></tr>
					<tr class="table2__row--body"><td>a3</td></tr>
					<tr class="table2__row--body"><td>b</td></tr>
					<tr class="table2__row--body" data-rowspan-count="2"><td rowspan="2">c</td><td>c1</td></tr>
					<tr class="table2__row--body"><td>c2</td></tr>
				</tbody>
			</table>
		</div>
	`;

	const bodyLayout = () => [ ...document.querySelectorAll( '.table2__table > tbody' ) ].map(
		( body ) => `${ body.classList.contains( 'table2__group' ) ? 'group' : 'plain' }:${ body.rows.length }`
	);

	test( 'should wrap each rowspan group in its own tbody', () => {
		document.body.innerHTML = groupedTable();

		globalThis.liquipedia.table2.init();

		expect( bodyLayout() ).toEqual( [ 'plain:1', 'group:3', 'group:1', 'group:2' ] );
	} );

	test( 'should keep consecutive header rows in one tbody', () => {
		document.body.innerHTML = `
			<div class="table2">
				<table class="table2__table">
					<tbody>
						<tr class="table2__row--head"><th rowspan="2">Place</th><th colspan="2">Prize</th></tr>
						<tr class="table2__row--head"><th>USD</th><th>EUR</th></tr>
						<tr class="table2__row--body" data-rowspan-count="2">
							<td rowspan="2">1</td><td>a</td><td>a</td>
						</tr>
						<tr class="table2__row--body"><td>b</td><td>b</td></tr>
						<tr class="table2__row--head"><th colspan="3">Sub</th></tr>
						<tr class="table2__row--body"><td>2</td><td>c</td><td>c</td></tr>
					</tbody>
				</table>
			</div>
		`;

		globalThis.liquipedia.table2.init();

		expect( bodyLayout() ).toEqual( [ 'plain:2', 'group:2', 'plain:1', 'group:1' ] );
	} );

	test( 'should leave an empty table alone', () => {
		document.body.innerHTML = `
			<div class="table2"><table class="table2__table table2__table--sortable"></table></div>
			<div class="table2"><table class="table2__table table2__table--sortable"><tbody></tbody></table></div>
		`;

		expect( () => globalThis.liquipedia.table2.init() ).not.toThrow();
	} );

	test( 'should give every other row its own tbody, keeping header-only and sortbottom rows apart', () => {
		document.body.innerHTML = `
			<div class="table2">
				<table class="table2__table">
					<tbody>
						<tr class="table2__row--body"><td>a</td></tr>
						<tr class="table2__row--body"><td>b</td></tr>
						<tr class="table2__row--body"><th>footer</th></tr>
						<tr class="table2__row--body sortbottom"><td>total</td></tr>
					</tbody>
				</table>
			</div>
		`;

		globalThis.liquipedia.table2.init();

		expect( bodyLayout() ).toEqual( [ 'group:1', 'group:1', 'plain:2' ] );
	} );

	test( 'should ignore standalone tables without .table2 wrapper', () => {
		document.body.innerHTML = `
			<table class="table2__table table2__table--sortable">
				<tbody>
					<tr class="table2__row--body" data-rowspan-count="2"><td rowspan="2">a</td></tr>
					<tr class="table2__row--body"></tr>
				</tbody>
			</table>
		`;

		globalThis.liquipedia.table2.init();

		expect( bodyLayout() ).toEqual( [ 'plain:2' ] );
	} );

	test( 'should sort by a spanning header\'s first column and by image alt text', () => {
		document.body.innerHTML = `
			<div class="table2">
				<table class="table2__table table2__table--sortable">
					<tbody>
						<tr class="table2__row--head table2__row--head-title">
							<th colspan="2">Team</th><th>Flag</th>
						</tr>
						<tr class="table2__row--body"><td>b</td><td>x</td><td><img alt="Denmark"></td></tr>
						<tr class="table2__row--body"><td>a</td><td>y</td><td><img alt="Sweden"></td></tr>
					</tbody>
				</table>
			</div>
		`;
		globalThis.liquipedia.table2.init();
		const [ team, flag ] = document.querySelectorAll( 'th' );
		const firstCells = () => [ ...document.querySelectorAll( '.table2__row--body' ) ]
			.map( ( row ) => row.cells[ 0 ].textContent );

		team.click();
		expect( firstCells() ).toEqual( [ 'a', 'b' ] );
		flag.click();
		expect( firstCells() ).toEqual( [ 'b', 'a' ] );
	} );

	test( 'should map headers across header rowspans', () => {
		document.body.innerHTML = `
			<div class="table2">
				<table class="table2__table table2__table--sortable">
					<tbody>
						<tr class="table2__row--head table2__row--head-title">
							<th colspan="2">Group</th><th rowspan="2">Details</th>
						</tr>
						<tr class="table2__row--head table2__row--head-columns"><th>A</th><th>B</th></tr>
						<tr class="table2__row--body"><td>1</td><td>2</td><td>3</td></tr>
					</tbody>
				</table>
			</div>
		`;
		globalThis.liquipedia.table2.init();

		expect( [ ...document.querySelectorAll( 'th.table2__sort-header' ) ].map( ( th ) => th.textContent ) )
			.toEqual( [ 'Details', 'A', 'B' ] );
	} );

	test( 'should find the headers above a subheader and sort plain data rows', () => {
		document.body.innerHTML = `
			<div class="table2">
				<table class="table2__table table2__table--sortable">
					<tbody>
						<tr class="table2__row--head table2__row--head-title"><th>Name</th></tr>
						<tr class="table2__row--head sortbottom"><th>2025</th></tr>
						<tr class="table2__row--body"><td>b</td></tr>
						<tr><td>a</td></tr>
						<tr><th>footer</th></tr>
					</tbody>
				</table>
			</div>
		`;
		globalThis.liquipedia.table2.init();
		const name = document.querySelector( 'th' );

		expect( name.classList.contains( 'table2__sort-header' ) ).toBe( true );
		name.click();
		expect( [ ...document.querySelectorAll( 'td' ) ].map( ( td ) => td.textContent ) ).toEqual( [ 'a', 'b' ] );
		expect( bodyLayout() ).toEqual( [ 'plain:2', 'group:1', 'group:1', 'plain:1' ] );
	} );

	describe( 'sorting', () => {
		beforeEach( () => {
			document.body.innerHTML = `
				<div class="table2">
					<table class="table2__table table2__table--sortable">
						<tbody>
							<tr class="table2__row--head table2__row--head-title"><th colspan="3">Title</th></tr>
							<tr class="table2__row--head table2__row--head-columns">
								<th>Name</th><th>Prize</th><th class="unsortable">Note</th>
							</tr>
							<tr class="table2__row--body" data-rowspan-count="2">
								<td>b1</td><td rowspan="2" data-sort-value="900">$900</td><td>x</td>
							</tr>
							<tr class="table2__row--body"><td>b2</td><td>x</td></tr>
							<tr class="table2__row--body">
								<td>c</td><td data-sort-value="1000">$1,000</td><td>x</td>
							</tr>
							<tr class="table2__row--body"><td>a</td><td>$50</td><td>x</td></tr>
							<tr class="table2__row--head"><th colspan="3">Sub</th></tr>
							<tr class="table2__row--body"><td>z</td><td>$5</td><td>x</td></tr>
							<tr class="table2__row--body"><td>y</td><td>$1</td><td>x</td></tr>
						</tbody>
					</table>
				</div>
			`;
			globalThis.liquipedia.table2.init();
		} );

		const names = () => [ ...document.querySelectorAll( '.table2__row--body' ) ]
			.map( ( row ) => row.cells[ 0 ].textContent );
		const header = ( text ) => [ ...document.querySelectorAll( 'th' ) ]
			.find( ( th ) => th.textContent === text );

		test( 'should mark the sortable headers of the last header row', () => {
			const sortHeaders = [ ...document.querySelectorAll( 'th.table2__sort-header' ) ]
				.map( ( th ) => th.textContent );
			expect( sortHeaders ).toEqual( [ 'Name', 'Prize' ] );
		} );

		test( 'should cycle through ascending, descending and the original order', () => {
			header( 'Name' ).click();
			expect( names() ).toEqual( [ 'a', 'b1', 'b2', 'c', 'y', 'z' ] );
			expect( header( 'Name' ).getAttribute( 'aria-sort' ) ).toBe( 'ascending' );

			header( 'Name' ).click();
			expect( names() ).toEqual( [ 'c', 'b1', 'b2', 'a', 'z', 'y' ] );
			expect( header( 'Name' ).getAttribute( 'aria-sort' ) ).toBe( 'descending' );

			header( 'Name' ).click();
			expect( names() ).toEqual( [ 'b1', 'b2', 'c', 'a', 'z', 'y' ] );
			expect( header( 'Name' ).hasAttribute( 'aria-sort' ) ).toBe( false );
		} );

		test( 'should prefer data-sort-value and restart at ascending on another header', () => {
			header( 'Name' ).click();
			header( 'Prize' ).click();
			expect( names() ).toEqual( [ 'a', 'b1', 'b2', 'c', 'y', 'z' ] );
			expect( header( 'Name' ).hasAttribute( 'aria-sort' ) ).toBe( false );
			expect( header( 'Prize' ).getAttribute( 'aria-sort' ) ).toBe( 'ascending' );
		} );

		test( 'should compare numeric keys by value', () => {
			const prize = ( name ) => [ ...document.querySelectorAll( '.table2__row--body' ) ]
				.find( ( row ) => row.cells[ 0 ].textContent === name ).cells[ 1 ];
			prize( 'b1' ).dataset.sortValue = '1.2';
			prize( 'c' ).dataset.sortValue = '-1';
			prize( 'a' ).dataset.sortValue = '1.11';
			header( 'Prize' ).click();
			expect( names() ).toEqual( [ 'c', 'a', 'b1', 'b2', 'y', 'z' ] );
		} );

		test( 'should not sort on unsortable headers', () => {
			header( 'Note' ).click();
			expect( names() ).toEqual( [ 'b1', 'b2', 'c', 'a', 'z', 'y' ] );
		} );
	} );
} );
