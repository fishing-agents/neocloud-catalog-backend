# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
# Matches every spelling Rails routes to the ingest endpoint (format suffix, trailing slash).
INGEST_PATH = "/ingest/"

Rack::Attack.throttle("ingest/token", limit: 60, period: 1.hour) do |req|
  if req.post? && req.path.start_with?(INGEST_PATH) && (auth = req.get_header("HTTP_AUTHORIZATION")).present?
    OpenSSL::Digest::SHA256.hexdigest(auth)
  end
end

Rack::Attack.throttle("ingest/ip", limit: 300, period: 1.hour) do |req|
  req.ip if req.post? && req.path.start_with?(INGEST_PATH)
end

Rack::Attack.throttled_responder = lambda do |req|
  retry_after = (req.env["rack.attack.match_data"] || {})[:period]
  [429, {"content-type" => "application/json", "retry-after" => retry_after.to_s}, [{error: "throttled"}.to_json]]
end
