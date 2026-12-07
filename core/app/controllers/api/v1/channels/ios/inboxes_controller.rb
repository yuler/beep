class Api::V1::Channels::Ios::InboxesController < Api::V1::Channels::Ios::BaseController
  def show
    limit = [ [ params[:limit].to_i, 1 ].max, 100 ].min
    limit = 50 if params[:limit].blank?
    @deliveries = @current_channel.deliveries.order(created_at: :desc).limit(limit)
    render :show
  end
end
