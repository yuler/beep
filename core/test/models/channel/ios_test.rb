require "test_helper"

class Channel::IosTest < ActiveSupport::TestCase
  setup do
    @user = users(:john)
    @account = @user.account
  end

  test "upsert_for! creates ios channel with device token" do
    token = "a" * 64
    channel = Channel::Handlers::Ios.upsert_for!(@user, device_token: token, name: "iPhone")

    assert channel.persisted?
    assert_equal "ios", channel.kind
    assert_equal "iPhone", channel.name
    assert_equal token, channel.device_token
    assert_equal "active", channel.status
  end

  test "upsert_for! updates existing channel for same device token" do
    token = "b" * 64
    first = Channel::Handlers::Ios.upsert_for!(@user, device_token: token, name: "Phone A")
    second = Channel::Handlers::Ios.upsert_for!(@user, device_token: token, name: "Phone B", app_version: "0.3.4")

    assert_equal first.id, second.id
    assert_equal "Phone B", second.name
    assert_equal "0.3.4", second.app_version
    assert_equal 1, @user.channels.ios.where(name: "Phone B").count
  end

  test "validate_config rejects malformed device token" do
    channel = Channel.new(
      account: @account,
      user: @user,
      kind: :ios,
      name: "Bad",
      config: { "device_token" => "short" }
    )
    assert_not channel.valid?
    assert_includes channel.errors[:device_token].join, "valid"
  end

  test "deliver_test! sends APNs and records succeeded delivery" do
    token = "c" * 64
    channel = Channel::Handlers::Ios.upsert_for!(@user, device_token: token, name: "iPhone")

    stub_apns_push!(->(**_) { ApnsClient::Response.new(ok?: true, status: "200", body: {}, apns_id: "x") }) do
      assert Channel::Handlers::Ios.deliver_test!(channel)
    end

    delivery = channel.deliveries.order(:created_at).last
    assert_equal "succeeded", delivery.status
    assert_equal "channel.test", delivery.payload["event"]
  end

  test "deliver_beep disables channel on bad device token" do
    token = "d" * 64
    channel = Channel::Handlers::Ios.upsert_for!(@user, device_token: token, name: "iPhone")
    beep = Beep.create!(
      account: @account,
      kind: :once,
      title: "Drink water",
      run_at: 1.hour.from_now
    )

    stub_apns_push!(->(**_) { raise ApnsClient::BadDeviceToken, "gone" }) do
      result = Channel::Handlers::Ios.deliver_beep(channel, beep)
      assert_equal "expired", result["status"]
    end

    assert_equal "disabled", channel.reload.status
  end

  test "deliver_beep preserves body_markdown in payload while sending plaintext to APNs" do
    token = "e" * 64
    channel = Channel::Handlers::Ios.upsert_for!(@user, device_token: token, name: "iPhone")
    beep = Beep.create!(
      account: @account,
      kind: :once,
      title: "Release ready",
      body: "See **notes** at [changelog](https://example.com/releases)",
      run_at: 1.hour.from_now
    )

    pushed = nil
    stub_apns_push!(->(**kwargs) { pushed = kwargs; ApnsClient::Response.new(ok?: true, status: "200", body: {}, apns_id: "y") }) do
      result = Channel::Handlers::Ios.deliver_beep(channel, beep)
      assert_equal "sent", result["status"]
    end

    assert_equal "See notes at changelog", pushed[:body]
    assert_equal channel.id, pushed.dig(:data, "channel_id")
    delivery = channel.deliveries.order(:created_at).last
    assert_equal "See notes at changelog", delivery.payload["body"]
    assert_equal "See **notes** at [changelog](https://example.com/releases)", delivery.payload["body_markdown"]
  end

  test "rejections never pass the test endpoint as successes" do
    channel = Channel.upsert_ios_for!(@user, device_token: "f" * 64)
    [ 413, 429, 503 ].each do |code|
      stub_apns_push!(->(**_) { ApnsClient::Response.new(ok?: false, status: code) }) do
        assert_raises(ApnsClient::Rejected) { channel.deliver_test! }
      end
    end
    assert_equal 3, channel.deliveries.failed.count
  end

  test "each device retries only its own transient failure on the original delivery" do
    beep = Beep.create!(account: @account, kind: :once, title: "Alarm", run_at: 1.hour.from_now)
    run = beep.runs.create!(scheduled_for: Time.current, status: :pending)
    channels = %w[a b c].map { |letter| Channel.upsert_ios_for!(@user, device_token: letter * 64) }
    calls = []
    stub_apns_push!(lambda { |**options|
      calls << options[:device_token].first
      raise ApnsClient::Unknown if calls.last == "c"
      status = calls == %w[a b] ? 503 : 200
      ApnsClient::Response.new(ok?: status == 200, status: status)
    }) do
      2.times { channels.each { |channel| channel.deliver_beep(beep, run: run) } }
      retry_id = channels[1].deliveries.pending.sole.id
      2.times { RetryIosDeliveryJob.perform_now(retry_id, 1) }
    end
    assert_equal %w[a b c b], calls
    assert_equal 3, run.channel_deliveries.count
    assert_equal 2, run.channel_deliveries.succeeded.count
    assert_equal "result_unknown", channels.last.deliveries.sole.payload["error"]
  end

  test "mute archives messages, skips APNs for one device and expires without replay" do
    first, second = %w[a b].map { |letter| Channel.upsert_ios_for!(@user, device_token: letter * 64) }
    beep = Beep.create!(account: @account, kind: :once, title: "Alert", run_at: 1.hour.from_now)
    Channel::IosMutes.new(first).set(beep.id, 1.hour.from_now.iso8601)
    calls = []
    stub_apns_push!(lambda { |**args|
      calls << args[:device_token]
      ApnsClient::Response.new(ok?: true)
    }) do
      assert_equal "muted", first.deliver_beep(beep)["status"]
      assert_equal "sent", second.deliver_beep(beep)["status"]
      travel 2.hours do
        assert_equal "sent", first.deliver_beep(beep)["status"]
      end
    end
    assert_equal [ second.device_token, first.device_token ], calls
    assert_equal 1, first.deliveries.muted.count
    assert_equal 1, first.deliveries.succeeded.count
  end

  private
    def stub_apns_push!(callable)
      singleton = ApnsClient.singleton_class
      singleton.alias_method :__orig_push!, :push!
      singleton.define_method(:push!) { |**kwargs| callable.call(**kwargs) }
      yield
    ensure
      singleton.alias_method :push!, :__orig_push!
      singleton.remove_method :__orig_push!
    end
end
