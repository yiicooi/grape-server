GrapeSwaggerRails.options.app_name = "Grape Server API"
GrapeSwaggerRails.options.url = nil
GrapeSwaggerRails.options.urls = [
  { name: "All", url: "/api/swagger_doc", default: true },
  { name: "Admin", url: "/api/admin/v1/swagger_doc" },
  { name: "Miniapp", url: "/api/miniapp/v1/swagger_doc" }
]
GrapeSwaggerRails.options.validator_url = nil
GrapeSwaggerRails.options.doc_expansion = "list"
GrapeSwaggerRails.options.swagger_ui_config = {
  displayRequestDuration: true,
  persistAuthorization: true
}
