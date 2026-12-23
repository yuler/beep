require "test_helper"

class ApnsClientTest < ActiveSupport::TestCase
  test "sizes the serialized JSON including escapes and composed emoji" do
    notification = Apnotic::Notification.new("a" * 64)
    notification.alert = { "title" => "Beep", "body" => '文"👩‍💻' * 1000 }
    notification.custom_payload = { data: { delivery_id: "123" } }
    ApnsClient.new.send(:fit_payload!, notification)

    assert_operator notification.body.bytesize, :<=, 4096
    assert_equal "123", JSON.parse(notification.body).dig("data", "delivery_id")
    assert_match(/…\z/, notification.alert["body"])
  end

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
