class Channel::IosMutes
  def initialize(channel)
    @channel = channel
  end

  def active
    @channel.config.fetch("source_mutes", {}).select do |_, expiry|
      expiry == "forever" || Time.iso8601(expiry).future?
    end
  end

  def muted?(payload)
    key = if payload["source_id"] && payload["source_type"]
      "#{payload["source_type"]}:#{payload["source_id"]}"
    else
      payload["beep_id"]
    end
    active.key?(key)
  end

  def set(key, expiry)
    raise ArgumentError unless key.match?(/\A(?:(?:Beeper|Runner::Job):)?[0-9a-z]{25}\z/)
    if expiry && expiry != "forever"
      time = Time.iso8601(expiry)
      raise ArgumentError unless time.future? && time <= 2.days.from_now

      expiry = time.utc.iso8601
    end
    @channel.with_lock do
      entries = active
      if expiry
        entries[key] = expiry
      else
        entries.delete(key)
      end
      @channel.update!(config: @channel.config.merge("source_mutes" => entries))
    end
  end
end
