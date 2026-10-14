# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
class Dataset < ApplicationRecord
  SCHEMA = "observed-performance/v1"
  LICENCE = "CC-BY-4.0"
  # A bucket is published only with at least K distinct approved installs.
  K = 5
  WINDOW = 90.days

  scope :ordered, -> { order(version: :desc) }

  def self.latest
    ordered.first
  end

  # Builds the dataset from approved data; returns the latest dataset unchanged when
  # the content is identical.
  def self.publish!(now: Time.current)
    body = build(now)
    sha = OpenSSL::Digest::SHA256.hexdigest(JSON.generate(body))
    current = latest
    return current if current&.sha256 == sha

    version = now.utc.strftime("%Y%m%dT%H%M%S%LZ")
    create!(
      version: version,
      sha256: sha,
      buckets_count: body["buckets"].size,
      installs_count: body["installs"],
      payload: {"version" => version, "sha256" => sha}.merge(body)
    )
  end

  def self.build(now)
    rows = RunRecord
      .joins(:submission, :install)
      .where(submissions: {status: "approved"}, installs: {status: "approved"})
      .where(observed_to: (now - WINDOW)..)
      .pluck(:bucket_key, :bucket, :install_id, :status, :failure, *RunRecord::METRICS)

    buckets = rows.group_by(&:first).filter_map do |key, bucket_rows|
      by_install = bucket_rows.group_by { |row| row[2] }
      next if by_install.size < K
      bucket_entry(key, bucket_rows.first[1], by_install)
    end.sort_by { |b| b["key"] }

    {
      "schema" => SCHEMA,
      "licence" => LICENCE,
      "k" => K,
      "window_days" => WINDOW.in_days.to_i,
      "installs" => rows.map { |row| row[2] }.uniq.size,
      "buckets" => buckets
    }
  end

  # Each install is reduced to its own median first, so one install cannot move a
  # published value by sending more records.
  def self.bucket_entry(key, bucket, by_install)
    metrics = RunRecord::METRICS.each_with_index.filter_map do |metric, i|
      per_install = by_install.values.filter_map { |rs| median(rs.filter_map { |r| r[5 + i] if r[3] == "ran" }) }
      next if per_install.size < K
      [metric, {"p25" => percentile(per_install, 0.25), "p50" => percentile(per_install, 0.5), "p75" => percentile(per_install, 0.75)}]
    end.to_h

    failure_classes = by_install.values.flatten(1).filter_map { |r| r[4] }.uniq.sort
    failure_share = failure_classes.to_h do |failure|
      shares = by_install.values.map { |rs| rs.count { |r| r[4] == failure }.fdiv(rs.size) }
      [failure, percentile(shares, 0.5).round(4)]
    end

    bucket.merge(
      "key" => key,
      "installs" => by_install.size,
      "records" => by_install.values.sum(&:size),
      "metrics" => metrics,
      "failure_share" => failure_share
    )
  end

  def self.median(values)
    values.empty? ? nil : percentile(values, 0.5)
  end

  def self.percentile(values, q)
    sorted = values.sort
    pos = (sorted.size - 1) * q
    lower = sorted[pos.floor]
    upper = sorted[pos.ceil]
    (lower + (upper - lower) * (pos - pos.floor)).round(3)
  end

  def medians_by_bucket
    payload["buckets"].to_h { |b| [b["key"], b["metrics"].transform_values { |v| v["p50"] }] }
  end

  def to_param
    version
  end
end
