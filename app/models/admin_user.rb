class AdminUser < ApplicationRecord
  include Discard::Model

  has_secure_password

  enum :role, { admin: 0, super_admin: 1 }, default: :admin
  enum :status, { disabled: 0, active: 1 }, default: :active

  before_validation :normalize_login_fields

  validates :username, presence: true, uniqueness: { case_sensitive: false, conditions: -> { kept } }
  validates :email, presence: true, uniqueness: { case_sensitive: false, conditions: -> { kept } }
  validates :password, length: { minimum: 8 }, allow_nil: true

  def self.find_for_authentication(login)
    normalized_login = login.to_s.strip.downcase

    kept.where(
      "LOWER(username) = :login OR LOWER(email) = :login",
      login: normalized_login
    ).first
  end

  private

  def normalize_login_fields
    self.username = username.to_s.strip.downcase if username.present?
    self.email = email.to_s.strip.downcase if email.present?
  end
end
