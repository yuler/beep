class Channel::Handlers::Ios < Channel::Handlers::Base
  DEVICE_TOKEN_FORMAT = /\A[0-9a-fA-F]{64,}\z/

  class << self
    def deliver_beep(channel, beep, run: nil)
      expires = (run&.scheduled_for || Time.current) + Channel::Delivery::DEFAULT_TTL
      payload = {
        "id" => run&.id,
        "event" => "beep.fired",
        "source" => beep.source_slug,
        "source_type" => beep.source_type,
        "source_id" => beep.source_id,
        "source_name" => beep.source_type == "Beeper" ? beep.source&.title : beep.source&.name,
        "intent" => beep.intent,
        "beep_id" => beep.id,
        "title" => beep.title,
        "body" => beep.body_text,
        "body_markdown" => beep.body,
        "scheduled_for" => (run&.scheduled_for || Time.current).iso8601,
        "expires_at" => expires.iso8601,
        "metadata" => beep.metadata || {},
        "url" => beep.web_url
      }

      delivery = channel.with_lock do
        existing = channel.deliveries.find_by(beep_run: run) if run
        next existing if existing

        initial = Channel::IosMutes.new(channel).muted?(payload) ? :muted : :pending
        channel.deliveries.create!(beep_run: run, payload: payload, expires_at: expires, status: initial)
      end
      status = delivery.previously_new_record? && delivery.pending? ? dispatch(delivery) : delivery.status
      status = "unknown" if delivery.payload["error"] == "result_unknown"
      status = { "succeeded" => "sent", "pending" => "queued", "claimed" => "queued", "failed" => "error" }.fetch(status, status)
      { "channel_id" => channel.id, "channel_name" => channel.name, "delivery_id" => delivery.id, "status" => status }
    rescue StandardError => error
      { "channel_id" => channel.id, "channel_name" => channel.name, "status" => "error", "error" => error.class.name }
    end

    def deliver_test!(channel)
      expires = Time.current + Channel::Delivery::DEFAULT_TTL
      payload = {
        "event" => "channel.test",
        "title" => "Beep",
        "body" => "This is a test notification for iOS channel #{channel.name}",
        "expires_at" => expires.iso8601,
        "url" => "/#{channel.account.slug}/settings/channels"
      }
      delivery = channel.deliveries.create!(payload: payload, expires_at: expires, status: "pending")

      dispatch(delivery, test: true)
      true
    end

    def dispatch(delivery, attempt: 0, test: false)
      channel = delivery.channel
      return "expired" unless channel.active? && delivery.claim!
      payload = delivery.payload
      if !test && Channel::IosMutes.new(channel).muted?(payload)
        delivery.update!(status: :muted)
        return "muted"
      end
      result = send_apns!(
        channel, title: payload["title"], body: payload["body"].presence || payload["title"],
        data: payload.slice("event", "beep_id", "source_id", "url").merge("delivery_id" => delivery.id, "channel_id" => channel.id)
      )
      unless result.ok?
        status = result.status.to_i
        exception = status == 429 || status >= 500 ? ApnsClient::Transient : ApnsClient::Rejected
        raise exception, "APNs rejected request (#{status})"
      end
      delivery.succeed!
      "sent"
    rescue ApnsClient::BadDeviceToken
      delivery.fail!("bad_device_token")
      channel.update!(status: :disabled)
      raise if test
      "expired"
    rescue ApnsClient::Transient => error
      delay = [ 15.seconds, 1.minute, 5.minutes ][attempt]
      if !test && delay && delay.from_now < delivery.expires_at
        delivery.reload.update!(status: :pending, claimed_at: nil)
        RetryIosDeliveryJob.set(wait: delay).perform_later(delivery.id, attempt + 1)
        "queued"
      else
        delivery.fail!(error.message)
        raise if test
        "error"
      end
    rescue ApnsClient::Unknown
      delivery.fail!("result_unknown")
      raise if test
      "unknown"
    rescue StandardError => error
      delivery.fail!(error.is_a?(ApnsClient::Rejected) ? error.message : error.class.name)
      raise if test
      "error"
    end

    def validate_config(channel)
      token = channel.device_token.to_s
      if token.blank?
        # Pairing creates the channel before the app registers an APNs token.
        return
      end

      unless token.match?(DEVICE_TOKEN_FORMAT)
        channel.errors.add(:device_token, "is not a valid APNs device token")
      end

      env = channel.apns_environment.to_s
      if env.present? && !env.in?(%w[sandbox production])
        channel.errors.add(:apns_environment, "must be sandbox or production")
      end
    end

    def upsert_for!(user, attributes)
      user.with_lock do
        attrs = attributes.to_h.symbolize_keys
        token = attrs[:device_token].to_s.strip
        raise ArgumentError, "device_token is required" if token.blank?

        channel = user.channels.where(kind: :ios).for_device_token(token).first
        channel ||= attrs[:channel_id].present? ? user.channels.where(kind: :ios).find_by(id: attrs[:channel_id]) : nil

        name_val = attrs[:name].presence || channel&.name || "iOS Device"
        config_data = {
          device_token: token,
          apns_environment: attrs[:apns_environment].presence || channel&.apns_environment || default_environment,
          app_version: attrs[:app_version],
          system_version: attrs[:system_version]
        }.compact.stringify_keys

        if channel
          channel.assign_attributes(
            name: name_val,
            status: :active,
            config: channel.config.merge(config_data)
          )
        else
          channel = user.channels.new(
            account: user.account,
            kind: :ios,
            name: name_val,
            config: config_data
          )
        end

        channel.save!
        channel.touch_last_seen
        channel
      end
    end

    def default_environment
      ENV.fetch("APNS_ENVIRONMENT", Rails.env.production? ? "production" : "sandbox")
    end

    private
      def send_apns!(channel, title:, body:, data: {})
        raise ApnsClient::ConfigurationError, "iOS channel has no device token" if channel.device_token.blank?

        ApnsClient.push!(
          device_token: channel.device_token,
          title: title,
          body: body,
          data: data,
          environment: channel.apns_environment
        )
      end
  end
end
