# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end

def seed_admin_user!(attributes)
  admin_user = AdminUser.find_or_initialize_by(username: attributes.fetch(:username))
  password = attributes.fetch(:password)

  admin_user.assign_attributes(
    email: attributes.fetch(:email),
    role: attributes.fetch(:role),
    status: attributes.fetch(:status),
    discarded_at: nil
  )
  admin_user.password = password
  admin_user.password_confirmation = password
  admin_user.save!

  admin_user
end

admin_password = ENV["ADMIN_PASSWORD"]

admin_seeds = if Rails.env.production?
  if admin_password.blank?
    []
  else
    [
      {
        username: ENV.fetch("ADMIN_USERNAME", "admin"),
        email: ENV.fetch("ADMIN_EMAIL", "admin@example.com"),
        password: admin_password,
        role: :super_admin,
        status: :active
      }
    ]
  end
else
  [
    {
      username: ENV.fetch("ADMIN_USERNAME", "admin"),
      email: ENV.fetch("ADMIN_EMAIL", "admin@example.com"),
      password: admin_password.presence || "password123",
      role: :super_admin,
      status: :active
    },
    {
      username: "operator",
      email: "operator@example.com",
      password: "password123",
      role: :admin,
      status: :active
    },
    {
      username: "disabled_admin",
      email: "disabled_admin@example.com",
      password: "password123",
      role: :admin,
      status: :disabled
    }
  ]
end

seeded_admin_users = admin_seeds.map { |attributes| seed_admin_user!(attributes) }

if seeded_admin_users.any?
  puts "Seeded admin users:"
  seeded_admin_users.each do |admin_user|
    puts "- #{admin_user.username} <#{admin_user.email}> #{admin_user.role}/#{admin_user.status}"
  end
else
  puts "Skipped admin user seeds. Set ADMIN_PASSWORD to create a production admin user."
end
