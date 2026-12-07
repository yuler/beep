require "test_helper"

class ApnsClientTest < ActiveSupport::TestCase
  test "push! raises configuration error when unset" do
    original = ENV.to_hash
    %w[APNS_KEY_ID APNS_TEAM_ID APNS_KEY_P8 APNS_KEY_BASE64 APNS_KEY_PATH].each { |k| ENV.delete(k) }
    begin
      assert_raises(ApnsClient::ConfigurationError) do
        ApnsClient.push!(device_token: "a" * 64, title: "t", body: "b")
      end
    ensure
      ENV.replace(original)
    end
  end
end
