module Admin
  module V1
    class Auth < Grape::API
      resource :auth do
        desc "Issue a JWT for admin API access."
        params do
          requires :username,
            type: String,
            desc: "Admin username or email."
          requires :password,
            type: String,
            desc: "Admin password."
        end
        route_setting :skip_admin_user_authenticate, true
        post :login, jbuilder: "admin/v1/auth/login" do
          admin_user = AdminUser.find_for_authentication(params[:username])

          unless admin_user&.active? && admin_user.authenticate(params[:password])
            error!({ error: "unauthorized", message: "Invalid username or password" }, 401)
          end

          status 200

          expires_at = 24.hours.from_now
          token = encode_token({ sub: admin_user.id, scope: "admin" }, expires_at)
          admin_user.update!(last_sign_in_at: Time.current)

          {
            admin_user: admin_user,
            expires_at: expires_at,
            token: token
          }
        end
      end
    end
  end
end
