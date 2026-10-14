# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
module Ingest
  module V1
    class BatchesController < ActionController::API
      MAX_BYTES = IngestBodyGuard::MAX_BYTES

      before_action :refuse_when_paused
      before_action :authenticate_install

      def create
        body = read_body or return
        document = JSON.parse(body)
        records = document.is_a?(Hash) ? document["records"] : nil
        result = Ingest::Batch.new(@install, records).call
        render status: :accepted, json: {
          submission_id: result.submission.id,
          status: result.submission.status,
          accepted: result.accepted,
          duplicates: result.duplicates
        }.merge(pacing)
      rescue JSON::ParserError
        render status: :bad_request, json: {error: "body is not JSON"}
      rescue Ingest::Batch::Invalid => e
        render status: :unprocessable_content, json: {error: "invalid batch", details: e.errors}
      rescue ActiveRecord::RecordNotUnique
        render status: :conflict, json: {error: "concurrent batch with the same records; retry"}
      end

      private

      def settings
        Rails.application.config.x.ingest
      end

      def pacing
        {next_report_after: (Time.current + settings.report_interval).iso8601, sample_rate: settings.sample_rate}
      end

      def refuse_when_paused
        return unless settings.paused
        response.set_header("Retry-After", settings.retry_after.to_s)
        render status: :too_many_requests, json: {error: "ingest paused"}.merge(pacing)
      end

      def authenticate_install
        token = request.authorization.to_s[/\ABearer (.+)\z/, 1]
        @install = Install.authenticate(token)
        return render(status: :unauthorized, json: {error: "unauthorized"}) unless @install
        render(status: :forbidden, json: {error: "install suspended"}) if @install.suspended?
      end

      # Reads at most MAX_BYTES of (decompressed) body; nil after rendering an error.
      def read_body
        io = request.body
        io = Zlib::GzipReader.new(io) if request.headers["Content-Encoding"] == "gzip"
        body = io.read(MAX_BYTES + 1).to_s
        return body if body.bytesize <= MAX_BYTES
        render status: :content_too_large, json: {error: "body larger than #{MAX_BYTES} bytes"}
        nil
      rescue Zlib::Error
        render status: :bad_request, json: {error: "invalid gzip body"}
        nil
      end
    end
  end
end
