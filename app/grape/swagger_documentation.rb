module SwaggerDocumentation
  DEFAULT_CONSUMES = [ "application/x-www-form-urlencoded" ].freeze
  DEFAULT_PRODUCES = [ "application/json" ].freeze

  def self.options(title:, description:)
    {
      api_version: "v1",
      doc_version: "1.0.0",
      mount_path: "/swagger_doc",
      consumes: DEFAULT_CONSUMES,
      produces: DEFAULT_PRODUCES,
      info: {
        title: title,
        description: description
      },
      security_definitions: security_definitions,
      security: security
    }
  end

  def self.security_definitions
    {
      bearer: {
        type: "apiKey",
        name: "Authorization",
        in: "header",
        description: "Use `Bearer <token>`."
      }
    }
  end
  private_class_method :security_definitions

  def self.security
    [
      {
        bearer: []
      }
    ]
  end
  private_class_method :security
end
