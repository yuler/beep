class RetryIosDeliveryJob < ApplicationJob
  def perform(id, attempt)
    delivery = Channel::Delivery.find_by(id: id)
    Channel::Handlers::Ios.dispatch(delivery, attempt: attempt) if delivery&.pending? && delivery.channel.ios?
  end
end
