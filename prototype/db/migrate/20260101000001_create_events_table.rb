class CreateEventsTable < ActiveRecord::Migration[8.0]
  def change
    create_table :events do |t|
      t.string :fingerprint, null: false
      t.string :source, null: false
      t.string :severity, null: false
      t.string :environment, null: false
      t.text :message, null: false
      t.json :metadata, default: {}
      t.datetime :timestamp, null: false
      t.datetime :ingested_at, default: -> { 'CURRENT_TIMESTAMP' }
      t.integer :severity_priority, default: 0
      t.references :incident, null: true, foreign_key: true

      t.timestamps
    end

    add_index :events, :fingerprint
    add_index :events, :source
    add_index :events, :environment
    add_index :events, :timestamp
    add_index :events, :severity
  end
end
