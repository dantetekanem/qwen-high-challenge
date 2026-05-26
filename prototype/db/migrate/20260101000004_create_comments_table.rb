class CreateCommentsTable < ActiveRecord::Migration[8.0]
  def change
    create_table :comments do |t|
      t.references :incident, null: true, foreign_key: true
      t.references :user, null: true, foreign_key: true
      t.text :content, null: false
      t.datetime :created_at

      t.timestamps
    end

    add_index :comments, :created_at
  end
end
