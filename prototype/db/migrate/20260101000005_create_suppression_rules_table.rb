class CreateSuppressionRulesTable < ActiveRecord::Migration[8.0]
  def change
    create_table :suppression_rules do |t|
      t.string :name, null: false
      t.boolean :enabled, default: true
      t.json :source_match, default: "[]"
      t.json :severity_match, default: "[]"
      t.json :environment_match, default: "[]"
      t.string :starts_at, null: false
      t.string :ends_at, null: false
      t.string :message_contains

      t.timestamps
    end

    add_index :suppression_rules, :enabled
    add_index :suppression_rules, :name, unique: true
  end
end
