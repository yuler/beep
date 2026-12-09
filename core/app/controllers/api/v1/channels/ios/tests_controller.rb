class Api::V1::Channels::Ios::TestsController < Api::V1::Channels::Ios::BaseController
  def create
    @current_channel.deliver_test!
    head :no_content
  end
end
