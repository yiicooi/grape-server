page = local_assigns.fetch(:page, {})

json.current_page page[:current_page]
json.per_page page[:per_page]
json.total_count page[:total_count]
json.total_pages page[:total_pages]
json.next_page page[:next_page]
json.prev_page page[:prev_page]
