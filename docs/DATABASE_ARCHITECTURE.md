# Database Architecture

Status: Task 3 initial implementation.

Smart Runner uses a local Drift/SQLite database. Imports accept `.xlsx` files only.

Rows are merged by `ZIP5`, after trimming surrounding whitespace and converting to uppercase, while preserving the original raw `ZIP5`.

The card state model remains split into separate dimensions:

- official company status: imported raw fields only (`SorResult`, `CcResult`, `CcApp`)
- custody status: `Cards.custodyStatus`
- local organisational state: deferred until screens need it
- delivery attempts: `DeliveryAttempts`
- closing/voucher state: `ClosingRecords`

These must not be collapsed into one status enum.

## Import file format

Only `.xlsx` is accepted.

Rejected formats:

- `.csv`
- `.pdf`
- `.xls`
- files without an extension
- any other extension

## Import identity

`ZIP5` is the card identity.

Rules:

- raw value is stored in `zip5Raw`
- matching value is `trim().toUpperCase()`
- duplicate normalized `ZIP5` values inside one imported file are reported as row issues and are not merged silently
- rows without `ZIP5` are stored in `ImportRows` but do not create or update a card

## Raw preservation

Each import stores:

- the batch metadata in `ImportBatches`
- every row in `ImportRows`
- every valid company snapshot in `CardSourceSnapshots`
- unknown columns as JSON

## Merge behaviour

First import:

- creates cards for valid, non-duplicate rows
- sets origin to `imported`
- sets custody status to `inCustody`
- defaults destination to `customer`

Repeated import:

- updates company-owned fields
- preserves local fields: destination, local notes, local addresses, phones, appointments, attempts, closing and voucher records
- reconciles manual cards with the same `ZIP5` by changing origin to `imported`

Missing from latest file:

- active in-custody cards absent from the latest valid file are marked `notInLatestFile`
- they are never deleted or completed automatically

## Dates

Date-only source fields use `DateOnlyConverter` and are persisted as `yyyy-MM-dd`.

`SorDate` uses `WallClockConverter` and is persisted as `yyyy-MM-ddTHH:mm:ss`. It is a local wall-clock value, not a real UTC instant.

Invalid date text remains in the raw fields and is reported in `ImportRows.issueCodesJson`.