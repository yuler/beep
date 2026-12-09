class Api::V1::Channels::Ios::DeviceTokensController < Api::V1::Channels::Ios::BaseController
  def create
    token = params.require(:device_token).to_s.strip
    attrs = {
      device_token: token,
      apns_environment: params[:apns_environment],
      app_version: params[:app_version],
      system_version: params[:system_version],
      name: params[:channel_name],
      channel_id: @current_channel.id
    }

    # Upsert may move the token onto another ios channel for the same user;
    # prefer updating the current channel in place when tokens match / are blank.
    if @current_channel.device_token.blank? || @current_channel.device_token == token
      @current_channel.assign_attributes(
        name: attrs[:name].presence || @current_channel.name,
        status: :active,
        config: @current_channel.config.merge(
          {
            "device_token" => token,
            "apns_environment" => attrs[:apns_environment].presence || @current_channel.apns_environment || Channel::Handlers::Ios.default_environment,
            "app_version" => attrs[:app_version],
            "system_version" => attrs[:system_version]
          }.compact
        )
      )
      @current_channel.save!
      @channel = @current_channel
    else
      @channel = Channel.upsert_ios_for!(@current_channel.user, attrs)
      # If upsert landed on a different row, retire the empty/old pairing row.
      if @channel.id != @current_channel.id && @current_channel.device_token.blank?
        @current_channel.destroy!
      end
    end

    @current_channel = @channel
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
