require "test_helper"

class Api::V1::Channels::Ios::AuthorizationsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @identity = identities(:john)
    @user = users(:john)
    @session = @identity.sessions.create!
    @token = @session.signed_id
  end

  test "create generates ios authorization codes" do
    post "/api/v1/channels/ios/authorizations",
      params: { channel_name: "iPhone 16" },
      as: :json

    assert_response :created
    body = response.parsed_body
    assert_predicate body["device_code"], :present?
    assert_predicate body["user_code"], :present?
    assert_includes body["verification_uri_complete"], body["user_code"]
    auth = Channel::Authorization.find_by!(device_code: body["device_code"])
    assert_equal "ios", auth.kind
  end

  test "update via shared device page path creates ios channel" do
    auth = Channel::Authorization.create_request!(channel_name: "iPhone", kind: "ios")

    assert_difference -> { Channel.ios.count }, 1 do
      patch "/api/v1/channels/cli/authorizations/#{auth.user_code}",
        params: { channel_name: "My iPhone" },
        headers: { "Authorization" => "Bearer #{@token}" },
        as: :json
    end

    assert_response :success
    assert_equal "ios", response.parsed_body.dig("channel", "kind")
    assert_equal "My iPhone", response.parsed_body.dig("channel", "name")
  end

  test "token poll returns channel token after approval" do
    auth = Channel::Authorization.create_request!(channel_name: "iPhone", kind: "ios")
    assert auth.approve!(user: @user, name: "iPhone")

    post "/api/v1/channels/ios/authorizations/token",
      params: {
        grant_type: "urn:ietf:params:oauth:grant-type:device_code",
        device_code: auth.device_code
      },
      as: :json

    assert_response :success
    body = response.parsed_body
    assert_predicate body["access_token"], :present?
    assert_equal "ios", body["kind"]
    assert_equal "consumed", auth.reload.status
  end
end
