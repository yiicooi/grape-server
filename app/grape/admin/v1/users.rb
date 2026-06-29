module Admin
  module V1
    class Users < Grape::API
      helpers do
        def admin_user_params
          declared(params, include_missing: false).slice(
            :username,
            :email,
            :password,
            :password_confirmation,
            :role,
            :status
          )
        end

        def find_admin_user!
          AdminUser.kept.find_by(id: params[:id]) ||
            error!({ error: "not_found", message: "Admin user not found" }, 404)
        end
      end

      resource :users do
        desc "List admin users."
        params do
          optional :page, type: Integer, default: 1, values: (1..)
          optional :per_page, type: Integer, default: 20, values: 1..100
        end
        get "", jbuilder: "admin/v1/users/index" do
          pagy, admin_users = paginate(
            AdminUser.kept.order(id: :desc),
            page: params[:page],
            limit: params[:per_page]
          )

          {
            admin_users: admin_users,
            page: pagy_metadata(pagy)
          }
        end

        desc "Create an admin user."
        params do
          requires :username, type: String, desc: "Admin username."
          requires :email, type: String, desc: "Admin email."
          requires :password, type: String, desc: "Admin password."
          optional :password_confirmation, type: String, desc: "Password confirmation."
          optional :role, type: String, values: AdminUser.roles.keys, desc: "Admin role."
          optional :status, type: String, values: AdminUser.statuses.keys, desc: "Admin status."
        end
        post "", jbuilder: "admin/v1/users/show" do
          admin_user = AdminUser.create!(admin_user_params)
          status 201

          { admin_user: admin_user, message: "创建成功!" }
        end

        route_param :id, type: Integer do
          desc "Show an admin user."
          get "", jbuilder: "admin/v1/users/show" do
            { admin_user: find_admin_user! }
          end

          desc "Update an admin user."
          params do
            optional :username, type: String, desc: "Admin username."
            optional :email, type: String, desc: "Admin email."
            optional :password, type: String, desc: "Admin password."
            optional :password_confirmation, type: String, desc: "Password confirmation."
            optional :role, type: String, values: AdminUser.roles.keys, desc: "Admin role."
            optional :status, type: String, values: AdminUser.statuses.keys, desc: "Admin status."
          end
          put "", jbuilder: "admin/v1/users/show" do
            admin_user = find_admin_user!
            admin_user.update!(admin_user_params)

            { admin_user: admin_user, message: "修改成功!" }
          end

          desc "Soft delete an admin user."
          delete "", jbuilder: "admin/v1/users/show" do
            admin_user = find_admin_user!
            admin_user.discard!

            { admin_user: admin_user, message: "删除成功!" }
          end
        end
      end
    end
  end
end
