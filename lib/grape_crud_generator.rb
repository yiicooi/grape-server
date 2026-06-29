# frozen_string_literal: true

# Generates a single-table Grape CRUD (model, API, jbuilder views) from an
# existing database table's columns.
#
# Usage via rake task:
#   bin/rails "grape:crud[Product]"
#   bin/rails "grape:crud[Product,admin,v1]"     # namespace, version
#   DRY_RUN=1 bin/rails "grape:crud[Product]"    # preview only, write nothing
#   FORCE=1 bin/rails "grape:crud[Product]"      # overwrite existing files
class GrapeCrudGenerator
  class Error < StandardError; end

  # ActiveRecord column type -> Grape param type
  GRAPE_TYPE = {
    string: "String",
    text: "String",
    citext: "String",
    uuid: "String",
    integer: "Integer",
    bigint: "Integer",
    boolean: "Boolean",
    float: "Float",
    decimal: "BigDecimal",
    datetime: "DateTime",
    date: "Date",
    time: "Time",
    json: "String",
    jsonb: "String",
    binary: "String"
  }.freeze

  RESERVED_OUTPUT = %w[id created_at updated_at discarded_at].freeze

  attr_reader :model_name, :namespace, :version, :force, :dry_run

  def initialize(model_name, namespace: "admin", version: "v1", force: false, dry_run: false)
    @model_name = model_name.to_s.classify
    @namespace = namespace.to_s
    @version = version.to_s
    @force = force
    @dry_run = dry_run
  end

  def generate
    model_class = model_name.safe_constantize
    raise Error, "Model #{model_name} is not defined. Create the model/table first." unless model_class
    unless model_class < ActiveRecord::Base
      raise Error, "#{model_name} is not an ActiveRecord model"
    end

    @model_class = model_class
    @columns = model_class.columns
    @has_discard = @columns.any? { |c| c.name == "discarded_at" }
    @has_secure_password = @columns.any? { |c| c.name == "password_digest" }
    @enums = (model_class.respond_to?(:defined_enums) ? model_class.defined_enums : {}).keys

    say "Generating CRUD for #{model_name} (table: #{model_class.table_name})"
    say "  discard: #{@has_discard} | has_secure_password: #{@has_secure_password} | enums: #{@enums.inspect}"

    generate_model
    generate_api
    generate_partial
    generate_index_view
    generate_show_view
    mount_in_base
    self
  end

  private

  # ---- names --------------------------------------------------------------

  def singular_var
    @singular_var ||= model_name.underscore
  end

  def plural_var
    @plural_var ||= singular_var.pluralize
  end

  def api_class_name
    @api_class_name ||= model_name.pluralize
  end

  def namespace_module
    @namespace_module ||= namespace.classify
  end

  def version_module
    @version_module ||= version.classify
  end

  def view_prefix
    "#{namespace}/#{version}/#{plural_var}"
  end

  # ---- columns ------------------------------------------------------------

  def editable_columns
    @editable_columns ||= @columns.reject do |c|
      RESERVED_OUTPUT.include?(c.name) || (@has_secure_password && c.name == "password_digest")
    end
  end

  def enum?(name)
    @enums.include?(name)
  end

  def params_for_slice
    editable_columns.map(&:name) + (@has_secure_password ? %w[password password_confirmation] : [])
  end

  # ---- file writers -------------------------------------------------------

  def write_file(path, content)
    if dry_run
      say "\n===== #{path} ====="
      say content
      return
    end

    if File.exist?(path) && !force
      say "  skip   #{path} (exists; use FORCE=1 to overwrite)"
      return
    end

    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, content)
    action = File.exist?(path) ? "overwrite" : "create"
    say "  #{action == "create" ? "create" : "overwrite"} #{path}"
  end

  # ---- model --------------------------------------------------------------

  def generate_model
    path = Rails.root.join("app/models/#{singular_var}.rb").to_s
    if File.exist?(path) && !force && !dry_run
      say "  skip   #{path} (model exists; not overwriting)"
      return
    end

    lines = [ "class #{model_name} < ApplicationRecord" ]
    lines << "  include Discard::Model" if @has_discard
    lines << "  has_secure_password" if @has_secure_password
    editable_columns.each do |col|
      next unless %i[integer bigint].include?(col.type) && !enum?(col.name)
      lines << "  # enum :#{col.name}, { value_a: 0, value_b: 1 } # TODO: define enum values"
    end
    lines << "end"
    write_file(path, lines.join("\n") + "\n")
  end

  # ---- params blocks ------------------------------------------------------

  def param_line(col, required, indent:)
    pad = " " * indent
    keyword = required ? "requires" : "optional"
    desc = "#{col.name.humanize}."
    if enum?(col.name)
      "#{pad}#{keyword} :#{col.name}, type: String, values: #{model_name}.#{col.name.pluralize}.keys, desc: \"#{desc}\""
    else
      type = GRAPE_TYPE[col.type] || "String"
      "#{pad}#{keyword} :#{col.name}, type: #{type}, desc: \"#{desc}\""
    end
  end

  def build_params_block(required:, indent:)
    pad = " " * indent
    lines = editable_columns.map do |col|
      required_now = required ? (!col.null && col.default.nil?) : false
      param_line(col, required_now, indent: indent)
    end
    if @has_secure_password
      pw_kw = required ? "requires" : "optional"
      lines << "#{pad}#{pw_kw} :password, type: String, desc: \"Password.\""
      lines << "#{pad}optional :password_confirmation, type: String, desc: \"Password confirmation.\""
    end
    lines.join("\n")
  end

  # ---- api ----------------------------------------------------------------

  def generate_api
    create_params = build_params_block(required: true, indent: 10)
    update_params = build_params_block(required: false, indent: 12)
    slice_args = params_for_slice.map { |n| ":#{n}" }.join(",\n            ")
    find_scope = @has_discard ? "#{model_name}.kept" : model_name
    delete_line = @has_discard ? "#{singular_var}.discard!" : "#{singular_var}.destroy!"
    delete_desc = @has_discard ? "Soft delete a #{singular_var}." : "Delete a #{singular_var}."

    content = <<~RUBY
      module #{namespace_module}
        module #{version_module}
          class #{api_class_name} < Grape::API
            helpers do
              def #{singular_var}_params
                declared(params, include_missing: false).slice(
                  #{slice_args}
                )
              end

              def find_#{singular_var}!
                #{find_scope}.find_by(id: params[:id]) ||
                  error!({ error: "not_found", message: "#{model_name} not found" }, 404)
              end
            end

            resource :#{plural_var} do
              desc "List #{plural_var}."
              params do
                optional :page, type: Integer, default: 1, values: (1..)
                optional :per_page, type: Integer, default: 20, values: 1..100
              end
              get "", jbuilder: "#{view_prefix}/index" do
                pagy, #{plural_var} = paginate(
                  #{find_scope}.order(id: :desc),
                  page: params[:page],
                  limit: params[:per_page]
                )

                {
                  #{plural_var}: #{plural_var},
                  page: pagy_metadata(pagy)
                }
              end

              desc "Create a #{singular_var}."
              params do
      #{create_params}
              end
              post "", jbuilder: "#{view_prefix}/show" do
                #{singular_var} = #{model_name}.create!(#{singular_var}_params)
                status 201

                { #{singular_var}: #{singular_var}, message: "创建成功!" }
              end

              route_param :id, type: Integer do
                desc "Show a #{singular_var}."
                get "", jbuilder: "#{view_prefix}/show" do
                  { #{singular_var}: find_#{singular_var}! }
                end

                desc "Update a #{singular_var}."
                params do
      #{update_params}
                end
                put "", jbuilder: "#{view_prefix}/show" do
                  #{singular_var} = find_#{singular_var}!
                  #{singular_var}.update!(#{singular_var}_params)

                  { #{singular_var}: #{singular_var}, message: "修改成功!" }
                end

                desc "#{delete_desc}"
                delete "", jbuilder: "#{view_prefix}/show" do
                  #{singular_var} = find_#{singular_var}!
                  #{delete_line}

                  { #{singular_var}: #{singular_var}, message: "删除成功!" }
                end
              end
            end
          end
        end
      end
    RUBY
    write_file(api_path, content)
  end

  def api_path
    Rails.root.join("app/grape/#{namespace}/#{version}/#{plural_var}.rb").to_s
  end

  # ---- views --------------------------------------------------------------

  def generate_partial
    fields = @columns.reject { |c| @has_secure_password && c.name == "password_digest" }
    body = fields.map { |c| "json.#{c.name} #{singular_var}.#{c.name}" }.join("\n")
    write_file(view_path("_#{singular_var}.json.jbuilder"), "#{body}\n")
  end

  def generate_index_view
    content = <<~JBUILDER
      json.partial! "common/response_status", message: local_assigns[:message]

      json.data do
        json.array! #{plural_var} do |#{singular_var}|
          json.partial! "#{view_prefix}/#{singular_var}", #{singular_var}: #{singular_var}
        end
      end

      json.page do
        json.partial! "common/page", page: page
      end
    JBUILDER
    write_file(view_path("index.json.jbuilder"), content)
  end

  def generate_show_view
    content = <<~JBUILDER
      json.partial! "common/response_status", message: local_assigns[:message]

      json.data do
        json.partial! "#{view_prefix}/#{singular_var}", #{singular_var}: #{singular_var}
      end
    JBUILDER
    write_file(view_path("show.json.jbuilder"), content)
  end

  def view_path(file)
    Rails.root.join("app/views/#{view_prefix}/#{file}").to_s
  end

  # ---- base.rb mounting ---------------------------------------------------

  def mount_in_base
    base_path = Rails.root.join("app/grape/#{namespace}/#{version}/base.rb").to_s
    unless File.exist?(base_path)
      say "  skip mount: #{base_path} not found. Add `mount #{api_class_name}` manually."
      return
    end

    source = File.read(base_path)
    if source.match?(/^\s*mount\s+#{api_class_name}\b/)
      say "  skip mount: #{api_class_name} already mounted in #{base_path}"
      return
    end

    if dry_run
      say "\n===== mount into #{base_path} ====="
      say "Add the following line among the other mounts:"
      say "      mount #{api_class_name}"
      return
    end

    lines = source.lines.to_a
    last_mount_idx = lines.rindex { |l| l =~ /^\s*mount\s+/ }
    insert_line = "      mount #{api_class_name}\n"
    if last_mount_idx
      lines.insert(last_mount_idx + 1, insert_line)
    else
      # fall back: insert before add_swagger_documentation block
      idx = lines.index { |l| l =~ /add_swagger_documentation/ }
      idx ? lines.insert(idx, insert_line) : lines << insert_line
    end
    File.write(base_path, lines.join)
    say "  mount  #{api_class_name} in #{base_path}"
  end

  # ---- output -------------------------------------------------------------

  def say(msg)
    puts msg
  end
end
