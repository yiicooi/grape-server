json.partial! "common/response_status"

json.data do
  json.status status
  json.namespace namespace
  json.version version
end
