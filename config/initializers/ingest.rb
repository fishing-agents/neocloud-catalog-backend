# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
# Server-side pacing for reporters (10-08 spec, section 8): the service can slow,
# sample or pause the whole fleet without a reporter release.
Rails.application.config.x.ingest = ActiveSupport::OrderedOptions.new.merge!(
  paused: ENV["INGEST_PAUSED"] == "true",
  sample_rate: Float(ENV.fetch("INGEST_SAMPLE_RATE", "1.0")),
  report_interval: Integer(ENV.fetch("INGEST_REPORT_INTERVAL_SECONDS", 24.hours.to_i)).seconds,
  retry_after: Integer(ENV.fetch("INGEST_RETRY_AFTER_SECONDS", 1.hour.to_i))
)

# Batches are read by the controller under a size cap. Rails must not parse them into
# params first: that would bypass the cap and log every record at info level.
class IngestBodyGuard
  PATH = "/ingest/"
  MAX_BYTES = 2.megabytes

  def initialize(app)
    @app = app
  end

  def call(env)
    return @app.call(env) unless env["PATH_INFO"].start_with?(PATH)
    if env["CONTENT_LENGTH"].to_i > MAX_BYTES
      return [413, {"content-type" => "application/json"}, [{error: "body larger than #{MAX_BYTES} bytes"}.to_json]]
    end
    env["action_dispatch.request.request_parameters"] = {}
    @app.call(env)
  end
end

Rails.application.config.middleware.use IngestBodyGuard
