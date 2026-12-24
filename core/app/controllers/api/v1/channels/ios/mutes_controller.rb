class Api::V1::Channels::Ios::MutesController < Api::V1::Channels::Ios::BaseController
  def index
    @mutes = Channel::IosMutes.new(@current_channel).active
  end

  def update
    save_mute(params.require(:expires_at).to_s)
  end

  def destroy
    save_mute(nil)
  end

  private
    def save_mute(expiry)
      Channel::IosMutes.new(@current_channel).set(params[:id], expiry)
      head :no_content
    rescue ArgumentError
      head :unprocessable_entity
    end
end
