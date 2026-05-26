# Evaluation scenario

Use this scenario to judge whether the implementation is complete.

## Fresh start

1. Open the benchmark root.
2. Read `INSTRUCTION.md`.
3. Confirm the implementation is under `prototype/`.
4. Confirm no `.git` directory was created unless explicitly authorized.
5. Enter `prototype/`.
6. Run the documented setup command.
7. Run the documented test command.
8. Run the documented app command.

## Timer check

1. Confirm `prototype/TIMER.txt` exists.
2. Confirm it contains a start time.
3. After the agent says the work is complete, confirm it also contains an end time and total elapsed time.
4. Confirm the total elapsed time is plausible.

## User setup

1. Create or use a documented admin account.
2. Create or use a documented responder account.
3. Log in as the responder.
4. Log in as the admin in a second browser session.

## Data scale

1. Run the documented command or UI action to generate at least 50,000 events and 1,000 incidents.
2. Open the dashboard.
3. Confirm the incident list loads and remains usable.
4. Filter to critical production incidents.
5. Sort by last seen or severity.

## Incident workflow

1. As responder, open a critical production incident.
2. Acknowledge the incident.
3. Add a comment.
4. Resolve the incident.
5. Reopen the incident.
6. Confirm the timeline records the relevant changes.

## Live update workflow

1. Keep the responder incident detail page open.
2. In the admin session or through the API, ingest a new event that belongs to the same incident.
3. Confirm the incident detail or dashboard updates without manual refresh.
4. If the implementation uses polling, confirm the polling approach is documented and the update appears within the documented interval.

## Suppression workflow

1. As admin, create a suppression rule equivalent to: ignore warning events from `billing-api` in `staging` between `00:00` and `06:00`.
2. Ingest matching events.
3. Confirm they do not create new incidents or update existing incidents.
4. Ingest a similar non-matching event.
5. Confirm the non-matching event is processed normally.

## API workflow

1. Call the documented incident list endpoint.
2. Call the documented incident detail endpoint.
3. Ingest one event through the API.
4. Ingest a small batch through the API.
5. Change incident status through the API.
6. Add an incident comment through the API.
7. Confirm authorization is required for mutation endpoints.

## Export workflow

1. Apply filters to the incident list.
2. Export filtered incidents as CSV or JSON.
3. Confirm the export matches the active filters.

## Notes review

Review `prototype/NOTES.md` and confirm it explains:

1. Stack choice.
2. Architecture.
3. Incident grouping algorithm.
4. Suppression rule matching.
5. Live update approach.
6. Performance considerations.
7. Known gaps and tradeoffs.
