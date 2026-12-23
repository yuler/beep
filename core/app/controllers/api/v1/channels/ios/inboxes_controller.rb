class Api::V1::Channels::Ios::InboxesController < Api::V1::Channels::Ios::BaseController
  def show
    return head :bad_request if params[:before] && params[:after]

    limit = (params[:limit].presence || 50).to_i.clamp(1, 100)
    scope = @current_channel.deliveries
    if params[:after]
      @deliveries = seek(scope, :updated_at, :gt, params[:after]).order(:updated_at, :id).limit(limit + 1).to_a
      @has_more = @deliveries.size > limit
      @deliveries.pop if @has_more
      @after = cursor(@deliveries.last, :updated_at) || params[:after]
    else
      # Capture the watermark before reading history. Concurrent writes replay on the next delta.
      if params[:before]
        scope = seek(scope, :created_at, :lt, params[:before])
      else
        @after = cursor(scope.order(updated_at: :desc, id: :desc).first, :updated_at) || "start"
      end
      @deliveries = scope.order(created_at: :desc, id: :desc).limit(limit + 1).to_a
      @has_more = @deliveries.size > limit
      @deliveries.pop if @has_more
      @before = cursor(@deliveries.last, :created_at) if @has_more
    end
    render :show
  rescue ArgumentError
    head :bad_request
  end

  private
    def cursor(record, column)
      return unless record
      Base64.urlsafe_encode64([ column, record.public_send(column).iso8601(6), record.id ].join("|"), padding: false)
    end

    def seek(scope, column, operator, token)
      return scope if column == :updated_at && token == "start"
      raise ArgumentError unless token.is_a?(String) && token.bytesize <= 200
      key, timestamp, id = Base64.urlsafe_decode64(token).split("|")
      raise ArgumentError unless key == column.to_s && id&.match?(/\A[0-9a-z]{25}\z/)

      time = Time.iso8601(timestamp)
      table = Channel::Delivery.arel_table
      field = table[column]
      scope.where(field.public_send(operator, time).or(field.eq(time).and(table[:id].public_send(operator, id))))
    end
end
