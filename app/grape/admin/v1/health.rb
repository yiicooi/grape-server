module Admin
  module V1
    class Health < Grape::API
      resource :health do
        desc "Admin API health check."
        route_setting :skip_admin_user_authenticate, true
        get "", jbuilder: "admin/v1/health/show" do
          {
            namespace: "admin",
            status: "ok",
            version: "v1"
          }
        end
      end
    end
  end
end
