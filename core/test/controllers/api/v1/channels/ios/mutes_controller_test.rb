require "test_helper"

class Api::V1::Channels::Ios::MutesControllerTest < ActionDispatch::IntegrationTest
  setup do
    user = users(:john)
    @phone = Channel.upsert_ios_for!(user, device_token: "a" * 64)
    @other = Channel.upsert_ios_for!(user, device_token: "b" * 64)
    @headers = { "Authorization" => "Bearer #{@phone.token}" }
    @key = "Beeper:#{@phone.id}"
    @url = "/api/v1/channels/ios/mutes"
  end

  test "only the paired channel can set its own mute and undo it" do
    patch "#{@url}/#{@key}", params: { expires_at: "forever" }, as: :json
    assert_response :unauthorized
    patch "#{@url}/#{@key}", params: { expires_at: "forever" }, headers: @headers, as: :json
    assert_response :no_content
    get @url, headers: @headers, as: :json
    assert_equal "forever", response.parsed_body["mutes"][@key]
    assert_empty Channel::IosMutes.new(@other.reload).active
    delete "#{@url}/#{@key}", headers: @headers, as: :json
    assert_response :no_content
    assert_empty Channel::IosMutes.new(@phone.reload).active
  end

  test "registration keeps the paired source settings and custom name across device token changes" do
    @phone.update!(name: "Work phone")
    Channel::IosMutes.new(@phone).set(@key, "forever")
    post "/api/v1/channels/ios/device_token",
      params: { channel_name: "iPhone", device_token: "c" * 64 }, headers: @headers, as: :json
    assert_response :success
    assert_equal @phone.id, response.parsed_body.dig("channel", "id")
    assert_equal "Work phone", @phone.reload.name
    assert_equal "c" * 64, @phone.device_token
    assert_equal "forever", Channel::IosMutes.new(@phone).active[@key]
  end

  test "rejects invalid source and expired windows" do
    patch "#{@url}/invalid", params: { expires_at: "forever" }, headers: @headers, as: :json
    assert_response :unprocessable_entity
    patch "#{@url}/#{@key}", params: { expires_at: 1.hour.ago.iso8601 }, headers: @headers, as: :json
    assert_response :unprocessable_entity
  end
end
