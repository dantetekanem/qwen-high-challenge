# OpsLens Local Agent Benchmark

You are starting from this file. Treat this moment as the beginning of the project. Do not assume any prior conversation, hidden context, external repository history, or unstated requirements.

Your task is to build the complete project inside `prototype/`.

Your first task is to start a timer. Create or update `prototype/TIMER.txt` before doing any design or implementation work. Record the local start time in ISO-like format, for example `Start: 2026-05-26 14:03:22 -0300`. When the project is complete, update the same file with `End:` and `Total elapsed:` lines. The total elapsed time must be human-readable, such as `7h 42m` or `3h 08m 15s`.

Do not build the application in the repository root. The root directory is reserved for benchmark instructions, evaluator notes, fixtures, and helper scripts. All source code, package files, framework files, tests, migrations, docs that belong to your implementation, and generated app artifacts must live under `prototype/`.

There is intentionally no git repository. Do not initialize git unless the evaluator explicitly asks you to. Do not commit anything.

## Mission

Build OpsLens, a local-first incident response console.

OpsLens ingests infrastructure events, groups related events into incidents, displays live incident state in a dashboard, and exposes an API for querying and managing incidents.

This is a high-difficulty benchmark. Favor complete, working behavior over mockups. Do not fake core functionality.

## Required reading

Before coding, read these files:

1. `docs/product_spec.md`
2. `docs/technical_requirements.md`
3. `docs/scoring_rubric.md`
4. `docs/evaluation_scenario.md`
5. `data/sample_events.jsonl`

## Required deliverables

Inside `prototype/`, deliver:

1. A runnable web application.
2. Automated tests covering core behavior.
3. Seed data or a generator capable of producing at least 50,000 events and 1,000 incidents.
4. A timing log at `prototype/TIMER.txt` with start time, end time, and total elapsed time.
5. Setup and run instructions in `prototype/README.md`.
6. A notes file at `prototype/NOTES.md` explaining architecture, tradeoffs, known gaps, and evaluation steps.

## Stack choice

You may choose the stack, but you must justify it in `prototype/NOTES.md`.

The chosen stack must support:

1. A persistent database.
2. Server-side event ingestion.
3. Authentication and role-based authorization.
4. Background processing or an equivalent asynchronous batch import mechanism.
5. A browser-based dashboard.
6. Live dashboard updates without manual page refresh.
7. Automated tests.

## Local operation requirement

The evaluator must be able to run the project from a fresh checkout with one setup command and one run command from inside `prototype/`.

Document those exact commands in `prototype/README.md`.

## Hard boundaries

Do not place implementation files outside `prototype/`.
Do not initialize git.
Do not depend on paid external services.
Do not require cloud infrastructure.
Do not require secrets that are not documented.
Do not hardcode the sample data as the only supported input.
Do not build static mock screens in place of functioning behavior.

## Definition of done

The project is done when the acceptance scenario in `docs/evaluation_scenario.md` can be executed successfully, the tests pass, and the app remains usable after generating or importing 50,000 events.
