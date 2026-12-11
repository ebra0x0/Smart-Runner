# Cards / Custody feature (Task 4)

Replaces the Cards placeholder with a database-backed list and a details page.
Read-only except for one local field (the distributor's note).

## Structure (`lib/features/cards/`)

| Layer | Contents |
|---|---|
| `domain/` | `CardsQuery`, `CardSummary`, `CardDetails`, `CardsCounts`; `CardsRepository`; use cases `WatchCards`, `WatchCardsCounts`, `WatchCardDetails`, `UpdateCardNotes` |
| `data/` | `DriftCardsRepository` (SQL search, filters, ordering, limit; watches tables so the UI follows imports) |
| `presentation/` | `CardsCubit`, `CardDetailsCubit`, `CardsPage`, `CardDetailsPage`, list/filter/summary widgets, enum labels |

Wiring: `registerCardsDependencies` (lazy singleton repository), a lazy
`RepositoryProvider<CardsRepository>` in `App`, cubits created by `BlocProvider`
inside the pages, and the details route `/cards/:id` pushed above the shell.
The page receives `onOpenCard`, so the feature never imports the router.

## Behaviour

- Default list: cards with custody status `inCustody` or `notInLatestFile`, ordered by `ZIP5`.
- Search (debounced 300 ms): `ZIP5`, customer name, `ISSUETXT`, `ISSUE`; case-insensitive, wildcards escaped; runs in SQL.
- Filters: custody (all / in custody / not in latest file) and delivery destination; they combine with search; "Reset" clears everything.
- Paging: 50 rows, more are requested near the end of the list.
- Cards missing from the latest file keep their place, with an icon + text badge and an explicit "this does not mean delivered or returned" hint.
- Details: company data (raw, exactly as imported), custody, then local data (notes, corrected/route addresses, phones, appointment, attempt counts, closing/voucher) shown only when it exists.

## Follow-up summaries and filters

Cards list rows include a read-only summary of their earliest pending
follow-up. The Cards repository batch-loads pending follow-ups for the visible
rows and adds only the due time, title and urgency category to `CardSummary`.
It excludes completed reminders and never writes follow-up or card status data.
The shared `core/domain/follow_up_time.dart` classifier uses device-local time
to mark past reminders overdue, same-day reminders today, and future-day
reminders upcoming.

The follow-up quick filters are `All`, `Has follow-up`, `Overdue`, and
`Due today`. They combine with custody, destination and SQL-backed search
filters. `Has follow-up` includes pending reminders of every date; `Overdue`
requires `dueAt < now`; `Due today` requires the local calendar date to match
today while still having `dueAt >= now`. Completed reminders do not match.
- Only `Cards.localNotes` can be edited. No status, company field or custody value is ever written.

## Deliberate limitations

- No bank-only / card-type-only filter: `ISSUETXT` holds both in one value (OQ-061).
- No deadline, urgency or priority ordering or calculations (not in scope).
- `SorResult` is shown only as a raw imported value (C-02).
- Delivered / returned / removed cards are not offered as filters yet: nothing in the app sets those statuses so far (OQ-062).
- Attempts are shown as counts; their outcome lists belong to later tasks.
- Errors are shown with the generic localized message (`errorUnexpected`). Features must not import `app/`, so `AppError` is not used in the cubits; the repository logs failures with static messages.
