require "grape-swagger"

class Api < Grape::API
  format :json
  formatter :json, JbuilderFormatter

  rescue_from Grape::Exceptions::ValidationErrors do |error|
    error!({ error: "validation_error", message: error.message }, 400)
  end

  rescue_from :all do |error|
    raise error if Rails.env.development? || Rails.env.test?

    error!({ error: "internal_server_error", message: "Internal server error" }, 500)
  end

  mount Admin::V1::Base
  mount Miniapp::V1::Base

  add_swagger_documentation(
    SwaggerDocumentation.options(
      title: "Grape Server API",
      description: "Rails API powered by Grape, JWT, PostgreSQL, and Jbuilder."
    )
  )
end
