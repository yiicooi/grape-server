json.partial! "common/response_status", message: local_assigns[:message]

json.data do
  json.partial! "admin/v1/users/user", admin_user: admin_user
end
