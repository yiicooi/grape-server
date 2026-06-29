# frozen_string_literal: true

require "grape_crud_generator"

namespace :grape do
  desc "Generate a single-table Grape CRUD from an existing model's table. " \
       "Usage: bin/rails 'grape:crud[ModelName,namespace,version]' " \
       "(namespace/version default to admin/v1). Set DRY_RUN=1 to preview, FORCE=1 to overwrite."
  task :crud, %i[model namespace version] => :environment do |_t, args|
    args.with_defaults(namespace: "admin", version: "v1")
    force = ENV["FORCE"].to_s == "1"
    dry_run = ENV["DRY_RUN"].to_s == "1"

    begin
      GrapeCrudGenerator.new(
        args[:model],
        namespace: args[:namespace],
        version: args[:version],
        force: force,
        dry_run: dry_run
      ).generate
    rescue GrapeCrudGenerator::Error => e
      abort "Error: #{e.message}"
    end
  end
end
