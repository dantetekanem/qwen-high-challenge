# This file is auto-generated from the current state of the database.
ActiveRecord::Schema[8.1].define(version: 2026_01_01_000005) do
  create_table "ar_internal_metadata", force: :cascade do |t|
    t.string "key", null: false
    t.string "value"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "events", force: :cascade do |t|
    t.string "fingerprint", null: false
    t.string "source", null: false
    t.string "severity", null: false
    t.string "environment", null: false
    t.text "message", null: false
    t.json "metadata", default: {}
    t.datetime "timestamp", null: false
    t.datetime "ingested_at", default: -> { "CURRENT_TIMESTAMP" }
    t.integer "severity_priority", default: 0
    t.bigint "incident_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["environment"], name: "index_events_on_environment"
    t.index ["fingerprint"], name: "index_events_on_fingerprint"
    t.index ["incident_id"], name: "index_events_on_incident_id"
    t.index ["severity"], name: "index_events_on_severity"
    t.index ["source"], name: "index_events_on_source"
    t.index ["timestamp"], name: "index_events_on_timestamp"
  end

  create_table "incidents", force: :cascade do |t|
    t.string "incident_key", null: false
    t.string "fingerprint"
    t.string "source"
    t.string "environment"
    t.string "severity", null: false
    t.integer "severity_priority", default: 0
    t.string "status", default: "open", null: false
    t.datetime "first_seen"
    t.datetime "last_seen"
    t.integer "event_count", default: 0
    t.bigint "assigned_to_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["incident_key"], name: "index_incidents_on_incident_key", unique: true
    t.index ["status"], name: "index_incidents_on_status"
    t.index ["severity_priority"], name: "index_incidents_on_severity_priority"
    t.index ["assigned_to_id"], name: "index_incidents_on_assigned_to_id"
    t.index ["last_seen"], name: "index_incidents_on_last_seen"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", null: false
    t.string "password_digest", null: false
    t.string "name"
    t.string "role", default: "responder"
    t.string "api_key"
    t.string "remember_token"
    t.datetime "remember_created_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["api_key"], name: "index_users_on_api_key", unique: true
  end

  create_table "comments", force: :cascade do |t|
    t.bigint "incident_id"
    t.bigint "user_id"
    t.text "content", null: false
    t.datetime "created_at"
    t.datetime "updated_at"
    t.index ["incident_id"], name: "index_comments_on_incident_id"
    t.index ["user_id"], name: "index_comments_on_user_id"
    t.index ["created_at"], name: "index_comments_on_created_at"
  end

  create_table "suppression_rules", force: :cascade do |t|
    t.string "name", null: false
    t.boolean "enabled", default: true
    t.json "source_match", default: "[]"
    t.json "severity_match", default: "[]"
    t.json "environment_match", default: "[]"
    t.string "starts_at", null: false
    t.string "ends_at", null: false
    t.string "message_contains"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["enabled"], name: "index_suppression_rules_on_enabled"
    t.index ["name"], name: "index_suppression_rules_on_name", unique: true
  end

  add_foreign_key "events", "incidents"
  add_foreign_key "incidents", "users", column: "assigned_to_id"
  add_foreign_key "comments", "users"
end
