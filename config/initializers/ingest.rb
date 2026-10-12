# Server-side pacing for reporters (10-08 spec, section 8): the service can slow,
# sample or pause the whole fleet without a reporter release.
Rails.application.config.x.ingest = ActiveSupport::OrderedOptions.new.merge!(
  paused: ENV["INGEST_PAUSED"] == "true",
  sample_rate: Float(ENV.fetch("INGEST_SAMPLE_RATE", "1.0")),
  report_interval: Integer(ENV.fetch("INGEST_REPORT_INTERVAL_SECONDS", 24.hours.to_i)).seconds,
  retry_after: Integer(ENV.fetch("INGEST_RETRY_AFTER_SECONDS", 1.hour.to_i))
)
