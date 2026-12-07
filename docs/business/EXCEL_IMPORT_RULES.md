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
| **Missing card** (known locally, absent from the daily file) | Shown differently. The distributor confirms its removal after the new file is pulled and custody is updated, and tells the app whether it was **delivered** or **returned**. If delivered, the app shows a page to fill in the delivered card's data (so it is stored for later), then the voucher question ("was the voucher handed over?"), so a delivered card with an outstanding voucher stays visible for handover. If returned, the return reason is chosen from the list. Never deleted silently or treated as completed. | CONFIRMED (S, R3, R4, R5). Permanent vs temporary: OQ-047. Fields of the data page: OQ-053 residual |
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
