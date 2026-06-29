class AddDiscardedAtToAdminUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :admin_users, :discarded_at, :datetime
    add_index :admin_users, :discarded_at

    remove_index :admin_users, name: "index_admin_users_on_lower_username"
    remove_index :admin_users, name: "index_admin_users_on_lower_email"

    add_index :admin_users,
      "LOWER(username)",
      unique: true,
      where: "discarded_at IS NULL",
      name: "index_admin_users_on_kept_lower_username"
    add_index :admin_users,
      "LOWER(email)",
      unique: true,
      where: "discarded_at IS NULL",
      name: "index_admin_users_on_kept_lower_email"
  end
end
