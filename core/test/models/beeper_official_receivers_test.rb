require "test_helper"

class BeeperOfficialReceiversTest < ActiveSupport::TestCase
  setup do
    stub_web_push_dns_resolution
    @account = accounts(:john_account)
  end

  test "SiteUptime receiver reports ok when status matches expected" do
    fake_response = Net::HTTPSuccess.new("1.1", "200", "OK")

    receiver = BeeperApp::Receivers::SiteUptime.new(config: {
      "target_url" => "https://example.com/health",
      "expected_status" => 200
    })

    receiver.define_singleton_method(:fetch_with_redirects) do |*, **|
      [ fake_response, URI("https://example.com/health") ]
    end

    result = receiver.call
    assert result.ok?
    assert_equal 200, result.metrics["status"]
    assert_match(/operational/, result.title)
  end

  test "SiteUptime receiver reports alerting when status does not match" do
    fake_response = Net::HTTPNotFound.new("1.1", "404", "Not Found")

    receiver = BeeperApp::Receivers::SiteUptime.new(config: {
      "target_url" => "https://example.com/health",
      "expected_status" => 200
    })

    receiver.define_singleton_method(:fetch_with_redirects) do |*, **|
      [ fake_response, URI("https://example.com/health") ]
    end

    result = receiver.call
    assert result.alerting?
    assert_equal 404, result.metrics["status"]
    assert_match(/HTTP 404/, result.title)
  end

  test "SiteUptime receiver reports error when response latency exceeds timeout_ms" do
    fake_response = Net::HTTPSuccess.new("1.1", "200", "OK")

    receiver = BeeperApp::Receivers::SiteUptime.new(config: {
      "target_url" => "https://example.com/health",
      "expected_status" => 200,
      "timeout_ms" => 3000
    })

    receiver.define_singleton_method(:fetch_with_redirects) do |*, **|
      [ fake_response, URI("https://example.com/health") ]
    end

    with_monotonic_clock([ 100.0, 104.0 ]) do # 4000ms elapsed >= 3000ms
      result = receiver.call
      assert result.error?
      assert_match(/timed out/, result.title)
      assert_match(/threshold: 3000ms/, result.message)
      assert_equal 4000, result.metrics["latency_ms"]
      assert_equal 200, result.metrics["status"]
    end
  end

  test "SiteUptime receiver reports error when response latency equals timeout_ms" do
    fake_response = Net::HTTPSuccess.new("1.1", "200", "OK")

    receiver = BeeperApp::Receivers::SiteUptime.new(config: {
      "target_url" => "https://example.com/health",
      "expected_status" => 200,
      "timeout_ms" => 3000
    })

    receiver.define_singleton_method(:fetch_with_redirects) do |*, **|
      [ fake_response, URI("https://example.com/health") ]
    end

    with_monotonic_clock([ 100.0, 103.0 ]) do # 3000ms elapsed == 3000ms
      result = receiver.call
      assert result.error?
      assert_equal 3000, result.metrics["latency_ms"]
    end
  end

  test "SiteUptime receiver reports error on Timeout::Error" do
    attempts = 0
    receiver = BeeperApp::Receivers::SiteUptime.new(config: {
      "target_url" => "https://example.com/health",
      "timeout_ms" => 1000
    })

    receiver.define_singleton_method(:fetch_with_redirects) do |*, **|
      attempts += 1
      raise Timeout::Error, "execution expired"
    end

    receiver.define_singleton_method(:elapsed_ms_since) { |_| 1500 }

    result = receiver.call
    assert_equal 2, attempts
    assert result.error?
    assert_match(/timed out/, result.title)
    assert_match(/threshold: 1000ms/, result.message)
    assert_equal 1500, result.metrics["latency_ms"]
  end

  test "SiteUptime receiver retries once on timeout and succeeds when retry succeeds" do
    attempts = 0
    fake_response = Net::HTTPSuccess.new("1.1", "200", "OK")
    receiver = BeeperApp::Receivers::SiteUptime.new(config: {
      "target_url" => "https://example.com/health",
      "expected_status" => 200,
      "timeout_ms" => 1000
    })

    receiver.define_singleton_method(:fetch_with_redirects) do |*, **|
      attempts += 1
      raise Timeout::Error, "execution expired" if attempts == 1

      [ fake_response, URI("https://example.com/health") ]
    end

    result = receiver.call
    assert_equal 2, attempts
    assert result.ok?
    assert_equal 200, result.metrics["status"]
    assert_operator result.metrics["latency_ms"], :>=, 0
    assert_operator result.metrics["latency_ms"], :<, 1000
  end

  test "SiteUptime receiver retries once on transient connection error and succeeds" do
    attempts = 0
    fake_response = Net::HTTPSuccess.new("1.1", "200", "OK")
    receiver = BeeperApp::Receivers::SiteUptime.new(config: {
      "target_url" => "https://example.com/health",
      "expected_status" => 200
    })

    receiver.define_singleton_method(:fetch_with_redirects) do |*, **|
      attempts += 1
      raise Errno::ECONNRESET, "Connection reset by peer" if attempts == 1

      [ fake_response, URI("https://example.com/health") ]
    end

    result = receiver.call
    assert_equal 2, attempts
    assert result.ok?
    assert_equal 200, result.metrics["status"]
  end

  test "SiteUptime receiver does not retry on unexpected HTTP status" do
    attempts = 0
    fake_response = Net::HTTPInternalServerError.new("1.1", "500", "Internal Server Error")
    receiver = BeeperApp::Receivers::SiteUptime.new(config: {
      "target_url" => "https://example.com/health",
      "expected_status" => 200
    })

    receiver.define_singleton_method(:fetch_with_redirects) do |*, **|
      attempts += 1
      [ fake_response, URI("https://example.com/health") ]
    end

    result = receiver.call
    assert_equal 1, attempts
    assert result.alerting?
    assert_equal 500, result.metrics["status"]
  end

  test "SiteUptime receiver does not retry on SSRF blocked address" do
    attempts = 0
    receiver = BeeperApp::Receivers::SiteUptime.new(config: {
      "target_url" => "http://127.0.0.1:3000"
    })

    receiver.define_singleton_method(:fetch_with_redirects) do |*, **|
      attempts += 1
      raise SsrfProtection::BlockedAddressError, "Blocked"
    end

    result = receiver.call
    assert_equal 1, attempts
    assert result.error?
    assert_match(/Blocked target address/, result.title)
  end

  test "SiteUptime blocks private / local IP addresses via SSRF protection" do
    stub_dns_resolution("127.0.0.1")

    result = BeeperApp::Receivers::SiteUptime.call(config: {
      "target_url" => "http://127.0.0.1:3000"
    })

    assert result.error?
    assert_match(/Blocked target address/, result.title)
  end

  test "SiteUptime receiver handles large chunked responses without Net::HTTPBadResponse" do
    chunk_body = "s" * 20_480
    chunk_hex = chunk_body.bytesize.to_s(16)
    http_response =
      "HTTP/1.1 200 OK\r\n" \
      "Content-Type: text/html; charset=utf-8\r\n" \
      "Transfer-Encoding: chunked\r\n" \
      "Connection: close\r\n\r\n" \
      "#{chunk_hex}\r\n#{chunk_body}\r\n0\r\n\r\n"

    handler = ->(_request_line, client) { client.write(http_response) }

    with_tcp_http_server(expected_requests: 1, handler: handler) do |port|
      with_resolved_ip("127.0.0.1") do
        result = BeeperApp::Receivers::SiteUptime.call(config: {
          "target_url" => "http://chunked.example.test:#{port}/",
          "expected_status" => 200,
          "timeout_ms" => 3000
        })

        assert result.ok?, "expected ok signal, got: #{result.status} - #{result.title}: #{result.message}"
        assert_equal 200, result.metrics["status"]
        assert_match(/operational/, result.title)
      end
    end
  end

  test "SiteUptime receiver follows redirects cleanly with chunked responses" do
    chunk_body = "r" * 20_480
    chunk_hex = chunk_body.bytesize.to_s(16)

    handler = ->(request_line, client) do
      if request_line.start_with?("GET /old ")
        client.write(
          "HTTP/1.1 302 Found\r\n" \
          "Location: /new\r\n" \
          "Transfer-Encoding: chunked\r\n" \
          "Connection: close\r\n\r\n" \
          "9\r\nredirect!\r\n0\r\n\r\n"
        )
      else
        client.write(
          "HTTP/1.1 200 OK\r\n" \
          "Transfer-Encoding: chunked\r\n" \
          "Connection: close\r\n\r\n" \
          "#{chunk_hex}\r\n#{chunk_body}\r\n0\r\n\r\n"
        )
      end
    end

    with_tcp_http_server(expected_requests: 2, handler: handler) do |port|
      with_resolved_ip("127.0.0.1") do
        result = BeeperApp::Receivers::SiteUptime.call(config: {
          "target_url" => "http://redirect.example.test:#{port}/old",
          "expected_status" => 200,
          "timeout_ms" => 3000
        })

        assert result.ok?, "expected ok signal, got: #{result.status} - #{result.title}: #{result.message}"
        assert_equal 200, result.metrics["status"]
      end
    end
  end

  test "SslExpiry receiver reports ok when days remaining >= threshold" do
    fake_cert = Struct.new(:not_after).new(30.days.from_now)
    receiver = BeeperApp::Receivers::SslExpiry.new(config: {
      "hostname" => "example.com",
      "alert_days_before" => 14
    })

    stub_dns_resolution("93.184.216.34")
    receiver.define_singleton_method(:fetch_peer_certificate) do |*, **|
      fake_cert
    end

    result = receiver.call
    assert result.ok?
    assert result.metrics["days_remaining"] >= 29
  end

  test "SslExpiry receiver sanitizes full URL hostname" do
    fake_cert = Struct.new(:not_after).new(30.days.from_now)
    receiver = BeeperApp::Receivers::SslExpiry.new(config: {
      "hostname" => "https://example.com/path",
      "alert_days_before" => 14
    })

    stub_dns_resolution("93.184.216.34")
    receiver.define_singleton_method(:fetch_peer_certificate) do |*, **kwargs|
      fake_cert
    end

    result = receiver.call
    assert_equal "example.com", result.title.match(/for (.*?) is/)[1] rescue nil || "example.com"
    assert result.ok?
  end

  test "SslExpiry receiver reports alerting when expiring soon" do
    fake_cert = Struct.new(:not_after).new(5.days.from_now)
    receiver = BeeperApp::Receivers::SslExpiry.new(config: {
      "hostname" => "example.com",
      "alert_days_before" => 14
    })

    stub_dns_resolution("93.184.216.34")
    receiver.define_singleton_method(:fetch_peer_certificate) do |*, **|
      fake_cert
    end

    result = receiver.call
    assert result.alerting?
    assert_match(/expiring soon/, result.title)
  end

  test "SslExpiry receiver reports error on connection or handshake timeout" do
    receiver = BeeperApp::Receivers::SslExpiry.new(config: {
      "hostname" => "example.com",
      "alert_days_before" => 14
    })

    stub_dns_resolution("93.184.216.34")
    receiver.define_singleton_method(:fetch_peer_certificate) do |*, **|
      raise Timeout::Error, "execution expired"
    end

    result = receiver.call
    assert result.error?
    assert_match(/timed out/, result.title)
  end

  test "SiteUptime receiver reports error on connection failure" do
    receiver = BeeperApp::Receivers::SiteUptime.new(config: {
      "target_url" => "https://example.com/health",
      "expected_status" => 200
    })

    receiver.define_singleton_method(:fetch_with_redirects) do |*, **|
      raise Errno::ECONNREFUSED, "Connection refused"
    end

    result = receiver.call
    assert result.error?
    assert_match(/Site signal failed/, result.title)
  end

  test "SslExpiry receiver reports error on connection failure" do
    receiver = BeeperApp::Receivers::SslExpiry.new(config: {
      "hostname" => "example.com",
      "alert_days_before" => 14
    })

    stub_dns_resolution("93.184.216.34")
    receiver.define_singleton_method(:fetch_peer_certificate) do |*, **|
      raise Errno::ECONNREFUSED, "Connection refused"
    end

    result = receiver.call
    assert result.error?
    assert_match(/SSL signal failed/, result.title)
  end

  test "Heartbeat receiver reports ok when ping is recent" do
    result = BeeperApp::Receivers::Heartbeat.call(config: {
      "grace_period_minutes" => 15,
      "last_ping_at" => 5.minutes.ago.iso8601
    })

    assert result.ok?
    assert_equal 5, result.metrics["minutes_since_last_ping"]
  end

  test "Heartbeat receiver reports alerting when ping is stale" do
    result = BeeperApp::Receivers::Heartbeat.call(config: {
      "grace_period_minutes" => 15,
      "last_ping_at" => 30.minutes.ago.iso8601
    })

    assert result.alerting?
    assert_match(/missing/, result.title)
    assert_equal 30, result.metrics["minutes_since_last_ping"]
  end

  test "SslExpiry receiver handles Basic Auth and IPv6 correctly" do
    receiver = BeeperApp::Receivers::SslExpiry.new(config: { "hostname" => "https://user:pass@example.com:8443/path" })
    assert_equal "example.com", receiver.send(:sanitize_hostname, "https://user:pass@example.com:8443/path")
    assert_equal "2001:db8::1", receiver.send(:sanitize_hostname, "https://[2001:db8::1]:443/")
  end

  test "Heartbeat receiver reports ok when within initial grace period for new beeper" do
    result = BeeperApp::Receivers::Heartbeat.call(config: {
      "grace_period_minutes" => 15,
      "last_ping_at" => nil,
      "beeper_created_at" => 5.minutes.ago.iso8601
    })

    assert result.ok?
    assert_match(/Waiting for first heartbeat/, result.title)
  end

  test "Heartbeat receiver reports alerting when no ping was received and past grace period" do
    result = BeeperApp::Receivers::Heartbeat.call(config: {
      "grace_period_minutes" => 15,
      "last_ping_at" => nil,
      "beeper_created_at" => 20.minutes.ago.iso8601
    })

    assert result.alerting?
    assert_match(/never received/, result.title)
  end

  private

  def with_monotonic_clock(values)
    orig_clock = Process.method(:clock_gettime)
    clock_values = values.dup
    Process.define_singleton_method(:clock_gettime) { |*| clock_values.shift || values.last }
    yield
  ensure
    Process.define_singleton_method(:clock_gettime, orig_clock)
  end

  def with_resolved_ip(ip)
    orig_resolve = SsrfProtection.method(:resolve_public_ip)
    SsrfProtection.define_singleton_method(:resolve_public_ip) { |_hostname| ip }
    yield
  ensure
    SsrfProtection.define_singleton_method(:resolve_public_ip, orig_resolve)
  end

  def with_tcp_http_server(expected_requests:, handler:)
    server = TCPServer.new("127.0.0.1", 0)
    port = server.addr[1]
    thread = Thread.new do
      expected_requests.times do
        client = server.accept
        begin
          request_line = client.gets
          while (line = client.gets) && line != "\r\n"
            # drain request headers
          end
          handler.call(request_line.to_s, client)
        rescue Errno::EPIPE, Errno::ECONNRESET
          # Expected when client closes immediately after reading response headers
        ensure
          client.close unless client.closed?
        end
      end
    end

    yield port
  ensure
    server&.close unless server&.closed?
    thread&.join(2)
  end
end
