# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
module Ingest
  # Validates and stores one reporter batch atomically: any invalid record rejects the
  # whole batch and nothing is written.
  class Batch
    MAX_RECORDS = 1000
    CLOCK_SKEW = 5.minutes
    MAX_WINDOW = 48.hours
    OUTLIER_FACTOR = 3.0
    MAX_FAILURE_SHARE = 0.5
    SCHEMA = JSONSchemer.schema(Rails.root.join("config/schemas/run-record.v1.json"))

    Result = Struct.new(:submission, :accepted, :duplicates)

    class Invalid < StandardError
      attr_reader :errors

      def initialize(errors)
        @errors = errors
        super("invalid batch")
      end
    end

    def initialize(install, records, now: Time.current)
      @install = install
      @records = records
      @now = now
    end

    def call
      check_shape!
      check_records!
      Install.transaction do
        @install.lock!
        store
      end
    end

    private

    def check_shape!
      raise Invalid.new([{error: "records must be a non-empty array"}]) unless @records.is_a?(Array) && @records.any?
      raise Invalid.new([{error: "at most #{MAX_RECORDS} records per batch"}]) if @records.size > MAX_RECORDS
      ids = @records.map { |r| r.is_a?(Hash) ? r["record_id"] : nil }
      raise Invalid.new([{error: "record_id repeated within the batch"}]) if ids.compact.uniq.size != ids.compact.size
    end

    def check_records!
      errors = @records.each_with_index.filter_map do |record, index|
        problems = record_errors(record)
        {index: index, record_id: record.is_a?(Hash) ? record["record_id"] : nil, errors: problems} if problems.any?
      end
      raise Invalid.new(errors) if errors.any?

      reporters = @records.map { |r| r["install_id"] }.uniq
      raise Invalid.new([{error: "all records of a batch must carry the same install_id"}]) if reporters.size > 1
      @reporter = reporters.first
    end

    def record_errors(record)
      return ["record must be an object"] unless record.is_a?(Hash)
      problems = SCHEMA.validate(record).map { |e| e["error"] }
      return problems if problems.any?

      from = Time.iso8601(record["observed_from"])
      to = Time.iso8601(record["observed_to"])
      problems << "observed_from must be before observed_to" unless from < to
      problems << "observed_to is in the future" if to > @now + CLOCK_SKEW
      problems << "observation window longer than 48 hours" if to - from > MAX_WINDOW
      problems << "observed_to older than the #{Dataset::WINDOW.in_days.to_i}-day window" if to < @now - Dataset::WINDOW
      outcome = record["outcome"]
      %w[ttft itl].each do |m|
        p50, p95 = outcome["#{m}_p50_ms"], outcome["#{m}_p95_ms"]
        problems << "#{m}_p50_ms above #{m}_p95_ms" if p50 && p95 && p50 > p95
      end
      problems
    rescue ArgumentError => e
      [e.message]
    end

    def store
      bind_reporter!
      ids = @records.map { |r| r["record_id"] }
      existing = RunRecord.where(record_id: ids).pluck(:record_id, :install_id, :submission_id)
      foreign = existing.reject { |_, install_id, _| install_id == @install.id }
      raise Invalid.new(foreign.map { |id, _, _| {record_id: id, errors: ["record_id belongs to another install"]} }) if foreign.any?

      seen = existing.map(&:first).to_set
      fresh = @records.reject { |r| seen.include?(r["record_id"]) }
      return Result.new(Submission.find(existing.first[2]), 0, existing.size) if fresh.empty?

      submission = @install.submissions.create!(
        team: @install.team,
        records_count: fresh.size,
        duplicates_count: existing.size,
        flags: flags_for(fresh)
      )
      rows = fresh.map { |r| RunRecord.attributes_for(r).merge(submission_id: submission.id, install_id: @install.id) }
      RunRecord.insert_all!(rows)
      @install.update!(last_submission_at: @now)
      submission.auto_review!
      Result.new(submission, fresh.size, existing.size)
    end

    def bind_reporter!
      if @install.reporter_uuid.nil?
        if Install.where(reporter_uuid: @reporter).where.not(id: @install.id).exists?
          raise Invalid.new([{error: "install_id is bound to another install"}])
        end
        @install.update!(reporter_uuid: @reporter)
      elsif @install.reporter_uuid != @reporter
        raise Invalid.new([{error: "install_id does not match this install's reporter"}])
      end
    end

    # Flags send a batch to review even from a trusted install.
    def flags_for(records)
      flags = []
      failed = records.count { |r| r.dig("outcome", "status") == "failed" }
      flags << "failure_share" if failed > records.size * MAX_FAILURE_SHARE
      published = Dataset.latest&.medians_by_bucket || {}
      records.each do |record|
        medians = published[RunRecord.bucket_key(RunRecord.bucket_for(record))] or next
        RunRecord::METRICS.each do |metric|
          value, median = record.dig("outcome", metric), medians[metric]
          next unless value && median&.positive?
          flags << "outlier:#{metric}" if value > median * OUTLIER_FACTOR || value < median / OUTLIER_FACTOR
        end
      end
      flags.uniq
    end
  end
end
