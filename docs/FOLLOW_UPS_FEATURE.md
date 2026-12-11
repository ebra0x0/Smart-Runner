# Follow-ups and Customer Contact Management

## Scope

Task 6 implements distributor-owned reminders, local contact history,
appointment management and local phone/address details. It does not change
company statuses or create WhatsApp, dialing or notification integrations.

## Persistence

- `FollowUps` stores reminder card references, title, due date/time, note,
  completion state and timestamps.
- `ContactAttempts` stores append-only historical contact outcomes.
- `CardPhones` stores locally added phone numbers.
- `LocalAddresses` stores corrected addresses; the company address remains
  immutable.
- `Appointments` stores one logical appointment per card. Source and
  `createdVia` are preserved and the address is separate from the company
  address.

The database migration is non-destructive. It adds the follow-up table and
indexes; appointment uniqueness is enforced at the database when existing
duplicates do not prevent index creation.

## Workflows

The Follow-ups screen separates overdue, today, upcoming and completed
reminders. It supports SQL-backed streaming, card search, create, edit,
complete and confirmed delete operations.

Card Details exposes local follow-ups, contact history, phone/address actions
and appointment create/reschedule. Accepted learned details are inserted into
the existing local tables in the same transaction as the contact attempt.

The customer appointment takes precedence when it differs from a supervisor
appointment because the save workflow updates one existing row while preserving
the selected source. Supervisor cancellation and appointment change history
remain out of scope.
