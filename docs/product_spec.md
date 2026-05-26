# Product spec: OpsLens

OpsLens is a local-first incident response console for simulated infrastructure events.

The product helps responders understand active incidents, see event timelines, acknowledge ownership, and resolve or reopen incidents. It helps admins configure suppression rules that prevent known noisy events from creating incidents.

## Users

### Admin

Admins can do everything responders can do. Admins can also manage users, view all incidents, create suppression rules, disable suppression rules, and inspect ingestion statistics.

### Responder

Responders can view incidents, filter incidents, acknowledge incidents, assign incidents if supported, add comments, resolve incidents, and reopen incidents.

## Core objects

### Event

An event represents one infrastructure signal.

Required fields:

1. `timestamp`
2. `source`
3. `severity`
4. `environment`
5. `message`
6. `fingerprint`
7. `metadata`

Valid severities are `info`, `warning`, `error`, and `critical`.

Valid environments should include at least `development`, `staging`, and `production`.

### Incident

An incident groups related events.

Required behavior:

1. Incidents have a status: `open`, `acknowledged`, `resolved`.
2. Incidents have a severity derived from their events.
3. Incidents have first seen and last seen timestamps.
4. Incidents expose an event count.
5. Incidents have a timeline including status changes, comments, and ingested events.
6. Incidents can be assigned to a user, or the implementation must clearly document why assignment was simplified.

### Comment

A comment belongs to an incident and a user.

### Suppression rule

A suppression rule prevents matching events from creating or updating incidents.

Minimum fields:

1. Name
2. Enabled flag
3. Source matcher
4. Severity matcher
5. Environment matcher
6. Time-of-day window
7. Optional message contains matcher

Example rule: ignore warning events from `billing-api` in `staging` between `00:00` and `06:00`.

## Incident grouping

Grouping must be deterministic.

At minimum, events belong to the same incident when they share:

1. Fingerprint
2. Source
3. Environment
4. A compatible severity band
5. A time window close enough to be considered the same issue

The exact algorithm is up to the implementer, but it must be documented in `prototype/NOTES.md` and covered by tests.

A reasonable default is to group events with the same fingerprint, source, and environment into the most recent unresolved incident if the new event arrives within 60 minutes of that incident's last seen timestamp. If no matching unresolved incident exists, create a new incident.

## Dashboard

The dashboard must show active incident state.

Required dashboard capabilities:

1. List incidents.
2. Filter by severity, source, environment, status, assignee, and time range.
3. Sort by last seen, severity, or event count.
4. Open an incident detail view.
5. Show an incident timeline.
6. Acknowledge, resolve, and reopen incidents.
7. Add comments.
8. Show live updates when another browser session changes an incident or when new events are ingested.

## API

The app must expose JSON endpoints for:

1. Listing incidents.
2. Showing one incident with timeline.
3. Ingesting one event.
4. Ingesting a batch of events.
5. Changing incident status.
6. Adding incident comments.

Authentication requirements for API access may be simple, but they must be documented.

## Imports and generators

The app must support event ingestion through both:

1. JSON API.
2. File upload or documented file import command.

The app must include a way to generate at least 50,000 events and 1,000 incidents locally.

## Export

The app must support export of filtered incidents to CSV or JSON.

## Probable root cause panel

Each incident detail view must include a probable root cause section.

Minimum acceptable implementation: show the earliest high-severity event in the incident, preferring `critical`, then `error`, then lower severities.
