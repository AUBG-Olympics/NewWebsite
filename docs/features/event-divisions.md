# Event divisions

An event, for example "Table tennis", can have several **divisions**, such as "Men's singles", "Women's singles" and "Doubles". Each division has its own team size, registration limit and waitlist. Participants register for a specific division.

## Key rules

| Setting | Meaning |
|---|---|
| `min_teammates` / `max_teammates` | Teammates **in addition to** the person registering. Singles = `0`/`0`, doubles = `1`/`1`. The minimum can't exceed the maximum. |
| `max_participants` | How many **entries** are allowed. One solo player or one whole team counts as one entry. `null` = unlimited, `0` = registration closed. |
| `waitlist_max_participants` | Extra entries accepted on a waitlist once the division is full. `0` = no waitlist. |

- Every event needs **at least one active division**, and division names must be unique within the event.
- The same email can register once **per division**, so someone can play both singles and doubles.
- Removing a division from the list **retires** it instead of deleting it. Past registrations, and their exports, are kept.
- The number of divisions isn't stored separately. It's always counted from the active divisions.

## Where it shows up

- **Admin:** the event editors, `/admin/challenging-wednesday` and the D-Day editor, manage the list of divisions with add/remove controls and per-division settings.
- **Public:** the signup forms (for example `/challenge`) let participants pick a division. The team fields and "full / waitlist / closed" status update to match it.

## API

Creating or updating an event takes a `divisions` array:

```json
{
  "name": "Table tennis",
  "is_current": true,
  "divisions": [
    {"name": "Men's singles", "min_teammates": 0, "max_teammates": 0, "max_participants": 16},
    {"name": "Women's singles", "min_teammates": 0, "max_teammates": 0, "max_participants": 16},
    {"name": "Doubles", "min_teammates": 1, "max_teammates": 1, "max_participants": 8, "waitlist_max_participants": 2}
  ]
}
```

- **Updating:** include each existing division's `id` (returned by the API). IDs stay the same when names or limits change. Leaving an `id` out of the list retires that division.
- **Old fields are rejected.** The event-level gender, teammate and capacity fields from before divisions existed return an error. They aren't silently ignored.
- **Registrations** send a `division_id`. The backend checks that the division is active and belongs to the event, validates the team size, and enforces the limit while holding a lock on the event row, so two people can't take the last spot at the same time. Counting and duplicate checks use the event and division IDs, not the sport name sent by the browser.
- **Capacity responses** contain a `divisions` array, with `full`, `waitlist`, `closed` and counts for each division. The top-level flags say whether *all* regular spots are full and whether *any* division still takes waitlist entries.

If the admin page receives an event without `divisions`, it's talking to an outdated backend. It shows an error and blocks saving instead of guessing.

## Google Sheets export

- Each event exports to one spreadsheet, **`Registrations – Event <id>`**, in the configured Drive folder. Because the name uses the event's ID, renaming the event doesn't create a new spreadsheet.
- **Each division gets its own tab.** Renaming a division renames its tab. Retired divisions with registrations are still included.
- Rows are sorted by registration ID, with columns: registration ID, entry number, status (registered / waitlist), name, sport, division, active/retired, team name, teammates (one per line in a single cell), phone and email.
- All values are written as plain text, so phone numbers keep their leading zeros and nothing is interpreted as a spreadsheet formula.
- Each tab has a frozen header row, filters and wrapped text, and waitlist rows are highlighted. Status is calculated from the division's **current** limit, so changing a limit changes statuses on the next export.
- A new registration re-exports its division automatically. The manual export (admin) rebuilds all divisions of the event. Exports **replace the generated content**, so keep your own notes in a separate tab.
- If an automatic export fails, for example because of a Google access problem, the registration is still saved and the error is logged. Fix the access, then run the manual export.

Export can only be tested where Sheets credentials are configured, which is currently production or a local setup with development credentials. It's not available on staging.

## Database

- `event_divisions` has one row per division.
- `form_submissions.division_id` links each registration to its division, and is required.

### Database migrations

- **`f9a2b3c4d5e6`** creates `event_divisions`, adds `division_id` to registrations and converts old events. Gendered events became Men/Women divisions, others a single "Open" division, and registrations with unknown gender went to an "Unspecified" division so none were lost. It stops early if old team or capacity settings are invalid.
- **`a0b3c4d5e6f7`** then drops the old event-level gender, teammate, capacity and waitlist columns, and the registration gender column. **It can't be downgraded**, because the dropped data is gone. Back up the database before running it on an existing installation.

## Tests

- Backend: run from `backend/`: `python -m unittest discover -s tests -v`. The Google API is mocked in these tests. They cover content, waitlists, retired divisions, renames, retries, task ordering and formatting.
- Setting `MIGRATION_TEST_ADMIN_URL` to a **local, throwaway** MySQL admin URL also runs the migration tests and the concurrent-capacity tests.
- Frontend: `pnpm run test:divisions` in `frontend/`.
