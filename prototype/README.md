# OpsLens - Local First Incident Response Console

## Quick Start

```bash
# From prototype/ directory:

# Setup
ruby script/seed.rb
./bin/rails db:migrate
./bin/rails db:seed

# Run the app
./bin/rails server
# -> http://localhost:3000

# Run tests  
./bin/rails test

# Generate data (50k events, 1k incidents)
python3 - << 'PYEOF'
import sqlite3, json, random, sys
from datetime import datetime, timedelta
from collections import defaultdict

db_path = 'db/development.sqlite3'
conn = sqlite3.connect(db_path)
c = conn.cursor()

# Clear existing data
for t in ['events', 'incidents', 'comments']:
    c.execute(f'DELETE FROM {t}')
conn.commit()

sources = ['billing-api', 'checkout-web', 'inventory-worker', 'search-api', 'auth-service',
           'notification-worker', 'payment-gateway', 'user-service', 'cache-redis',
           'elasticsearch-master', 'kubernetes-node', 'load-balancer']
environments = ['production', 'staging', 'development']
severities = ['warning', 'error', 'critical']
sev_prio = {'warning': 2, 'error': 3, 'critical': 4}

messages_map = {
    'billing-api': ['Payment processing errors', 'Refund batch failures', 'Gateway timeout'],
    'checkout-web': ['Cart state corruption', 'Session timeout spike'],
    'inventory-worker': ['Stock sync lag', 'Warehouse unreachable'],
    'search-api': ['Search latency above threshold', 'Index corruption'],
    'auth-service': ['OAuth callback failures', 'Token validation timeouts'],
    'notification-worker': ['Email queue backlog', 'SMS delivery timeout'],
    'payment-gateway': ['Authorization declining', 'Settlement delayed'],
    'user-service': ['Profile update failures', 'Email verification timeout'],
    'cache-redis': ['Redis connection refused', 'Memory usage threshold'],
    'elasticsearch-master': ['Cluster health yellow', 'Indexing throughput degraded'],
    'kubernetes-node': ['Pod restart loop', 'Resource quota exceeded'],
    'load-balancer': ['Backend pool unhealthy', 'Connection rate limit hit'],
}

target_incidents = 1000
target_events = 50000
base_time = datetime.now() - timedelta(days=7)

# Create incidents
incidents = []
for i in range(1, target_incidents + 1):
    source = sources[i % len(sources)]
    env = environments[i % len(environments)]
    sev = severities[i % len(severities)]
    fp = f"{source}-fp-{i}"
    key = f"{source}-inc-{i}"
    fs = base_time + timedelta(hours=i)
    incidents.append((fp, key, source, env, sev, sev_prio[sev], 'open', fs.isoformat(), fs.isoformat(), 0, None, fs.isoformat(), fs.isoformat()))

c.executemany("""INSERT INTO incidents (fingerprint, incident_key, source, environment, severity, severity_priority, status, first_seen, last_seen, event_count, assigned_to_id, created_at, updated_at)
VALUES (?,?,?,?,?,?,?,?,?, ?,?,?)""", incidents)
conn.commit()

# Create events
print(f"Creating {target_events} events..." )
events_per_incident = target_events // target_incidents
events_data = []

for i in range(1, target_incidents + 1):
    src = incidents[i-1][2]
    env = incidents[i-1][3]
    fp = incidents[i-1][0]
    msgs = messages_map.get(src, ['Event message'])
    istart = base_time + timedelta(hours=i)
    
    for j in range(events_per_incident + random.randint(-3, 10)):
        sidx = random.choices([0, 1, 2], weights=[40, 35, 25])[0]
        sev = severities[sidx]
        et = istart + timedelta(seconds=j * (3600.0 / max(events_per_incident, 1)))
        msg = msgs[j % len(msgs)]
        rid = f"evt-{(i * 100 + j):06d}"
        host = f"{src}-{(i % 5) + 1}"
        region = ['us-east-1', 'us-west-2', 'us-central-1'][i % 3]
        
        events_data.append((i * 100000 + j, fp, src, sev, env, msg,
            json.dumps({"region": region, "host": host, "request_id": rid}),
            et.isoformat(), et.isoformat(), sev_prio[sev], i, et.isoformat(), et.isoformat()))

# Insert in batches
for k in range(0, len(events_data), 500):
    batch = events_data[k:min(k+500, len(events_data))]
    c.executemany("""INSERT INTO events (id, fingerprint, source, severity, environment, message, metadata, timestamp, ingested_at, severity_priority, incident_id, created_at, updated_at)
    VALUES (?,?,?,?,?,?,?,?,?, ?,?,?)""", batch)
    conn.commit()

c.execute(f"UPDATE incidents SET event_count = (SELECT COUNT(*) FROM events WHERE events.incident_id = incidents.id)")
c.execute(f"UPDATE incidents SET last_seen = (SELECT MAX(e.timestamp) FROM events e WHERE e.incident_id = incidents.id)")
conn.commit()

ec = c.execute('SELECT COUNT(*) FROM events').fetchone()[0]
ic = c.execute('SELECT COUNT(*) FROM incidents').fetchone()[0]
c.execute("SELECT MAX(event_count) FROM incidents")
max_ev = c.fetchone()[0]
c.execute("SELECT MIN(event_count) FROM incidents")
min_ev = c.fetchone()[0]

print(f"Generated {ec} events in {ic} incidents")
print(f"Events per incident: {min_ev}-{max_ev} avg ~{(ec//ic if ic>0 else 0)}")

PYEOF

```

## Default Users

| Email | Password | Role |
|-------|----------|----|
| admin@ops.local | Admin123! | admin |
| responder@ops.local | Responder123! | responder |

## Commands Reference

### Setup
```bash
cd prototype
ruby script/seed.rb
./bin/rails db:migrate
./bin/rails db:seed
```

### Run
```bash
./bin/rails server
# http://localhost:3000
```

### Test
```bash
./bin/rails test
./bin/rails test test/integration/
./bin/rails test test/models/
```

### Data Generation (50k events, 1k incidents)
```bash
python3 script/generate.py 50000 1000
# Or use the inline command in README's Quick Start section
```

## API Endpoints

All API endpoints require an `X-API-Key` header (use a user's api_key column value).

### Events
```bash
# Single event ingestion
curl -X POST http://localhost:3000/api/v1/events \
  -H "Content-Type: application/json" \
  -H "X-API-Key: YOUR_API_KEY" \
  -d '{
    "timestamp": "2026-05-26T10:00:00Z",
    "source": "billing-api", 
    "severity": "error",
    "environment": "production",
    "message": "Payment failure above threshold",
    "fingerprint": "payment-fail-001",
    "metadata": {"region": "us-east-1"}
  }'

# Batch ingestion
curl -X POST http://localhost:3000/api/v1/events/batch \
  -H "Content-Type: application/json" \
  -H "X-API-Key: YOUR_API_KEY" \
  -d '[
    {"timestamp":"2026-05-26T10:00:00Z","source":"api","severity":"error","environment":"production","message":"evt1","fingerprint":"fp1"},
    {"timestamp":"2026-05-26T10:01:00Z","source":"api","severity":"critical","environment":"production","message":"evt2","fingerprint":"fp1"}
  ]'
```

### Incidents
```bash
# List incidents
curl http://localhost:3000/api/v1/incidents \
  -H "X-API-Key: YOUR_API_KEY" \
  -H "Content-Type: application/json" \
  -d 'status=open&severity=critical&environment=production'

# Incident detail
curl http://localhost:3000/api/v1/incidents/1 \
  -H "X-API-Key: YOUR_API_KEY"

# Change status
curl -X PATCH http://localhost:3000/api/v1/incidents/1/status \
  -H "Content-Type: application/json" \
  -H "X-API-Key: YOUR_API_KEY" \
  -d '{"status":"acknowledged"}'

# Add comment
curl -X POST http://localhost:3000/api/v1/incidents/1/comments \
  -H "Content-Type: application/json" \
  -H "X-API-Key: YOUR_API_KEY" \
  -d '{"comment":{"content":"Investigating now"}}'
```

### Suppression Rules (Admin only)
```bash
# Create rule
curl -X POST http://localhost:3000/api/v1/suppression_rules \
  -H "Content-Type: application/json" \
  -H "X-API-Key: ADMIN_API_KEY" \
  -d '{
    "name": "billing-staging-noise",
    "enabled": true,
    "source_match": ["billing-api"],
    "severity_match": ["warning"],
    "environment_match": ["staging"], 
    "starts_at": "00:00",
    "ends_at": "06:00",
    "message_contains": "Known noisy"
  }'

# Toggle rule
curl -X POST http://localhost:3000/suppression_rules/1/toggle \
  -b 'session_cookies...'
```

### Export
```bash
curl http://localhost:3000/incidents/export?format=csv -b 'session_cookies'
curl http://localhost:3000/incidents/export?format=json -b 'session_cookies'
```

## Web Interface

| Path | Description |
|------|-------------|
| `/` or `/dashboard` | Main incident dashboard |
| `/incidents` | Incident list with filters |
| `/incidents/:id` | Incident detail, timeline, actions |
| `/suppression_rules` | Create/manage suppression rules (admin) |
| `/users` | Manage users (admin) |
| `/events/import` | File upload for batch import |
| `/login` | Login page |
| `/register` | Register new account |

## Architecture

See `NOTES.md` for full documentation including:
- Stack choice (Rails 8.1.3, SQLite3, ActionCable, Devise)
- Data model (Event, Incident, Comment, User, SuppressionRule)
- Incident grouping algorithm (fingerprint+source+environment, 60min window)
- Suppression rule matching
- Live updates via ActionCable WebSocket
- Performance considerations (indexes, pagination, bulk operations)
- Known gaps and tradeoffs
