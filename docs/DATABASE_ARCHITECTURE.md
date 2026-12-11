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

## Task 5 hardening

The importer discovers sheets and detects a header row, with explicit UI
selection as fallback. Header matching is a centralized exact/alias map; duplicate
canonical mappings block required imports and are never auto-resolved.

Runner filtering occurs before parsing synchronization. The configured runner
code is trimmed only, preserving leading zeros and exact text identity. Other
runner records are excluded from ImportRows, card changes and missing-record
comparison.

The import transaction writes batch, rows and snapshots only after preview
validation. Invalid rows are stored as issues only when the user explicitly
allows them to be excluded. Existing cards retain locally owned fields and
the first imported company address. Missing runner-owned cards receive
`notInLatestFile`; no official lifecycle transition is applied.

## Task 6 local communication data

Schema version 2 adds the `FollowUps` table. Reminders reference `Cards.cardId`,
store a local due date/time and remain independent of card custody status.
They are not deleted by Excel reconciliation or card removal.

The existing `Appointments`, `ContactAttempts`, `CardPhones`, and
`LocalAddresses` tables are reused:

- contact attempts are append-only historical records;
- learned phones and corrected addresses are inserted as local records;
- corrected addresses never update `Cards.companyAddressRaw`;
- appointments keep their source, manual/supervisor creation mode, mandatory
  flag, date and separate address text.

The migration creates follow-up indexes for card/due-date and
completion/due-date queries.

Schema version 3 adds `ContactAttempts.channel` with a migration default of
`unknown`, preserving historical records without guessing their channel. It
also adds `Appointments.isActive`. Legacy duplicate appointments are preserved;
migration marks exactly one active row per card: a customer source is preferred,
otherwise the latest updated row and highest ID are used deterministically.
A partial unique index on `appointments(cardId) WHERE isActive=1` prevents
additional active rows. Repository reads use the active marker.

Cards list follow-up filtering and summaries reuse the existing `FollowUps`
table; they do not add a table or per-card subscription. The Cards repository
loads matching card IDs once for follow-up filters and batch-loads the earliest
pending reminder for visible card IDs. Only `isCompleted = 0` rows are used.