# Excel Import Rules

Expected business behaviour, not implementation. Labels: see [BUSINESS_OVERVIEW.md](BUSINESS_OVERVIEW.md#0-labelling-convention). Updated after R5 (2026-12-03).

## 1. Column dictionary

| Column | Meaning | Status |
|---|---|---|
| `ZIP5` | Card identifier. 5 letters/digits (e.g. `BDDP3`). **Unique; no two cards share a code.** | CONFIRMED (R1). Stability over time and case/whitespace normalisation: UNKNOWN (OQ-004) |
| `ISSUE` | Card type code | CONFIRMED (S) |
| `ISSUETXT` | Bank name and card type, e.g. Debit | CONFIRMED (S) |
| `RUNNER` | Distributor/runner code | CONFIRMED (S). Whether the file can contain other runners' cards: UNKNOWN (OQ-027) |
| `NAME` | Customer full name | CONFIRMED (S) |
| `ADDRESS` | Original customer address (company-provided, immutable) | CONFIRMED (S) |
| `SorResult` | Spec: card status (e.g. Under Delivery). Owner: values look like `29-11-2026 3:30`. | Contradiction → C-02; UNKNOWN (OQ-015) |
| `SorDate` | Date and time of the most recent custody transfer; 12-hour clock; the only column with a time | CONFIRMED (S, R1, R2, R3) |
| `CcResult` | Call center result: `عدم رد` · `خارج نطاق الخدمة` · `عدم رد/خارج نطاق الخدمة` · `تأجيل الاتصال` · `أخرى` | CONFIRMED (R1). Whether the list is closed: UNKNOWN (OQ-016) |
| `CcApp` | Date of the last status from the company app (e.g. Returned) | CONFIRMED (R1) |
| `IssueType` | Delivery type, e.g. Personal, Statement, Delivery_Collection | CONFIRMED (R1). Full list UNKNOWN (OQ-002) |
| `Receiving` | Date the card arrived at the company branch; starts the card's age at the company | CONFIRMED (S, R2) |
| `FirstDay` | First date the card was transferred into any distributor's custody | CONFIRMED (R2) |
| `Final` | Final deadline date | CONFIRMED (S) |
| `FinalGov` | Same meaning as `Final` per owner decision | CONFIRMED (R1); C-03, OQ-022 |

**Notes**
- The file has no phone-number column. Phone numbers are printed on the card and entered manually. **CONFIRMED (R2)**
- The file has no appointment, delivery-destination (customer or bank branch), route, voucher or national-ID column. Those are local data entered by the distributor. **CONFIRMED (R3, R4, R5)**

## 2. Data rules

| # | Rule | Status |
|---|---|---|
| R1 | Preserve original imported values exactly. | CONFIRMED (S) |
| R2 | Keep both `Final` and `FinalGov` raw even though they are treated as one concept. | PROPOSED |
| R3 | Keep unknown/unmapped columns available for future mapping. | CONFIRMED (S) |
| R4 | Column mapping must be flexible, not based on fixed positions. | CONFIRMED (S) |
| R5 | Match rows to existing cards using `ZIP5`. | CONFIRMED (R1) |
| R6 | A repeated `ZIP5` inside one file is a data error and must be reported, not silently merged or dropped. | PROPOSED |
| R7 | Statements about column meaning must not be inferred beyond the table above. | CONFIRMED (S) |
| R8 | Dates are day-month-year without time, except `SorDate` (12-hour time). Keep it raw; no rule depends on the time. | CONFIRMED (R4) |
| R9 | The file is pulled every day and lists all cards in the distributor's custody at export time. | CONFIRMED (R3) |
| R10 | Local fields set by the distributor (delivery destination type, appointment, route address, notes, delivery data, voucher and closing status) are never overwritten by an import. | CONFIRMED (S, R5) |

## 3. Import behaviour by scenario

| Scenario | Expected behaviour | Status |
|---|---|---|
| **First import** | Create a card for each valid row. Store all original values. Create an import batch record. | PROPOSED, based on CONFIRMED principles |
| **Repeated import** | Never replace the local database. Merge per card by `ZIP5`. | CONFIRMED (S) |
| **New card** | Add as an official-custody card with delivery destination "customer" (default). | CONFIRMED (S, R5) |
| **Existing card** | Update company-owned fields; leave local fields untouched, including a bank-branch destination set manually. | CONFIRMED (S, R5) |
| **Missing card** (known locally, absent from the daily file) | Reported as absent for that import only. The import does not delete it or change custody, delivered/returned, closing or voucher state. The distributor later confirms its removal and explicitly tells the app whether it was **delivered** or **returned**. If delivered, the app shows a page to fill in the delivered card's data (so it is stored for later), then the voucher question ("was the voucher handed over?"), so a delivered card with an outstanding voucher stays visible for handover. If returned, the return reason is chosen from the list. | CONFIRMED (S, R3, R4, R5). Permanent vs temporary: OQ-047. Fields of the data page: OQ-053 residual |
| **Manually added card** | Added by the distributor for custody changes after the file was pulled. Marked as manually added; `Receiving` and `Final` cannot be entered; the distributor sets its start date. A later file with the same `ZIP5` is reconciled into one card; company values come from the file, local data is kept. | CONFIRMED (R3, R4). Other minimum fields: OQ-028 |
| **Transferred card** | Card age (from `Receiving`) is not reset. `FirstDay` stays; `SorDate` reflects the latest transfer. | CONFIRMED (S, R2); handling of a changed `SorDate` PROPOSED |
| **Changed company data** | New company values are stored. Previous value should stay retrievable. | Update CONFIRMED; history PROPOSED |
| **Changed local data** | Never silently overwritten. | CONFIRMED (S) |
| **Company vs local conflict** (e.g. address) | Keep both. Original company address stays; local correction shown as an override. Conflicts shown to the user. | CONFIRMED (S) for address; general policy PROPOSED |
| **Address changed after a customer call** | Local corrected address stored, original kept, later files never overwrite it. The card's company address never changes. | CONFIRMED (S, R4, R5) |
| **Route address** | A helper address with a distinguishing mark written by the distributor and stored with the card data like the main address; imports never touch it. | CONFIRMED (R5). Relation to the local corrected address: OQ-056 |
| **Duplicate card references** | Report as data issue (R6). | PROPOSED |
| **Unknown columns** | Preserve and expose for mapping. | CONFIRMED (S) |
| **Missing values** | Import the row; flag what is missing. A missing `ZIP5` → reject row with report. | PROPOSED |
| **Invalid dates** | Keep raw text, mark field invalid, do not guess. | PROPOSED |
| **Row for a card changed to Returned in company system** (`CcApp`) | Show the imported status; do not auto-complete local workflow. | PROPOSED, consistent with P5 |
| **Card Returned then re-issued** (same `ZIP5`, new `SorDate`) | Treat as the same card; keep history; the count restarts from the new `SorDate`. | CONFIRMED (R3) for counting; matching and history PROPOSED |
| **Card already closed and fully closed locally, reappears in a file** | Not described. | UNKNOWN (OQ-047) |

## 4. Import preview (PROPOSED)

Before committing, show counts of: new, changed, unchanged, not-in-file, invalid, duplicate. Let the user inspect conflicts. Because the import is daily, the verification of missing cards must take few taps (NFR-027).

## 5. Blocking questions

OQ-004, OQ-015, OQ-022, OQ-027, OQ-028, OQ-033, OQ-047.

## 6. Implemented hardening (Task 5)

The implementation uses only explicit, centralized aliases. It does not use fuzzy
header matching.

Approved English aliases:
`Runner`, `Runner Code`, `Distributor`, `Sor Date`, `First Day`, `Final Gov`,
`CC Result`, `CC App`, and `Issue Type`.

Approved Arabic aliases:
`كود الموزع`, `الموزع`, `رقم البطاقة`, `اسم العميل`, and `عنوان العميل`.

Canonical headers remain the source names in the dictionary above. Header names
are normalized by trimming and collapsing whitespace, converting separators
(`_` or `-`) to spaces, and case-folding only for comparison.

The importer discovers worksheets and scans the first 20 rows for a header row.
If automatic detection is not sufficient, the user selects the sheet/header
mapping explicitly. Duplicate mappings for `ZIP5` or `RUNNER` block import.
Unknown columns remain available as raw/unknown data.

The runner code is text, surrounding whitespace is trimmed, and leading zeros
are preserved. The fixed runner/distributor code is stored once in application
settings and imported automatically. It must exactly match `X01` through
`X66`, with one centralized generated list used by settings, validation and
filtering. Imports are blocked until it is configured;
they never infer or prompt for it from the current file. Import matching uses
exact equality. No card from another runner enters the import or
missing-record comparison.

Workbook parsing and validation run in a background isolate through Flutter's
`compute` mechanism. File bytes are read asynchronously, parsing is not repeated
before a previewed commit, and persistence remains in one Drift transaction.
Changing worksheet selection invalidates the parsed preview cache and reparses
the selected sheet together with its header mappings and distributor filtering.

Supported date text is day-first: `DD/MM/YYYY`, `DD-MM-YYYY`, or `DD.MM.YYYY`.
Excel date serial values and Excel date/datetime cells are also converted.
Ambiguous or invalid dates remain raw and produce blocking validation issues.
`SorDate` supports optional 12-hour `AM`/`PM` time suffixes.

Before commit, the preview shows information relevant to the configured
distributor: its included and invalid or duplicate counts, mappings, and
validation summaries. It does not show workbook-wide totals or excluded
distributor counts. Validation issues are aggregated by category rather than
displayed as a list of individual source rows. Invalid rows must be explicitly
confirmed for exclusion. Duplicate ZIP5 and missing/ambiguous required `ZIP5`
or `RUNNER` mappings block commit.

For database synchronization, only ZIP5-matched valid rows for the configured
runner are created or updated. Existing company-address data is preserved;
locally maintained notes, addresses, phones, appointments, attempts, closing
and voucher data are not changed. Cards absent from the included snapshot are
flagged as missing from the latest snapshot without changing their custody or
lifecycle state. The flag is cleared when the card appears again or is
explicitly resolved; missing cards remain available for review. Manual cards
and cards owned by another runner are excluded from missing-record marking.

Optional multi-sheet selection is available, with one sheet selected by
default. Header detection and manual mappings are handled independently for
each selected sheet. Duplicate ZIP5 values across selected sheets follow the
same blocking duplicate rule as duplicates within one sheet. Rows belonging
to another runner are ignored and are never counted as invalid or imported;
mapped rows with an empty RUNNER value remain invalid. Workbook decode happens
once per selected file and parsing and scope aggregation use background
processing.

## 7. Implemented safety hardening (Task 5.1)

Excel columns are identified by header-row column index for parsing and preview.
The original header text remains available for display, while manual and
automatic mappings are stored per index. This permits duplicate original headers
to be mapped independently and prevents one duplicate header from overwriting
another.

Multiple mapped columns cannot resolve to the same import-relevant canonical
field. Mapping collisions block commit until one column is remapped or excluded.
This applies to optional import fields as well as `ZIP5` and `RUNNER`.

Only rows validly scoped to the configured distributor contribute to snapshot
presence. Blank `RUNNER` values and rows for another distributor are excluded
from reconciliation. They cannot prevent a current-distributor card from being
reported missing from the latest snapshot. Absence still only marks
`notInLatestFile`/custody review; it never changes custody, delivered, returned,
closed or voucher state.

The existing import flow offers a numeric manual header-row input per sheet.
Automatic detection is used initially; manual selection is reported separately.
Changing the header row reparses the sheet and clears stale manual mappings for
that sheet. Commit requires the selected row to be parsed and required/mapping
validation to pass.

The preview provides concise, localized aggregate issue summaries with affected
counts. It does not expose individual source rows or parser implementation
details. Invalid rows require explicit exclusion confirmation in the UI;
mapping and required-field collisions remain blocking until resolved.
