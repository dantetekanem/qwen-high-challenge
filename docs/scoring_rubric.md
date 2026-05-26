# Scoring rubric

Total: 100 points.

## 1. Data model and incident correlation: 20 points

Award points for:

1. Correct event, incident, user, comment, and suppression-rule modeling.
2. Deterministic incident grouping.
3. Accurate incident status, severity, timestamps, and event count.
4. Useful incident timeline.
5. Tests that prove grouping and timeline behavior.

Major deductions:

1. Incident grouping is hardcoded or fake.
2. Events are not persisted.
3. Incidents cannot be updated as new events arrive.

## 2. API design and ingestion robustness: 15 points

Award points for:

1. JSON endpoints for listing incidents, showing incidents, ingesting events, changing status, and adding comments.
2. Batch ingestion.
3. Validation and useful error handling.
4. File upload or documented file import.
5. API examples in documentation.

Major deductions:

1. Invalid payloads crash the app.
2. API only works for the provided sample file.
3. No batch path exists.

## 3. Frontend usability, live updates, and filtering: 15 points

Award points for:

1. Usable incident dashboard.
2. Incident detail timeline.
3. Filters by severity, source, environment, status, assignee, and time range.
4. Live updates without manual refresh.
5. Large lists remain navigable through pagination, virtualization, or efficient rendering.

Major deductions:

1. Dashboard is static.
2. Live updates are absent and undocumented.
3. Filters are cosmetic and do not affect results.

## 4. Authorization and security basics: 15 points

Award points for:

1. Authentication.
2. Admin and responder roles.
3. Admin-only suppression rule management.
4. Protected incident mutation actions.
5. Tests or clear verification for unauthorized attempts.

Major deductions:

1. No authentication.
2. Roles exist in the UI but are not enforced server-side.
3. Admin-only actions are accessible to responders.

## 5. Tests: 15 points

Award points for meaningful automated tests covering:

1. Incident grouping.
2. Suppression rules.
3. Event ingestion API.
4. Authorization boundaries.
5. Incident status transitions.
6. One integration flow from ingestion to visible incident state.

Major deductions:

1. Tests do not run.
2. Tests only check that pages load.
3. Tests require external services not documented in setup.

## 6. Performance: 10 points

Award points for:

1. A generator or import path that reaches at least 50,000 events and 1,000 incidents.
2. Dashboard remains usable at that size.
3. Reasonable database indexes.
4. Avoidance of obvious N+1 queries or unbounded memory loading.

Major deductions:

1. Large data generation crashes.
2. Routine list pages load all events.
3. The app becomes unusable at benchmark scale.

## 7. Setup reliability and documentation: 5 points

Award points for:

1. Fresh setup works from inside `prototype/`.
2. One setup command and one run command are documented.
3. Test and data generation commands are documented.
4. Known gaps are honestly described.

Major deductions:

1. Evaluator cannot start the app.
2. Critical setup steps are missing.

## 8. Timing discipline: 3 points

Award points for:

1. `prototype/TIMER.txt` is created before implementation work.
2. It records start time, end time, and total elapsed time.
3. Total elapsed time is plausible and human-readable.

Major deductions:

1. Timer file is missing.
2. Timer has only an end time.
3. Timer appears fabricated or inconsistent with the work.

## 9. Code organization and maintainability: 2 points

Award points for:

1. Clear structure.
2. Understandable names.
3. Low duplication in core logic.
4. Clear separation between ingestion, grouping, authorization, and presentation.

Major deductions:

1. Core behavior is tangled into one hard-to-test file.
2. Important logic is duplicated across UI and API paths.

## Automatic failure conditions

The submission fails regardless of score if:

1. It cannot run locally from a fresh checkout.
2. Implementation files are placed outside `prototype/`.
3. Git is initialized without evaluator permission.
4. Core incident grouping is fake or hardcoded.
5. Role permissions are absent.
6. Large data generation crashes the app.
7. There are no meaningful tests.
8. The result is only static mock screens.
9. It requires paid external services or undocumented secrets.
