class Api::V1::Channels::Ios::ConnectionsController < Api::V1::Channels::Ios::BaseController
  def destroy
    @current_channel.destroy!
    head :no_content
  end
end
