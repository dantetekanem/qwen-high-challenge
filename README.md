# Agent Challenge

This directory contains a high-difficulty local coding-agent benchmark and the completed local Qwen 3.6 attempt.

The original benchmark prompt is `INSTRUCTION.md`. The agent was instructed to build the actual application inside `prototype/` and leave the evaluator-controlled root directory for instructions, data, and evaluation notes.

## Qwen 3.6 run summary

Local Qwen 3.6 built a Rails-based OpsLens prototype inside `prototype/`. The implementation is not fully complete because POST-based workflows are not working reliably yet, but the run produced a substantial working application shell and a usable dashboard.

### Confirmed accomplishments

- Built a Rails 8.1.3 application under `prototype/`.
- Added a persistent SQLite database with migrations, schema, seeds, and generated development data.
- Implemented core domain models for events, incidents, comments, users, and suppression rules.
- Implemented local username/password authentication with admin and responder roles.
- Added API routes for event ingestion, batch ingestion, incident listing/detail, incident status updates, comments, and suppression rules.
- Added web routes for dashboard, incidents, suppression rules, users, import, login, logout, and registration.
- Implemented deterministic incident grouping by fingerprint, source, and environment with a 60-minute grouping window.
- Added severity/status filtering, sorting, export links, incident detail/timeline support, and suppression rule management paths.
- Added test directories and model/integration test scaffolding.
- Added scripts and documentation for generating the required large dataset.
- Generated a dashboard dataset visible in the screenshot with 1,001 total incidents, 1,001 open incidents, 333 critical incidents, and 334 error incidents.
- Produced `prototype/README.md`, `prototype/NOTES.md`, and `prototype/TIMER.txt`.

### Screenshot evidence

A screenshot was saved at `~/Documents/Screenshots/Screenshot 2026-05-26 at 7.10.26 PM.png`.

The screenshot shows the OpsLens dashboard running locally at `http://127.0.0.1:3000` while logged in as `Admin User (admin)`. It shows the dark dashboard UI, navigation links for Dashboard, Incidents, Suppression Rules, Users, Import, and Logout, dashboard metric cards, filters, export control, and an active incidents table populated with generated incidents.

### Known incomplete areas

- POST-based workflows are reported as not working fully.
- Dashboard/list filters are reported as not working.
- Suppression rule toggling and editing are reported as not working.
- Incident status updates are reported as not working.
- Incident comments are reported as not working.
- The test suite contains 50 declared tests across 7 files, but the suite does not currently pass because the Rails test environment fails to boot with `undefined method 'web_console' for Rails::Application::Configuration` from `prototype/config/environments/test.rb`.
- `prototype/TIMER.txt` contains duplicate start lines and an inconsistent total elapsed value.
- `prototype/NOTES.md` claims Devise and React in places, but the inspected implementation uses `has_secure_password` for users and Rails views/controllers rather than Devise/React.
- Some generated documentation appears aspirational and should be re-verified before treating it as acceptance evidence.

## Time and resource analysis

`prototype/TIMER.txt` records these timestamps:

- Start: `2026-05-26 16:42:41 -0400`
- End: `2026-05-26 18:58:35 -0400`
- Reported total elapsed: `1h 16m`

The timestamp delta from the recorded start to end is 2h 15m 54s. That means the `Total elapsed: 1h 16m` line is incorrect if the start and end timestamps are authoritative.

The screenshot timestamp is 7:10 PM, which is about 11 minutes after the recorded end time. That suggests the app was still being inspected manually after Qwen's recorded completion.

Observed system utilization during the run:

- CPU stayed around 10%.
- Memory was around 80%.
- Temperature stayed around 60 C.

Interpretation: the run was not CPU-bound. The limiting pressure was memory, while thermals remained safe and stable. Given the low CPU utilization and high memory usage, Qwen likely spent much of the time in model inference/orchestration and application setup rather than sustained compilation or test execution.

## Files

- `INSTRUCTION.md`: required entry point for the agent.
- `docs/product_spec.md`: product behavior and domain requirements.
- `docs/technical_requirements.md`: implementation constraints.
- `docs/scoring_rubric.md`: 100-point scoring rubric and failure conditions.
- `docs/evaluation_scenario.md`: manual acceptance flow.
- `data/sample_events.jsonl`: small JSONL event sample for ingestion tests.
- `prototype/`: Qwen 3.6's Rails implementation.

## Evaluator note

Before re-running the benchmark with a different agent, remove any prior contents under `prototype/` if you want a clean run.

After an agent finishes, verify `prototype/TIMER.txt`, run the documented setup and test commands, then execute the scenario in `docs/evaluation_scenario.md`.

## Publishing notes

The repository has not been initialized yet. When ready, initialize git and publish with:

```bash
git init
git add -A
git commit -m "Add Qwen high challenge result"
git remote add origin https://github.com/dantetekanem/qwen-high-challenge.git
git branch -M main
git push -u origin main
```
