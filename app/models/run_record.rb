# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
class RunRecord < ApplicationRecord
  METRICS = %w[output_tokens_per_sec total_tokens_per_sec ttft_p50_ms itl_p50_ms].freeze

  belongs_to :submission
  belongs_to :install

  # The comparable configuration a record belongs to. Only these fields are ever
  # published; benchmark levels also carry their fixed token pair.
  def self.bucket_for(record)
    model, config, workload = record.values_at("model", "config", "workload")
    bucket = {
      "model" => model.dig("catalog", "slug") || model["repo"],
      "quantization" => model["quantization"],
      "backend" => config["backend"],
      "backend_version" => config["backend_version"],
      "gpu_model" => config["gpu_model"],
      "gpu_count" => config["gpu_count"],
      "nodes" => config["nodes"],
      "context_bucket" => 2**Math.log2(config["max_context"]).ceil,
      "workload" => workload["source"],
      "concurrency" => workload["concurrency"]
    }
    bucket["tokens"] = "#{workload["input_tokens"]}/#{workload["output_tokens"]}" unless workload["source"] == "live"
    bucket
  end

  def self.bucket_key(bucket)
    OpenSSL::Digest::SHA256.hexdigest(JSON.generate(bucket.sort.to_h))[0, 32]
  end

  def self.attributes_for(record)
    bucket = bucket_for(record)
    outcome = record["outcome"]
    {
      record_id: record["record_id"],
      observed_from: record["observed_from"],
      observed_to: record["observed_to"],
      bucket: bucket,
      bucket_key: bucket_key(bucket),
      status: outcome["status"],
      failure: outcome["failure"],
      payload: record
    }.merge(METRICS.to_h { |m| [m.to_sym, outcome[m]] })
  end
end
