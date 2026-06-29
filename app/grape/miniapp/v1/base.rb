require "grape-swagger"

module Miniapp
  module V1
    class Base < Grape::API
      version "v1", using: :path
      prefix :miniapp

      mount Health

      add_swagger_documentation(
        SwaggerDocumentation.options(
          title: "Miniapp API",
          description: "Miniapp API endpoints."
        )
      )
    end
  end
end
