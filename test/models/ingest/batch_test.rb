# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
require "test_helper"

class Ingest::BatchTest < ActiveSupport::TestCase
  test "an untrusted install's batch waits for review" do
    submission = Ingest::Batch.new(make_install, [run_record(SecureRandom.uuid)]).call.submission
    assert_equal "pending", submission.status
  end

  test "three approved batches earn trust and the fourth is approved automatically" do
    install = make_install
    reporter = SecureRandom.uuid
    moderator = create(:onboarded_user)
    3.times do
      Ingest::Batch.new(install, [run_record(reporter)]).call.submission.approve!(moderator)
    end
    assert install.reload.trusted?

    assert_equal "approved", Ingest::Batch.new(install, [run_record(reporter)]).call.submission.status
  end

  test "a rejected batch withdraws trust" do
    install = make_install(trusted: true)
    reporter = SecureRandom.uuid
    submission = Ingest::Batch.new(install, [run_record(reporter)]).call.submission
    submission.reject!(create(:onboarded_user), note: "implausible")

    refute install.reload.trusted?
    assert_equal "pending", Ingest::Batch.new(install, [run_record(reporter)]).call.submission.status
  end

  test "a pending install never auto-approves even when trusted" do
    install = make_install(status: "pending", trusted: true)
    assert_equal "pending", Ingest::Batch.new(install, [run_record(SecureRandom.uuid)]).call.submission.status
  end

  test "a flagged batch from a trusted install waits for review" do
    install = make_install(trusted: true)
    reporter = SecureRandom.uuid
    records = Array.new(3) { run_record(reporter).merge("outcome" => {"status" => "failed", "failure" => "oom"}) }

    submission = Ingest::Batch.new(install, records).call.submission
    assert_includes submission.flags, "failure_share"
    assert_equal "pending", submission.status
  end

  test "a value far from the published median is flagged" do
    reporters = Array.new(Dataset::K) { [make_install, SecureRandom.uuid] }
    reporters.each { |install, reporter| approved_batch(install, [run_record(reporter)]) }
    Dataset.publish!

    install = make_install(trusted: true)
    outlier = run_record(SecureRandom.uuid, "outcome" => {"output_tokens_per_sec" => 50_000.0})
    submission = Ingest::Batch.new(install, [outlier]).call.submission

    assert_includes submission.flags, "outlier:output_tokens_per_sec"
    assert_equal "pending", submission.status
  end

  test "records outside the time rules are refused" do
    install = make_install
    future = run_record(SecureRandom.uuid, "observed_from" => 1.hour.from_now.iso8601, "observed_to" => 2.hours.from_now.iso8601)
    error = assert_raises(Ingest::Batch::Invalid) { Ingest::Batch.new(install, [future]).call }
    assert_match "future", error.errors.first[:errors].join

    stale = run_record(SecureRandom.uuid, "observed_from" => 100.days.ago.iso8601, "observed_to" => (100.days.ago + 1.hour).iso8601)
    error = assert_raises(Ingest::Batch::Invalid) { Ingest::Batch.new(install, [stale]).call }
    assert_match "window", error.errors.first[:errors].join
  end
end
