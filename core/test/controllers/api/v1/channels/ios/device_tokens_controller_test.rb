require "test_helper"

class Api::V1::Channels::Ios::DeviceTokensControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:john)
    @channel = @user.account.channels.create!(user: @user, kind: :ios, name: "iPhone")
  end

  test "registers device token on paired channel" do
    token = "e" * 64
    post "/api/v1/channels/ios/device_token",
      params: {
        device_token: token,
        apns_environment: "sandbox",
        app_version: "0.3.4",
        system_version: "18.1"
      },
      headers: { "Authorization" => "Bearer #{@channel.token}" },
      as: :json

    assert_response :success
    assert_equal true, response.parsed_body.dig("channel", "device_token_registered")
    @channel.reload
    assert_equal token, @channel.device_token
    assert_equal "sandbox", @channel.apns_environment
  end

  test "rejects missing channel token" do
    post "/api/v1/channels/ios/device_token",
      params: { device_token: "f" * 64 },
      as: :json
    assert_response :unauthorized
  end
end
