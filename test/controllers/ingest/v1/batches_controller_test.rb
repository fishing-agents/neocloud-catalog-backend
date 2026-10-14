# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
require "test_helper"

class Ingest::V1::BatchesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @install = make_install
    @token = @install.token
    @reporter = SecureRandom.uuid
  end

  def post_batch(records, token: @token, headers: {}, body: nil)
    post ingest_v1_batches_path,
      params: body || {records: records}.to_json,
      headers: {"Authorization" => "Bearer #{token}", "Content-Type" => "application/json"}.merge(headers)
  end

  test "a valid batch is stored and paced" do
    post_batch([run_record(@reporter), run_record(@reporter)])

    assert_response :accepted
    body = response.parsed_body
    assert_equal 2, body["accepted"]
    assert_equal "pending", body["status"]
    assert body["next_report_after"].present?
    assert_equal 1.0, body["sample_rate"]
    assert_equal 2, @install.run_records.count
    assert_equal @reporter, @install.reload.reporter_uuid
  end

  test "one invalid record rejects the whole batch" do
    bad = run_record(@reporter).merge("hostname" => "gpu-node-1")
    post_batch([run_record(@reporter), bad])

    assert_response :unprocessable_content
    assert_equal 1, response.parsed_body["details"].first["index"]
    assert_equal 0, RunRecord.count
    assert_equal 0, Submission.count
  end

  test "a resent batch stores nothing new" do
    records = [run_record(@reporter), run_record(@reporter)]
    post_batch(records)
    first = response.parsed_body["submission_id"]

    post_batch(records)

    assert_response :accepted
    assert_equal [0, 2, first], response.parsed_body.values_at("accepted", "duplicates", "submission_id")
    assert_equal 2, RunRecord.count
    assert_equal 1, Submission.count
  end

  test "a record id stored for another install is refused" do
    other = make_install
    record = run_record(SecureRandom.uuid)
    Ingest::Batch.new(other, [record]).call

    post_batch([record.merge("install_id" => @reporter)])

    assert_response :unprocessable_content
    assert_equal 1, RunRecord.count
  end

  test "a reporter cannot switch install_id after binding" do
    post_batch([run_record(@reporter)])
    post_batch([run_record(SecureRandom.uuid)])

    assert_response :unprocessable_content
  end

  test "a bad token is unauthorized" do
    post_batch([run_record(@reporter)], token: "ncb_wrong")
    assert_response :unauthorized
  end

  test "a suspended install is forbidden" do
    @install.suspend!
    post_batch([run_record(@reporter)])
    assert_response :forbidden
  end

  test "paused ingest answers 429 with Retry-After" do
    settings = Rails.application.config.x.ingest
    settings.paused = true
    post_batch([run_record(@reporter)])

    assert_response :too_many_requests
    assert_equal settings.retry_after.to_s, response.headers["Retry-After"]
    assert_equal 0, RunRecord.count
  ensure
    settings.paused = false
  end

  test "gzip bodies are accepted" do
    gz = ActiveSupport::Gzip.compress({records: [run_record(@reporter)]}.to_json)
    post_batch(nil, body: gz, headers: {"Content-Encoding" => "gzip"})

    assert_response :accepted
    assert_equal 1, RunRecord.count
  end

  test "bodies over the limit are refused" do
    post_batch(nil, body: " " * (Ingest::V1::BatchesController::MAX_BYTES + 1))
    assert_response :content_too_large
  end

  test "ingest is throttled per token on every path spelling" do
    previous = Rack::Attack.cache.store
    Rack::Attack.cache.store = ActiveSupport::Cache::MemoryStore.new
    60.times { post_batch([], token: "ncb_flood") }
    post "/ingest/v1/batches/", params: "{}", headers: {"Authorization" => "Bearer ncb_flood", "Content-Type" => "application/json"}
    assert_response :too_many_requests
    assert response.headers["Retry-After"].present?
  ensure
    Rack::Attack.cache.store = previous
  end

  test "an oversized Content-Length is refused before authentication" do
    post ingest_v1_batches_path, params: " " * (IngestBodyGuard::MAX_BYTES + 1), headers: {"Content-Type" => "application/json"}
    assert_response :content_too_large
  end

  test "the batch body is never parsed into params" do
    post_batch([run_record(@reporter)])
    assert_response :accepted
    refute_includes controller.request.request_parameters.to_s, @reporter
  end
end
