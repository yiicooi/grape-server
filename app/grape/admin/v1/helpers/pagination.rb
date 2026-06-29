require "pagy"

module Admin
  module V1
    module Helpers
      module Pagination
        # Paginate an ActiveRecord relation and return [pagy, records].
        # Out-of-range pages yield an empty record set instead of raising.
        def paginate(collection, page:, limit:)
          pagy = Pagy::Offset.new(count: collection.count(:all), page: page, limit: limit)
          records = pagy.records(collection)

          [ pagy, records ]
        end

        # Build the response metadata hash consumed by the `common/_page` jbuilder partial.
        def pagy_metadata(pagy)
          {
            current_page: pagy.page,
            per_page: pagy.limit,
            total_count: pagy.count,
            total_pages: pagy.pages,
            next_page: pagy.next,
            prev_page: pagy.previous
          }
        end
      end
    end
  end
end
