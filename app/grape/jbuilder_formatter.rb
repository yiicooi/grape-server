class JbuilderFormatter
  def self.call(object, env)
    template = jbuilder_template(env)
    return Grape::Formatter::Json.call(object, env) unless template

    ApplicationController.render(
      template: template,
      formats: [ :json ],
      handlers: [ :jbuilder ],
      locals: locals_for(object)
    )
  end

  def self.jbuilder_template(env)
    route = env.dig(Grape::Env::GRAPE_ROUTING_ARGS, :route_info)

    route&.options&.dig(:jbuilder)
  end
  private_class_method :jbuilder_template

  def self.locals_for(object)
    return {} if object.nil?
    return object.to_hash.symbolize_keys if object.respond_to?(:to_hash)

    { object: object }
  end
  private_class_method :locals_for
end
