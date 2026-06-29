json.partial! "common/response_status"

json.data do
  json.token token
  json.token_type "Bearer"
  json.expires_at expires_at
  json.admin_user do
    json.id admin_user.id
    json.username admin_user.username
    json.email admin_user.email
    json.role admin_user.role
    json.status admin_user.status
  end
end
