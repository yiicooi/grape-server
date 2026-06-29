json.partial! "common/response_status"

json.data do
  json.id admin_user.id
  json.username admin_user.username
  json.email admin_user.email
  json.role admin_user.role
  json.status admin_user.status
  json.scope payload["scope"]
  json.expires_at Time.zone.at(payload["exp"])
end
