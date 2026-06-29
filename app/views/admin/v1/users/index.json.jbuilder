json.partial! "common/response_status", message: local_assigns[:message]

json.data do
  json.array! admin_users do |admin_user|
    json.partial! "admin/v1/users/user", admin_user: admin_user
  end
end

json.page do
  json.partial! "common/page", page: page
end
