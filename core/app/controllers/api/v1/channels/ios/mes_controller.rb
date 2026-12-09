class Api::V1::Channels::Ios::MesController < Api::V1::Channels::Ios::BaseController
  def show
    @channel = @current_channel
    render :show
  end
end
