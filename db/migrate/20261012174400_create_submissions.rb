# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
class CreateSubmissions < ActiveRecord::Migration[8.1]
  def change
    create_table :submissions do |t|
      t.references :team, null: false, foreign_key: true
      t.references :install, null: false, foreign_key: true
      t.string :status, null: false, default: "pending"
      t.jsonb :flags, null: false, default: []
      t.integer :records_count, null: false, default: 0
      t.integer :duplicates_count, null: false, default: 0
      t.references :reviewed_by, foreign_key: {to_table: :users}
      t.datetime :reviewed_at
      t.text :review_note

      t.timestamps
    end
    add_index :submissions, [:status, :created_at]
    add_check_constraint :submissions, "status IN ('pending', 'approved', 'rejected')", name: "submissions_status"
  end
end
