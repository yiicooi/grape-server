require "test_helper"

class AdminV1ApiTest < ActionDispatch::IntegrationTest
  setup do
    @admin_user = AdminUser.create!(
      username: "admin",
      email: "admin@example.com",
      password: "password123",
      password_confirmation: "password123"
    )
  end

  test "health endpoint responds with admin v1 status" do
    get "/api/admin/v1/health"

    assert_response :success
    assert_equal 200, response.parsed_body["code"]
    assert_equal "操作成功!", response.parsed_body["message"]
    assert_equal "ok", response.parsed_body.dig("data", "status")
    assert_equal "admin", response.parsed_body.dig("data", "namespace")
    assert_equal "v1", response.parsed_body.dig("data", "version")
  end

  test "swagger documentation json is available" do
    get "/api/swagger_doc"

    assert_response :success
    assert_equal "Grape Server API", response.parsed_body.dig("info", "title")
    assert_includes response.parsed_body.fetch("paths").keys, "/admin/v1/auth/login"
    assert_includes response.parsed_body.fetch("paths").keys, "/miniapp/v1/health"
  end

  test "admin swagger documentation json is available" do
    get "/api/admin/v1/swagger_doc"

    assert_response :success
    assert_equal "Admin API", response.parsed_body.dig("info", "title")
    assert_includes response.parsed_body.fetch("paths").keys, "/admin/v1/auth/login"
    assert_includes response.parsed_body.fetch("paths").keys, "/admin/v1/users"
    assert_includes response.parsed_body.fetch("paths").keys, "/admin/v1/users/{id}"
    login_params = response.parsed_body.dig("paths", "/admin/v1/auth/login", "post", "parameters")

    assert_equal [ "formData" ], login_params.pluck("in").uniq
    assert_equal [ "username", "password" ], login_params.pluck("name")
  end

  test "swagger ui page is available" do
    get "/swagger"

    assert_response :success
    assert_includes response.body, "/api/swagger_doc"
    assert_includes response.body, "/api/admin/v1/swagger_doc"
    assert_includes response.body, "/api/miniapp/v1/swagger_doc"
    assert_match %r{/assets/grape_swagger_rails/index-[^"]+\.js}, response.body
    assert_match %r{/assets/grape_swagger_rails/index-[^"]+\.css}, response.body
  end

  test "login issues a token accepted by protected endpoints" do
    post "/api/admin/v1/auth/login",
      params: { username: "admin", password: "password123" }.to_json,
      headers: { "CONTENT_TYPE" => "application/json" }

    assert_response :success

    token = response.parsed_body.dig("data", "token")
    assert_predicate token, :present?

    get "/api/admin/v1/profile/me",
      headers: { "Authorization" => "Bearer #{token}" }

    assert_response :success
    assert_equal @admin_user.id, response.parsed_body.dig("data", "id")
    assert_equal "admin", response.parsed_body.dig("data", "username")
    assert_equal "admin", response.parsed_body.dig("data", "scope")
  end

  test "login accepts form encoded params for swagger try it out" do
    post "/api/admin/v1/auth/login",
      params: { username: "admin", password: "password123" }

    assert_response :success
    assert_predicate response.parsed_body.dig("data", "token"), :present?
  end

  test "login rejects invalid credentials" do
    post "/api/admin/v1/auth/login",
      params: { username: "admin", password: "wrong-password" }.to_json,
      headers: { "CONTENT_TYPE" => "application/json" }

    assert_response :unauthorized
    assert_equal "unauthorized", response.parsed_body["error"]
  end

  test "protected endpoints require a bearer token" do
    get "/api/admin/v1/profile/me"

    assert_response :unauthorized
    assert_equal "unauthorized", response.parsed_body["error"]
  end

  test "admin users require a bearer token" do
    get "/api/admin/v1/users"

    assert_response :unauthorized
    assert_equal "unauthorized", response.parsed_body["error"]
  end

  test "admin users crud soft deletes with discard" do
    token = login_token

    get "/api/admin/v1/users",
      headers: { "Authorization" => "Bearer #{token}" }

    assert_response :success
    assert_includes response.parsed_body["data"].pluck("id"), @admin_user.id

    post "/api/admin/v1/users",
      params: {
        username: "operator",
        email: "operator@example.com",
        password: "password123",
        password_confirmation: "password123",
        role: "admin",
        status: "active"
      }.to_json,
      headers: json_auth_headers(token)

    assert_response :created
    created_id = response.parsed_body.dig("data", "id")
    assert_equal "operator", response.parsed_body.dig("data", "username")
    assert_nil response.parsed_body.dig("data", "discarded_at")

    put "/api/admin/v1/users/#{created_id}",
      params: {
        email: "updated_operator@example.com",
        status: "disabled"
      }.to_json,
      headers: json_auth_headers(token)

    assert_response :success
    assert_equal "updated_operator@example.com", response.parsed_body.dig("data", "email")
    assert_equal "disabled", response.parsed_body.dig("data", "status")

    delete "/api/admin/v1/users/#{created_id}",
      headers: { "Authorization" => "Bearer #{token}" }

    assert_response :success
    assert_predicate AdminUser.find(created_id), :discarded?
    assert_predicate response.parsed_body.dig("data", "discarded_at"), :present?

    get "/api/admin/v1/users/#{created_id}",
      headers: { "Authorization" => "Bearer #{token}" }

    assert_response :not_found
  end

  private

  def login_token
    post "/api/admin/v1/auth/login",
      params: { username: "admin", password: "password123" }.to_json,
      headers: { "CONTENT_TYPE" => "application/json" }

    response.parsed_body.dig("data", "token")
  end

  def json_auth_headers(token)
    {
      "Authorization" => "Bearer #{token}",
      "CONTENT_TYPE" => "application/json"
    }
  end
end
