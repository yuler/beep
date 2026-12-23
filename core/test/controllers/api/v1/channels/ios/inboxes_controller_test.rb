require "test_helper"

class Api::V1::Channels::Ios::InboxesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:john)
    @channel = @user.account.channels.create!(user: @user, kind: :ios, name: "iPhone")
    @channel.deliveries.create!(
      payload: {
        "event" => "channel.test",
        "source_type" => "Beeper", "source_id" => "abc", "source_name" => "Monitor",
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
    assert_equal "Monitor", deliveries.first["source_name"]
    assert_equal "channel.test", deliveries.first["event"]
    assert_equal "Beep", deliveries.first["title"]
    assert_equal "Check docs", deliveries.first["body"]
    assert_equal "Check [docs](https://example.com)", deliveries.first["body_markdown"]
  end

  test "backfills tied timestamps and still observes edits and arrivals during paging" do
    first = @channel.deliveries.sole
    stamp = Time.current
    249.times { @channel.deliveries.create!(status: "pending", created_at: stamp, updated_at: stamp) }
    page = inbox
    after = page["after"]
    ids = page["deliveries"].pluck("id")
    first.update!(status: :failed)
    arriving = @channel.deliveries.create!(status: "pending")
    2.times do
      page = inbox(before: page.fetch("before"))
      ids.concat(page["deliveries"].pluck("id"))
    end
    assert_equal 250, ids.uniq.size
    assert_not page["has_more"]
    delta = inbox(after: after)
    assert_equal [ first.id, arriving.id ], delta["deliveries"].pluck("id")
    assert_empty inbox(after: delta["after"])["deliveries"]
  end

  private
    def inbox(**query)
      get "/api/v1/channels/ios/inbox", params: query.merge(limit: 100),
        headers: { "Authorization" => "Bearer #{@channel.token}" }, as: :json
      assert_response :success
      response.parsed_body
    end
end
