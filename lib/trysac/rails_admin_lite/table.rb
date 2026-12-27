# frozen_string_literal: true

module Trysac
  module RailsAdminLite
    # The search form, the table of rows, the row actions and the pager of the list screen.
    class Table < Component
      # @param query [Query] the search, order and page
      # @return [ActiveSupport::SafeBuffer] the search form
      def search_form(query)
        parts = [h.label_tag("q", "Search"), h.search_field_tag("q", query.q, maxlength: Query::MAX_QUERY_LENGTH),
                 *sort_fields(query), tag.button("Search", type: "submit")]
        tag.form(join(parts), action: collection_path, method: "get", role: "search")
      end

      # @param query [Query] the search, order and page
      # @return [ActiveSupport::SafeBuffer] the table of rows
      def table(query)
        rows = query.records.map { |record| row(record) }
        join([grid(query, rows), (tag.p("No records found.") if rows.empty?)])
      end

      # @param query [Query] the search, order and page
      # @return [ActiveSupport::SafeBuffer] the pager
      def pager(query)
        status = "Page #{query.page} of #{query.pages} (#{query.total} records)"
        tag.nav(join([tag.span(status)] + pager_links(query), " "), aria: { label: "Pagination" })
      end

      # @param record [ActiveRecord::Base] a record
      # @param with_show [Boolean] whether to add the link to the detail page
      # @return [ActiveSupport::SafeBuffer] the links and buttons of the record
      def actions(record, with_show:)
        links = [(show_link(record) if with_show), edit_link(record), delete_button(record)]
        join(links.compact, " ")
      end

      private

      def sort_fields(query)
        return [] unless query.sort

        [h.hidden_field_tag("sort", query.sort, id: nil), h.hidden_field_tag("dir", query.dir, id: nil)]
      end

      def grid(query, rows)
        tag.table(join([tag.caption(resource.title), head_row(query), tag.tbody(join(rows))]))
      end

      def head_row(query)
        cells = resource.readable_columns.map { |column| header_cell(column, query) }
        tag.thead(tag.tr(join(cells + [tag.th("Actions", scope: "col")])))
      end

      def header_cell(column, query)
        tag.th(header_link(column, query), **header_attributes(column, query))
      end

      def header_link(column, query)
        direction = query.sort == column.name && query.dir == "asc" ? "desc" : "asc"
        h.link_to(label(column), collection_path(query.url_params.merge(sort: column.name, dir: direction)))
      end

      def header_attributes(column, query)
        return { scope: "col" } unless query.sort == column.name

        { scope: "col", aria: { sort: query.dir == "desc" ? "descending" : "ascending" } }
      end

      def row(record)
        tag.tr(join(cells(record)), class: "record", id: h.dom_id(record))
      end

      def cells(record)
        data = resource.readable_columns.map { |column| tag.td(display(record, column, limit: 200)) }
        data << tag.td(actions(record, with_show: true))
      end

      def show_link(record)
        return nil unless resource.allows?(:show)

        h.link_to("Show", member_path(record))
      end

      def edit_link(record)
        return nil unless resource.allows?(:edit)

        h.link_to("Edit", member_path(record, "/edit"))
      end

      def delete_button(record)
        return nil unless resource.allows?(:destroy)

        form = { class: "inline", data: { turbo_confirm: "Delete this record?" } }
        h.button_to("Delete", member_path(record), method: :delete, form: form,
                                                   aria: { label: "Delete #{resource.singular} #{record.to_param}" })
      end

      def pager_links(query)
        links = []
        links << step(query, "Previous", query.page - 1) if query.page > 1
        links << step(query, "Next", query.page + 1) if query.page < query.pages
        links
      end

      def step(query, text, page)
        h.link_to(text, collection_path(query.url_params.merge(page: page)))
      end
    end
  end
end
