require "test_helper"

class MiniappV1ApiTest < ActionDispatch::IntegrationTest
  test "health endpoint responds with miniapp v1 status" do
    get "/api/miniapp/v1/health"

    assert_response :success
    assert_equal 200, response.parsed_body["code"]
    assert_equal "操作成功!", response.parsed_body["message"]
    assert_equal "ok", response.parsed_body.dig("data", "status")
    assert_equal "miniapp", response.parsed_body.dig("data", "namespace")
    assert_equal "v1", response.parsed_body.dig("data", "version")
  end

  test "miniapp swagger documentation json is available" do
    get "/api/miniapp/v1/swagger_doc"

    assert_response :success
    assert_equal "Miniapp API", response.parsed_body.dig("info", "title")
    assert_includes response.parsed_body.fetch("paths").keys, "/miniapp/v1/health"
  end
end
