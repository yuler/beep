require "test_helper"

class Api::V1::Channels::Ios::InboxesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:john)
    @channel = @user.account.channels.create!(user: @user, kind: :ios, name: "iPhone")
    @channel.deliveries.create!(
      payload: {
        "event" => "channel.test",
        "title" => "Beep",
        "body" => "Check docs",
        "body_markdown" => "Check [docs](https://example.com)",
        "url" => "/x"
      },
      status: "succeeded"
    )
  end

  test "lists recent deliveries" do
    get "/api/v1/channels/ios/inbox",
      headers: { "Authorization" => "Bearer #{@channel.token}" },
      as: :json

    assert_response :success
    deliveries = response.parsed_body["deliveries"]
    assert_equal 1, deliveries.length
    assert_equal "channel.test", deliveries.first["event"]
    assert_equal "Beep", deliveries.first["title"]
    assert_equal "Check docs", deliveries.first["body"]
    assert_equal "Check [docs](https://example.com)", deliveries.first["body_markdown"]
  end
end
