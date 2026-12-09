class Api::V1::Channels::Ios::BaseController < ActionController::API
  include ActionController::Cookies
  include Api::V1::Responses

  rescue_from ActiveRecord::RecordNotFound do |exception|
    render_json_error(status: :not_found, message: exception.message, code: "NOT_FOUND")
  end

  before_action :authenticate_ios_channel!

  private
    def authenticate_ios_channel!
      token = extract_channel_token
      if token.blank?
        render_json_error(
          status: :unauthorized,
          message: "Missing channel token",
          code: "UNAUTHORIZED"
        )
        return
      end

      @current_channel = Channel.active.ios.find_by(token: token)
      unless @current_channel
        render_json_error(
          status: :unauthorized,
          message: "Invalid channel token",
          code: "UNAUTHORIZED"
        )
        return
      end

      @current_channel.touch_last_seen
    end

    def extract_channel_token
      request.headers["X-Channel-Token"].to_s.strip.presence ||
        bearer_token
    end

    def bearer_token
      pattern = /^Bearer /
      header  = request.headers["Authorization"]
      header.gsub(pattern, "").strip if header && header.match(pattern)
    end
end
