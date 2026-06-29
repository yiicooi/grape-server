module Miniapp
  module V1
    class Health < Grape::API
      resource :health do
        desc "Miniapp API health check."
        get "", jbuilder: "miniapp/v1/health/show" do
          {
            namespace: "miniapp",
            status: "ok",
            version: "v1"
          }
        end
      end
    end
  end
end
