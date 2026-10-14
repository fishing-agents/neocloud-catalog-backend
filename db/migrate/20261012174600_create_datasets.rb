# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
class CreateDatasets < ActiveRecord::Migration[8.1]
  def change
    create_table :datasets do |t|
      t.string :version, null: false, index: {unique: true}
      t.string :sha256, null: false, index: true
      t.integer :buckets_count, null: false
      t.integer :installs_count, null: false
      t.jsonb :payload, null: false

      t.timestamps
    end
  end
end
