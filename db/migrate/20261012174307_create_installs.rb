# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
class CreateInstalls < ActiveRecord::Migration[8.1]
  def change
    create_table :installs do |t|
      t.references :team, null: false, foreign_key: true
      t.string :name, null: false
      t.string :status, null: false, default: "pending"
      t.boolean :trusted, null: false, default: false
      t.uuid :reporter_uuid, index: {unique: true}
      t.string :token_digest, null: false, index: {unique: true}
      t.datetime :last_submission_at

      t.timestamps
    end
    add_check_constraint :installs, "status IN ('pending', 'approved', 'suspended')", name: "installs_status"
  end
end
