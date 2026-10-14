# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
# Builds valid run-record/v1 documents and installs in a given review state.
module RunRecords
  def run_record(reporter, overrides = {})
    {
      "schema" => "run-record/v1",
      "record_id" => SecureRandom.uuid,
      "install_id" => reporter,
      "platform" => "gpustack",
      "observed_from" => 2.hours.ago.utc.iso8601,
      "observed_to" => 1.hour.ago.utc.iso8601,
      "model" => {"source" => "huggingface", "repo" => "meta-llama/Llama-3.1-8B-Instruct", "quantization" => "bf16",
                  "catalog" => {"slug" => "llama-3.1-8b", "version" => "20261009T000000Z"}},
      "config" => {"backend" => "vllm", "backend_version" => "0.31.0", "tensor_parallel" => 1, "max_context" => 8192,
                   "gpu_model" => "H100", "gpu_count" => 1, "gpu_memory_gb" => 80, "nodes" => 1},
      "outcome" => {"status" => "ran", "output_tokens_per_sec" => 1000.0, "total_tokens_per_sec" => 3000.0,
                    "ttft_p50_ms" => 100.0, "ttft_p95_ms" => 200.0, "itl_p50_ms" => 10.0, "itl_p95_ms" => 20.0},
      "workload" => {"source" => "benchmark-standard", "input_tokens" => 512, "output_tokens" => 128, "concurrency" => 4}
    }.deep_merge(overrides)
  end

  def make_install(status: "approved", trusted: false)
    create(:install, status: status, trusted: trusted)
  end

  # Ingests records for install and marks the batch approved, as a moderator would.
  def approved_batch(install, records)
    result = Ingest::Batch.new(install, records).call
    result.submission.update!(status: "approved")
    result.submission
  end
end

ActiveSupport.on_load(:active_support_test_case) { include RunRecords }
