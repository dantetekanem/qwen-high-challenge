# Technical requirements

## Local-first

The application must run locally without cloud services. External package installation is allowed if documented, but the completed app must not require a paid API, SaaS account, or private secret.

## Project location

All implementation files must be placed under `prototype/`.

The benchmark root may only contain the benchmark materials supplied by the evaluator.

## Setup

From inside `prototype/`, the evaluator must have:

1. One setup command.
2. One run command.
3. One test command.
4. One command or UI path to generate 50,000 events and 1,000 incidents.

Document these commands in `prototype/README.md`.

## Persistence

Use a real persistent database. SQLite is acceptable. PostgreSQL is acceptable if setup is still simple and documented.

Do not use an in-memory-only store for the primary application state.

## Authentication and authorization

The app must include authentication.

At minimum:

1. Admin role.
2. Responder role.
3. Admin-only suppression rule management.
4. Protected incident mutation actions.
5. Tests or documented manual verification for unauthorized access.

## Background or asynchronous work

The app must handle large event imports without blocking the UI indefinitely.

Acceptable options include:

1. A background job worker.
2. A framework-native async task queue.
3. A resumable import command with progress displayed or logged.
4. A carefully documented batch processor.

## Live updates

The dashboard must update without manual refresh when incidents change.

Acceptable mechanisms include:

1. WebSockets.
2. Server-sent events.
3. Framework-native live streams.
4. Polling only if it is explicit, efficient, and documented as a tradeoff.

## Performance

The app must remain usable after generating or importing at least 50,000 events and 1,000 incidents.

The implementation should avoid:

1. Loading all events into memory for routine list pages.
2. N+1 queries in incident lists.
3. Unbounded dashboard rendering.
4. Full-table scans where a simple index would be expected.

## Validation

Validate ingested event payloads.

Reject or record errors for invalid events. Invalid input must not crash the server.

## Testing

Include automated tests for:

1. Incident grouping.
2. Suppression rules.
3. Event ingestion API.
4. Authorization boundaries.
5. Incident status transitions.
6. At least one integration flow from ingestion to dashboard or API-visible incident.

## Documentation

`prototype/README.md` must include setup, run, test, seed/generate, and API examples.

`prototype/NOTES.md` must include architecture, stack justification, incident grouping algorithm, live update approach, performance considerations, tradeoffs, and known gaps.
