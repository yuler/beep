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

      delivery = channel.deliveries.create!(
        beep_run: run,
        payload: payload,
        expires_at: expires,
        status: "pending"
      )

      send_apns!(
        channel,
        title: beep.title,
        body: beep.body_text.presence || beep.title,
        data: {
          "event" => "beep.fired",
          "beep_id" => beep.id,
          "delivery_id" => delivery.id,
          "url" => beep.web_url
        }
      )

      delivery.succeed!
      { "channel_id" => channel.id, "channel_name" => channel.name, "delivery_id" => delivery.id, "status" => "sent" }
    rescue ApnsClient::BadDeviceToken
      delivery&.fail!("bad_device_token")
      channel.update!(status: :disabled)
      { "channel_id" => channel.id, "channel_name" => channel.name, "status" => "expired", "error" => "BadDeviceToken" }
    rescue StandardError => error
      delivery&.fail!(error.class.name)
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

      send_apns!(
        channel,
        title: payload["title"],
        body: payload["body"],
        data: {
          "event" => "channel.test",
          "delivery_id" => delivery.id,
          "url" => payload["url"]
        }
      )
      delivery.succeed!
      true
    rescue ApnsClient::BadDeviceToken
      delivery&.fail!("bad_device_token")
      channel.update!(status: :disabled)
      raise
    rescue StandardError
      delivery&.fail!($!.class.name)
      raise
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
