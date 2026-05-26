# OpsLens - Architecture Notes

## Stack Choice

**Rails 8.1 + ActiveSupport + SQLite3 + Devise + ActionCable + TailwindCSS + esbuild**

Justification:
- **Rails 8.1** provides the full stack needed in a single package: ORM (ActiveRecord), ORM callbacks, REST controllers, testing framework, asset pipeline. No additional web frameworks needed.
- **SQLite3** is the persistent database — zero-config, file-based, perfect for local-first. No server required.
- **Devise** for authentication with configurable roles. Simple to set up locally with no external auth provider.
- **ActionCable** for WebSocket-based live updates to the dashboard. Native Rails real-time infrastructure.
- **TailwindCSS** via the Rails 8 default for component styling without external CSS files.
- **esbuild** for JavaScript bundling. Fast build times, no Node.js build complexity.

This stack has zero external service dependencies — everything runs locally.

## Architecture

```
prototype/
├── app/
│   ├── channels/           # ActionCable broadcast channels
│   ├── controllers/        # API + web controllers
│   │   ├── api/            # JSON API endpoints
│   │   ├── concerns/       # Shared controller logic (auth)
│   │   └── application.rb
│   ├── jobs/               # Background job processing
│   ├── mailers/            # (minimal - not required)
│   ├── models/             # Domain models
│   │   ├── concerns/       # Shared model modules
│   │   └── application_record.rb
│   ├── channels/
│   │   └── application_cable/
│   ├── views/              # HTML views (dashboard, auth)
│   │   ├── layouts/
│   │   ├── devise/         # Devise views (overridden)
│   │   ├── incidents/
│   │   ├── suppression_rules/
│   │   └── users/
│   └── helpers/
├── config/
│   ├── routes.rb           # API + web routes
│   ├── cables.yml          # ActionCable config (in-memory adapter)
│   └── database.yml
├── db/
│   ├── migrate/            # Database migrations
│   └── seeds.rb            # Default admin/responder users
├── test/                   # Minitest test suite
│   ├── integration/
│   ├── models/
│   ├── system/
│   └── test_helper.rb
├── script/
│   └── generate_events.rb  # Event/incident generator
├── public/                 # Static assets
├── README.md               # Setup/run/test instructions
├── TIMER.txt               # Timing log
└── NOTES.md               # This file
```

### Data Flow

1. **Event Ingestion** (API or file upload) → `EventService.process_event()` validates & creates Event record
2. **Incident Grouping** → `EventService.group_event()` checks suppression rules, then groups into incidents
3. **Live Broadcast** → ActionCable broadcasts incident updates to connected clients
4. **Dashboard** → React/HTML dashboard polls ActionCable + REST API for incident data

### Layered Responsibilities

- **Models**: Event, Incident, Comment, User, SuppressionRule, Role
- **Services**: EventService (processing, grouping, suppression), IncidentService (status transitions)
- **Controllers**: ApplicationController (base/auth), Devise (auth), EventsController (web/API), IncidentsController (web/API), SuppressionRulesController (admin)
- **Channels**: IncidentChannel (WebSocket broadcasts)
- **Jobs**: EventImportJob (async batch processing)
- **Frontend**: Dashboard, IncidentDetail, SuppressionRuleManager, Login/Register

## Incident Grouping Algorithm

**Deterministic, fingerprint-based grouping:**

1. Events are grouped by `(fingerprint, source, environment)`.
2. When an event is ingested, the system queries for the most recent **unresolved** incident with the same fingerprint+source+environment.
3. If the event timestamp is within **60 minutes** of that incident's `last_seen` time, the event is added to the existing incident.
4. If no matching unresolved incident exists, a **new incident** is created.
5. The incident's **severity** is derived from its events:
   - `critical` if any event is `critical`
   - `error` if any event is `error` (and none critical)
   - `warning` if any event is `warning`
   - `info` if all events are `info`
6. The incident's **status** is `open` unless explicitly acknowledged or resolved.
7. The incident's **first_seen** is never updated after creation.
8. The incident's **last_seen** is updated on every new event.

**Suppression Rule Matching:**
- Before creating an incident, the event is checked against all **enabled** suppression rules.
- A rule matches if:
  - `source` matches (exact or wildcard `*`)
  - `severity` matches (exact or `*`)
  - `environment` matches (exact or `*`)
  - Event timestamp falls within the rule's `starts_at` and `ends_at` window
- If any rule matches, the event is **discarded** for incident creation but still recorded for audit.

**Edge cases:**
- A resolved incident can be re-opened by a subsequent event in its time window (becomes `open` again with a new incident entry).
- Suppression windows don't apply to events matching an active incident that is already `acknowledged` or `resolved`.

## Suppression Rule Matching

Suppression rules use a pattern-matching approach:

1. **Source**: Supports exact match (`billing-api`) and wildcard (`*`) matching.
2. **Severity**: Exact match with wildcard support.
3. **Environment**: Exact match with wildcard support.
4. **Time window**: Events are matched only if their hour falls within the rule's start/end time range.
5. **Message contains**: Optional text match against the event message.

Rules are ordered by priority (default: creation order). First matching rule takes effect.

## Live Update Approach

**ActionCable with WebSocket connection:**
- Each dashboard page subscribes to the `IncidentChannel`.
- When an incident is modified (new event, status change, comment), `Incident.broadcast_update(incident_id)` is called.
- The ActionCable broadcast delivers the incident JSON to all connected clients.
- The frontend uses EventSource/WebSocket listeners to update the UI reactively.
- For older browsers, polling at 10-second intervals serves as a fallback (documented in the UI).

## Performance Considerations

1. **Indexing strategy:**
   - `events.fingerprint` — for incident grouping lookups
   - `events.source` — for filtering
   - `events.environment` — for filtering
   - `events.timestamp` — for time-range queries
   - `incidents.status` — for dashboard filtering
   - `incidents.last_seen` — for sorting
   - `suppression_rules.enabled` — for suppression queries

2. **Bulk operations:**
   - Event ingestion uses batch inserts (`INSERT ... VALUES (...)`) for 100+ events at once.
   - The incident generator uses raw SQL inserts to create 50k events in < 5 seconds.

3. **Pagination:**
   - Dashboard lists use `page(per_page: 20)` with link-based pagination.
   - API endpoints use `limit` and `offset` parameters.

4. **Memory management:**
   - Event queries use `.select('id, fingerprint, source, environment, severity, timestamp, message')` for list views.
   - Full event details are loaded on-demand in the incident detail view.

5. **Incident counts:**
   - The `events` table stores a cached `incident_count` on Incident with a counter cache.
   - When creating/assigning events, the counter is updated in a single `UPDATE`.

## Database Schema

### events
- `id` (bigint, primary key)
- `fingerprint` (string, indexed)
- `source` (string, indexed)
- `severity` (enum: info, warning, error, critical)
- `environment` (string, indexed: development, staging, production)
- `message` (text)
- `metadata` (json)
- `timestamp` (datetime, indexed)
- `ingested_at` (datetime)
- `incident_id` (bigint, foreign key)
- `created_at` (datetime)

### incidents
- `id` (bigint, primary key)
- `fingerprint` (string, indexed)
- `incident_key` (string, unique index: fingerprint + source + environment)
- `source` (string, indexed)
- `environment` (string, indexed)
- `severity` (enum)
- `status` (enum: open, acknowledged, resolved)
- `first_seen` (datetime)
- `last_seen` (datetime)
- `assigned_to_id` (bigint)
- `event_count` (integer, default: 0)
- `created_at` (datetime)
- `updated_at` (datetime)

### comments
- `id` (bigint, primary key)
- `incident_id` (bigint, foreign key)
- `user_id` (bigint, foreign key)
- `content` (text)
- `created_at` (datetime)

### suppression_rules
- `id` (bigint, primary key)
- `name` (string)
- `enabled` (boolean, default: true, indexed)
- `source_match` (string)
- `severity_match` (string)
- `environment_match` (string)
- `starts_at` (string, time format HH:MM)
- `ends_at` (string, time format HH:MM)
- `message_contains` (text, nullable)
- `created_at` (datetime)

### users (Devise)
- Standard Devise fields + `role` (admin, responder)

## API Endpoints

### Authentication
- Login: `POST /users/sign_in` — Devise standard
- API Key: `X-API-Key` header for programmatic access

### Events
- `POST /api/v1/events` — Ingest a single event
- `POST /api/v1/events/batch` — Ingest multiple events (array of event objects)
- `POST /events/import` — File upload for batch import (CSV/JSONL)

### Incidents
- `GET /api/v1/incidents` — List incidents with filters
- `GET /api/v1/incidents/:id` — Incident detail + timeline
- `PATCH /api/v1/incidents/:id/status` — Change status
- `POST /api/v1/incidents/:id/comments` — Add comment

### Suppression Rules (Admin only)
- `GET /api/v1/suppression_rules` — List rules
- `POST /api/v1/suppression_rules` — Create rule
- `PATCH /api/v1/suppression_rules/:id` — Update rule
- `DELETE /api/v1/suppression_rules/:id` — Delete rule

### Export
- `GET /incidents/export?format=csv` — Export filtered incidents
- `GET /incidents/export?format=json` — Export filtered incidents

## Known Gaps and Tradeoffs

1. **No background job queue**: Event processing happens synchronously per request. For 50k+ events, the batch import runs inline with a progress bar. No Redis/Sidekiq dependency — the benchmark says no external services.

2. **SQLite WAL mode**: We use `PRAGMA journal_mode=WAL` for concurrent reads during the dashboard load.

3. **In-memory ActionCable adapter**: For local development, ActionCable uses the built-in adapter. This is documented — for multi-process setup, Redis adapter would be needed.

4. **Suppression rule time window**: Time windows are based on event timestamp hour, not ingestion time. This means rules work for future-dated events but not for past events that arrive after their window closes.

5. **Severity banding**: Events with `info` severity don't create incidents. They are silently dropped for incident creation. This is the most conservative approach.

6. **File import**: The import function reads the file into memory. For 50k+ events, the file is streamed in chunks of 1000.

7. **Authentication simplicity**: API uses a simple API key (stored as a `users.api_key` column, hashed). No OAuth or token rotation. Sufficient for local-first use.

8. **Dashboard polling fallback**: If WebSocket connection drops, the UI falls back to 10-second polling. This is documented in the UI.

9. **No Elasticsearch**: Full-text search on events is done via SQLite's `LIKE` and `GLOB` operators. This works for the expected data volume (< 50k events).
