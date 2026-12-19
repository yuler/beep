class BeeperApp::Receivers::SiteUptime < BeeperApp::Receivers::Base
  class RedirectError < StandardError; end

  MAX_REDIRECTS = 3
  MAX_RETRIES = 1
  DEFAULT_TIMEOUT_MS = 5000

  def call
    target_url = config["target_url"].to_s.strip
    expected_status = (config["expected_status"] || 200).to_i
    timeout_ms = [ (config["timeout_ms"] || DEFAULT_TIMEOUT_MS).to_i, 10_000 ].min
    timeout_seconds = timeout_ms / 1000.0

    if target_url.blank?
      return BeeperApp::Signal.new(
        status: :error,
        title: "Configuration error",
        message: "Target URL is required"
      )
    end

    uri = URI.parse(target_url)
    unless uri.is_a?(URI::HTTP) || uri.is_a?(URI::HTTPS)
      return BeeperApp::Signal.new(
        status: :error,
        title: "Invalid URL",
        message: "Target URL must start with http:// or https://"
      )
    end

    retries = 0
    begin
      start_time = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      response, final_uri = Timeout.timeout(timeout_seconds) do
        fetch_with_redirects(uri, timeout: timeout_seconds, redirects_remaining: MAX_REDIRECTS)
      end
      elapsed_ms = elapsed_ms_since(start_time)
    rescue SsrfProtection::BlockedAddressError, RedirectError
      raise
    rescue StandardError
      if retries < MAX_RETRIES
        retries += 1
        retry
      end
      raise
    end

    status_code = response.code.to_i
    metrics = {
      "status" => status_code,
      "latency_ms" => elapsed_ms
    }

    # Wrong HTTP status is more actionable than a slow-but-matching response.
    if status_code != expected_status
      BeeperApp::Signal.new(
        status: :alerting,
        title: "Site returned HTTP #{status_code}",
        message: "Expected HTTP #{expected_status} but received HTTP #{status_code} from #{final_uri.host} (#{elapsed_ms}ms)",
        metrics: metrics
      )
    elsif elapsed_ms >= timeout_ms
      timeout_signal(
        host: final_uri&.host || uri.host,
        elapsed_ms: elapsed_ms,
        timeout_ms: timeout_ms,
        metrics: metrics
      )
    else
      BeeperApp::Signal.new(
        status: :ok,
        title: "Site is operational",
        message: "HTTP #{status_code} from #{final_uri.host} (#{elapsed_ms}ms)",
        metrics: metrics
      )
    end
  rescue SsrfProtection::BlockedAddressError => e
    BeeperApp::Signal.new(
      status: :error,
      title: "Blocked target address",
      message: e.message
    )
  rescue Net::OpenTimeout, Net::ReadTimeout, Timeout::Error
    elapsed_ms = start_time ? elapsed_ms_since(start_time) : timeout_ms
    timeout_signal(
      host: uri&.host || target_url,
      elapsed_ms: elapsed_ms,
      timeout_ms: timeout_ms
    )
  rescue StandardError => e
    BeeperApp::Signal.new(
      status: :error,
      title: "Site signal failed",
      message: "Failed to connect to #{uri&.host || target_url}: #{e.message}"
    )
  end

  private
    def elapsed_ms_since(start_time)
      ((Process.clock_gettime(Process::CLOCK_MONOTONIC) - start_time) * 1000).round
    end

    def timeout_signal(host:, elapsed_ms:, timeout_ms:, metrics: nil)
      BeeperApp::Signal.new(
        status: :error,
        title: "Site signal timed out",
        message: "Connection to #{host} timed out after #{elapsed_ms}ms (threshold: #{timeout_ms}ms)",
        metrics: metrics || { "latency_ms" => elapsed_ms }
      )
    end

    def fetch_with_redirects(uri, timeout:, redirects_remaining:)
      if redirects_remaining < 0
        raise RedirectError, "Too many HTTP redirects (exceeded limit of #{MAX_REDIRECTS})"
      end

      resolved_ip = SsrfProtection.resolve_public_ip(uri.host)
      if resolved_ip.nil?
        raise SsrfProtection::BlockedAddressError, "Host #{uri.host} resolved to a private/disallowed IP address or cannot be resolved"
      end

      http = Net::HTTP.new(uri.host, uri.port)
      http.ipaddr = resolved_ip
      http.open_timeout = timeout
      http.read_timeout = timeout

      if uri.scheme == "https"
        http.use_ssl = true
        http.verify_mode = OpenSSL::SSL::VERIFY_PEER
      end

      request = Net::HTTP::Get.new(uri.request_uri)
      request["Host"] = uri.host
      request["User-Agent"] = "Beep-Signal-Uptime/1.0"
      request["Accept-Encoding"] = "identity"
      request["Connection"] = "close"

      # Stop immediately once headers arrive so Net::HTTP closes the socket
      # cleanly instead of draining large or chunked response bodies.
      response = catch(:headers_received) do
        http.request(request) do |res|
          throw :headers_received, res
        end
      end

      if response.is_a?(Net::HTTPRedirection) && response["location"].present?
        new_uri = URI.join(uri.to_s, response["location"])
        unless new_uri.is_a?(URI::HTTP) || new_uri.is_a?(URI::HTTPS)
          raise RedirectError, "Redirect destination must be HTTP/HTTPS"
        end
        fetch_with_redirects(new_uri, timeout: timeout, redirects_remaining: redirects_remaining - 1)
      else
        [ response, uri ]
      end
    end
end
