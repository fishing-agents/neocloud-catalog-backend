# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
class CreateRunRecords < ActiveRecord::Migration[8.1]
  def change
    create_table :run_records do |t|
      t.references :submission, null: false, foreign_key: true
      t.references :install, null: false, foreign_key: true
      t.uuid :record_id, null: false, index: {unique: true}
      t.datetime :observed_from, null: false
      t.datetime :observed_to, null: false
      t.string :bucket_key, null: false
      t.jsonb :bucket, null: false
      t.string :status, null: false
      t.string :failure
      t.float :output_tokens_per_sec
      t.float :total_tokens_per_sec
      t.float :ttft_p50_ms
      t.float :itl_p50_ms
      t.jsonb :payload, null: false

      t.timestamps
    end
    add_index :run_records, [:bucket_key, :observed_to]
    add_index :run_records, :observed_to
  end
end
