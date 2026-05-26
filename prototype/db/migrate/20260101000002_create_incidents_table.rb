class CreateIncidentsTable < ActiveRecord::Migration[8.0]
  def change
    create_table :incidents do |t|
      t.string :incident_key, null: false
      t.string :fingerprint
      t.string :source
      t.string :environment
      t.string :severity, null: false
      t.integer :severity_priority, default: 0
      t.string :status, default: 'open', null: false
      t.datetime :first_seen
      t.datetime :last_seen
      t.integer :event_count, default: 0
      t.references :assigned_to, null: true, foreign_key: { to_table: :users }

      t.timestamps
    end

    add_index :incidents, :incident_key, unique: true
    add_index :incidents, :status
    add_index :incidents, :severity_priority
    add_index :incidents, :last_seen
  end
end
