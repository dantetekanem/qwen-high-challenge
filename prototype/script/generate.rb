#!/usr/bin/env ruby
# script/generate.rb
# Usage: ruby script/generate.rb [count] [incidents]
# Generates count events and incidents
# Default: 50000 events, 1000 incidents

require 'json'

count = (ARGV[0] || 50_000).to_i
target_incidents = (ARGV[1] || 1_000).to_i

puts "Generating #{count} events and #{target_incidents} incidents..."

source_list = %w[billing-api checkout-web inventory-worker search-api auth-service
                  notification-worker payment-gateway user-service cache-redis
                  elasticsearch-master kubernetes-node load-balancer]
environments = %w[production staging development]
severities = %w[warning error critical]
sev_priority = { warning: 2, error: 3, critical: 4 }

source_messages = {
  'billing-api' => ['Payment processing errors', 'Refund batch failures', 'Payment gateway timeout'],
  'checkout-web' => ['Cart state corruption', 'Session timeout spike', 'Cart item sync failed'],
  'inventory-worker' => ['Stock sync lag', 'Warehouse API unreachable', 'Inventory rebalance error'],
  'search-api' => ['Search latency p95 above threshold', 'Index corruption', 'Shard allocation failed'],
  'auth-service' => ['Auth failures detected', 'OAuth callback failures', 'Token validation timeout'],
  'notification-worker' => ['Email queue backlog', 'SMS delivery timeout', 'Push notification fail rate high'],
  'payment-gateway' => ['Authorization declining', 'Settlement batch delayed', 'Fraud detection alert'],
  'user-service' => ['Profile update failures', 'Email verification timeout', 'Account lockout rate'],
  'cache-redis' => ['Redis connection refused', 'Cache eviction rate high', 'Memory usage threshold'],
  'elasticsearch-master' => ['Cluster health yellow', 'Indexing throughput degraded', 'Master election'],
  'kubernetes-node' => ['Pod restart loop', 'Resource quota exceeded', 'Node pressure detected'],
  'load-balancer' => ['Backend pool unhealthy', 'Connection rate limit hit', 'SSL expiring']
}

conn = ActiveRecord::Base.connection
base_time = Time.current - 7.days

puts "Cleaning existing data..."
conn.execute('DELETE FROM events')
conn.execute('DELETE FROM incidents')
conn.execute('DELETE FROM comments')

puts "Creating #{target_incidents} incidents..."
incidents_sql = []
incident_fps = []

target_incidents.times do |i|
  source = source_list[i % source_list.size]
  env = environments[i % environments.size]
  sev = severities[i % 3]
  sp = sev_priority[sev.to_sym]
  key = "#{source}-inc-#{i}"
  fp = "#{source}-fp-#{i}"
  first_seen = base_time + (i * 1.hour)
  incidents_sql << "(#{conn.quote(key)}, #{conn.quote(fp)}, #{conn.quote(source)}, #{conn.quote(env)}, #{conn.quote(sev)}, #{sp}, 'open', '#{first_seen.iso8601}', '#{first_seen.iso8601}', 0, '#{Time.current.iso8601}', '#{Time.current.iso8601}')"
  incident_fps << [fp, source, env]
end

conn.execute("INSERT INTO incidents (incident_key, fingerprint, source, environment, severity, severity_priority, status, first_seen, last_seen, event_count, created_at, updated_at) VALUES #{incidents_sql.join(',')};")

puts "Creating #{count} events..."
events_sql = []
target_incidents.times do |idx|
  fp, source, env = incident_fps[idx]
  msgs = source_messages[source] || ['Event message']
  num_events = count / target_incidents + (rand(5) - 2)
  
  incident_start = base_time + (idx * 1.hour)
  (num_events < 0 ? 0 : num_events).times do |j|
    event_time = incident_start + (j.to_f / [num_events, 1].max * 60.minutes)
    sev_idx = rand < 0.4 ? 2 : (rand < 0.7 ? 1 : 0)
    severity = severities[sev_idx]
    sp = sev_priority[severity.to_sym]
    msg = msgs[j % msgs.size]
    rid = "evt-#{(idx * 100 + j).to_s.rjust(6, '0')}"
    host = "#{source}-#{(idx % 5) + 1}"
    time_str = (event_time).iso8601
    inc_id = idx + 1
    events_sql << "(#{conn.quote(fp)}, #{conn.quote(source)}, #{conn.quote(severity)}, #{conn.quote(env)}, #{conn.quote(msg)}, #{conn.quote(JSON.generate(region: 'us-e1', host: host, request_id: rid))}, #{time_str}, #{time_str}, #{sp}, #{inc_id}, #{time_str}, #{time_str})"
  end
end

batch_size = 5000
events_sql.each_slice(batch_size) do |batch|
  conn.execute("INSERT INTO events (fingerprint, source, severity, environment, message, metadata, timestamp, ingested_at, severity_priority, incident_id, created_at, updated_at) VALUES #{batch.join(',')};")
end

conn.execute("UPDATE incidents SET event_count = (SELECT COUNT(*) FROM events WHERE events.incident_id = incidents.id)")

puts "Done! Generated #{count} events and #{target_incidents} incidents"
