class Api::V1::Channels::Ios::TestsController < Api::V1::Channels::Ios::BaseController
  def create
    @current_channel.deliver_test!
    head :no_content
  rescue ApnsClient::Unknown
    head :gateway_timeout
  rescue ApnsClient::Error
    head :bad_gateway
  end
end
