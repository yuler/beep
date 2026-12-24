json.has_more @has_more
json.before @before
json.after @after
json.deliveries @deliveries do |delivery|
  json.id delivery.id
  json.status delivery.payload["error"] == "result_unknown" ? "unknown" : delivery.status
  json.created_at delivery.created_at
  json.expires_at delivery.expires_at
  json.event delivery.payload["event"]
  json.title delivery.payload["title"]
  json.body delivery.payload["body"]
  json.body_markdown delivery.payload["body_markdown"]
  json.source_type delivery.payload["source_type"]
  json.source_id delivery.payload["source_id"]
  json.source_name delivery.payload["source_name"]
  json.beep_id delivery.payload["beep_id"]
  json.url delivery.payload["url"]
  json.payload delivery.payload
end
