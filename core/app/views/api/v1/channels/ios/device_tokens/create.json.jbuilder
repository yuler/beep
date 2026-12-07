json.channel do
  json.id @channel.id
  json.name @channel.name
  json.kind @channel.kind
  json.status @channel.status
  json.last_seen_at @channel.last_seen_at
  json.device_token_registered @channel.device_token.present?
end
