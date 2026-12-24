class Api::V1::Channels::Ios::DeviceTokensController < Api::V1::Channels::Ios::BaseController
  def create
    token = params.require(:device_token).to_s.strip
    # Always merge with the latest settings on this authenticated channel.
    # Token rotation must not redirect the registration or overwrite a concurrent mute.
    @current_channel.with_lock do
      settings = {
        "device_token" => token,
        "apns_environment" => params[:apns_environment].presence || @current_channel.apns_environment || Channel::Handlers::Ios.default_environment,
        "app_version" => params[:app_version],
        "system_version" => params[:system_version]
      }.compact
      @current_channel.update!(config: @current_channel.config.merge(settings))
    end
    @channel = @current_channel
    @current_channel.touch_last_seen
    render :create, status: :ok
  rescue ActiveRecord::RecordInvalid => error
    render_json_error(
      status: :unprocessable_entity,
      message: error.record.errors.full_messages.to_sentence,
      code: "VALIDATION_ERROR"
    )
  rescue ArgumentError => error
    render_json_error(status: :unprocessable_entity, message: error.message, code: "VALIDATION_ERROR")
  end
end
