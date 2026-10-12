INGEST_PATH = "/ingest/v1/batches"

Rack::Attack.throttle("ingest/token", limit: 60, period: 1.hour) do |req|
  if req.post? && req.path == INGEST_PATH && (auth = req.get_header("HTTP_AUTHORIZATION")).present?
    OpenSSL::Digest::SHA256.hexdigest(auth)
  end
end

Rack::Attack.throttle("ingest/ip", limit: 300, period: 1.hour) do |req|
  req.ip if req.post? && req.path == INGEST_PATH
end

Rack::Attack.throttled_responder = lambda do |req|
  retry_after = (req.env["rack.attack.match_data"] || {})[:period]
  [429, {"content-type" => "application/json", "retry-after" => retry_after.to_s}, [{error: "throttled"}.to_json]]
end
