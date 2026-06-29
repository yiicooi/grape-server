class CreateAdminUsers < ActiveRecord::Migration[8.1]
  def change
    create_table :admin_users do |t|
      t.string :username, null: false
      t.string :email, null: false
      t.string :password_digest, null: false
      t.integer :role, null: false, default: 0
      t.integer :status, null: false, default: 1
      t.datetime :last_sign_in_at

      t.timestamps
    end

    add_index :admin_users, "LOWER(username)", unique: true, name: "index_admin_users_on_lower_username"
    add_index :admin_users, "LOWER(email)", unique: true, name: "index_admin_users_on_lower_email"
  end
end
