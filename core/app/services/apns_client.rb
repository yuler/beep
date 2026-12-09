# frozen_string_literal: true

# Thin wrapper around Apnotic for token-authenticated APNs pushes.
# Credentials come from ENV (see .env.example). Never log the .p8 contents.
class ApnsClient
  class Error < StandardError; end
  class BadDeviceToken < Error; end
  class ConfigurationError < Error; end

  Response = Struct.new(:ok?, :status, :body, :apns_id, keyword_init: true)

  class << self
    def push!(device_token:, title:, body:, data: {}, environment: nil)
      new(environment: environment).push!(
        device_token: device_token,
        title: title,
        body: body,
        data: data
      )
    end
  end

  def initialize(environment: nil)
    @environment = (environment.presence || default_environment).to_s
  end

  def push!(device_token:, title:, body:, data: {})
    raise ConfigurationError, "APNs is not configured" unless configured?
    raise ArgumentError, "device_token is required" if device_token.blank?

    connection = build_connection
    notification = Apnotic::Notification.new(device_token)
    notification.topic = topic
    notification.alert = { "title" => title.to_s, "body" => body.to_s }
    notification.sound = "default"
    notification.mutable_content = false
    notification.custom_payload = { "data" => data } if data.present?

    response = connection.push(notification)
    connection.close

    raise Error, "APNs returned no response" if response.nil?

    result = Response.new(
      ok?: response.ok?,
      status: response.status,
      body: response.body,
      apns_id: response.headers && response.headers["apns-id"]
    )

    if !result.ok? && bad_device_token?(result)
      raise BadDeviceToken, "APNs rejected device token (#{result.status})"
    end

    result
  end

  def configured?
    key_id.present? && team_id.present? && topic.present? && private_key.present?
  end

  private
    def build_connection
      options = {
        auth_method: :token,
        cert_path: StringIO.new(private_key),
        key_id: key_id,
        team_id: team_id
      }

      if sandbox?
        Apnotic::Connection.development(options)
      else
        Apnotic::Connection.new(options)
      end
    end

    def sandbox?
      @environment != "production"
    end

    def default_environment
      ENV.fetch("APNS_ENVIRONMENT", Rails.env.production? ? "production" : "sandbox")
    end

    def key_id
      ENV["APNS_KEY_ID"].presence
    end

    def team_id
      ENV["APNS_TEAM_ID"].presence
    end

    def topic
      ENV["APNS_TOPIC"].presence || ENV["APNS_BUNDLE_ID"].presence || "cc.yuler.beep"
    end

    def private_key
      raw = ENV["APNS_KEY_P8"].presence || ENV["APNS_KEY_BASE64"].presence
      return File.read(ENV["APNS_KEY_PATH"]) if ENV["APNS_KEY_PATH"].present? && File.readable?(ENV["APNS_KEY_PATH"])
      return nil if raw.blank?

      if raw.include?("BEGIN PRIVATE KEY")
        raw.gsub("\\n", "\n")
      else
        Base64.decode64(raw)
      end
    end

    def bad_device_token?(result)
      reason = result.body.is_a?(Hash) ? result.body["reason"].to_s : result.body.to_s
      reason.in?(%w[BadDeviceToken Unregistered DeviceTokenNotForTopic ExpiredToken]) ||
        result.status.to_i == 410
    end
end
