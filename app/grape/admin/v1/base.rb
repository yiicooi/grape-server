require "grape-swagger"

module Admin
  module V1
    class Base < Grape::API
      version "v1", using: :path
      prefix :admin

      helpers Helpers::Authentication
      helpers Helpers::Pagination

      before do
        authenticate! unless skip_admin_user_authenticate?
      end

      mount Health
      mount Auth
      mount Users

      resource :profile do
        desc "Return the authenticated token payload."
        get :me, jbuilder: "admin/v1/profile/me" do
          {
            admin_user: current_admin_user,
            payload: current_payload
          }
        end
      end

      add_swagger_documentation(
        SwaggerDocumentation.options(
          title: "Admin API",
          description: "Admin API endpoints."
        )
      )
    end
  end
end
