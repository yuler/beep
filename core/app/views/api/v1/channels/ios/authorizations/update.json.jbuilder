json.status @auth.status
json.channel do
  json.id @channel.id
  json.name @channel.name
  json.kind @channel.kind
  json.status @channel.status
end
