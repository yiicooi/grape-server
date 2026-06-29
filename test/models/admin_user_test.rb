require "test_helper"

class AdminUserTest < ActiveSupport::TestCase
  test "normalizes username and email" do
    admin_user = AdminUser.create!(
      username: " Admin ",
      email: " Admin@Example.COM ",
      password: "password123",
      password_confirmation: "password123"
    )

    assert_equal "admin", admin_user.username
    assert_equal "admin@example.com", admin_user.email
  end

  test "finds admin user by username or email" do
    admin_user = AdminUser.create!(
      username: "admin",
      email: "admin@example.com",
      password: "password123",
      password_confirmation: "password123"
    )

    assert_equal admin_user, AdminUser.find_for_authentication("ADMIN")
    assert_equal admin_user, AdminUser.find_for_authentication("ADMIN@EXAMPLE.COM")
  end
end
