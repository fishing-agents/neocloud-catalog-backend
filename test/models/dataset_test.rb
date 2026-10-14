# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
require "test_helper"

class DatasetTest < ActiveSupport::TestCase
  def contribute(count, output: 1000.0, records: 1, install: make_install)
    reporter = SecureRandom.uuid
    Array.new(count) do
      approved_batch(install, Array.new(records) { run_record(reporter, "outcome" => {"output_tokens_per_sec" => output}) })
      install
    end
  end

  def published_buckets
    Dataset.publish!.payload["buckets"]
  end

  test "a bucket seen from k-1 installs is suppressed" do
    (Dataset::K - 1).times { contribute(1) }
    assert_empty published_buckets
  end

  test "a bucket seen from k installs is published without identifying data" do
    Dataset::K.times { contribute(1) }
    bucket = published_buckets.sole

    assert_equal Dataset::K, bucket["installs"]
    assert_equal 1000.0, bucket.dig("metrics", "output_tokens_per_sec", "p50")
    assert_equal "llama-3.1-8b", bucket["model"]
    refute bucket.key?("install_id")
    refute_includes Dataset.latest.payload.to_json, "gpustack"
  end

  test "an install sending ten times the records does not move the median" do
    (Dataset::K - 1).times { contribute(1, output: 1000.0) }
    contribute(1, output: 5000.0, records: 10 * Dataset::K)

    assert_equal 1000.0, published_buckets.sole.dig("metrics", "output_tokens_per_sec", "p50")
  end

  test "pending installs and unapproved batches never reach the dataset" do
    (Dataset::K - 1).times { contribute(1) }
    contribute(1, install: make_install(status: "pending"))
    Ingest::Batch.new(make_install, [run_record(SecureRandom.uuid)]).call

    assert_empty published_buckets
  end

  test "a suspended install leaves the next dataset" do
    installs = Array.new(Dataset::K) { contribute(1).first }
    assert_equal 1, published_buckets.size

    installs.first.suspend!
    assert_empty published_buckets
  end

  test "identical content is not republished" do
    Dataset::K.times { contribute(1) }
    first = Dataset.publish!
    assert_equal first, Dataset.publish!
    assert_equal 1, Dataset.count
  end

  test "content returning to an earlier version is published as a new version" do
    installs = Array.new(Dataset::K) { contribute(1).first }
    first = Dataset.publish!
    installs.first.suspend!
    assert_empty Dataset.publish!.payload["buckets"]

    installs.first.approve!
    again = Dataset.publish!

    assert_equal first.sha256, again.sha256
    refute_equal first.version, again.version
    assert_equal again, Dataset.latest
  end

  test "rejected batches survive the purge" do
    install = make_install
    submission = Ingest::Batch.new(install, [run_record(SecureRandom.uuid)]).call.submission
    submission.reject!(create(:onboarded_user), note: "poisoned")
    RunRecord.delete_all
    submission.update_columns(created_at: 100.days.ago)

    PurgeExpiredRecordsJob.perform_now

    assert Submission.exists?(submission.id)
  end

  test "records older than the window are purged" do
    install = make_install
    reporter = SecureRandom.uuid
    old = run_record(reporter)
    approved_batch(install, [old])
    approved_batch(install, [run_record(reporter)])
    RunRecord.where(record_id: old["record_id"]).update_all(observed_to: 100.days.ago)
    Submission.where(id: RunRecord.find_by(record_id: old["record_id"]).submission_id).update_all(created_at: 100.days.ago)

    PurgeExpiredRecordsJob.perform_now

    assert_equal 1, RunRecord.count
    assert_equal 1, Submission.count
  end
end
