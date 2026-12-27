# frozen_string_literal: true

module Trysac
  module RailsAdminLite
    # Builds the HTML of the screens with ActionView tag helpers, so that every value is escaped.
    class Page < Component
      # Small inline stylesheet of the screens.
      CSS = "body{font-family:system-ui,sans-serif;margin:1rem auto;max-width:70rem;padding:0 1rem}" \
            "table{border-collapse:collapse;width:100%}th,td{border:1px solid #888;padding:.3rem;text-align:left}" \
            ".error{color:#b00020;display:block}.field{margin:.75rem 0}label{display:block;font-weight:bold}" \
            ".inline{display:inline}"

      # @param query [Query] the search, order and page
      # @return [ActiveSupport::SafeBuffer] the list screen
      def index(query)
        grid = Table.new(h, resource)
        body = join([tag.h1(resource.title), new_link, grid.search_form(query), grid.table(query), grid.pager(query)])
        document(resource.title, body)
      end

      # @param record [ActiveRecord::Base] the record shown
      # @return [ActiveSupport::SafeBuffer] the detail screen
      def show(record)
        body = join([tag.h1("#{resource.singular} #{record.to_param}"), details(record),
                     Table.new(h, resource).actions(record, with_show: false), back_link])
        document(resource.singular, body)
      end

      # @param record [ActiveRecord::Base] a new or existing record, possibly with errors
      # @return [ActiveSupport::SafeBuffer] the form screen
      def form(record)
        heading = tag.h1("#{record.persisted? ? "Edit" : "New"} #{resource.singular}")
        document(resource.singular, join([heading, form_tag(record), back_link]))
      end

      private

      def details(record)
        items = resource.readable_columns.flat_map do |column|
          [tag.dt(label(column)), tag.dd(display(record, column))]
        end
        tag.dl(join(items))
      end

      def form_tag(record)
        verb = record.persisted? ? "patch" : "post"
        url = record.persisted? ? member_path(record) : collection_path
        tag.form(join(form_parts(record, verb)), action: url, method: "post")
      end

      def form_parts(record, verb)
        fields = FormFields.new(h, resource)
        [tag.input(type: "hidden", name: "authenticity_token", value: h.form_authenticity_token), method_field(verb),
         fields.error_summary(record), *fields.all(record), submit(record)]
      end

      def submit(record)
        tag.button(record.persisted? ? "Save changes" : "Create #{resource.singular}", type: "submit")
      end

      def method_field(verb)
        h.hidden_field_tag("_method", verb, id: nil) if verb == "patch"
      end

      def document(title, body)
        content = join([navigation, tag.main(body)])
        page = tag.html(join([tag.head(head(title)), tag.body(content)]), lang: "en")
        join(["<!DOCTYPE html>".html_safe, page], "\n")
      end

      def head(title)
        join([tag.meta(charset: "utf-8"),
              tag.meta(name: "viewport", content: "width=device-width, initial-scale=1"),
              tag.title("#{title} - Admin"), h.csrf_meta_tags, tag.style(CSS.html_safe)])
      end

      def navigation
        items = RailsAdminLite.resources.map do |other|
          tag.li(h.link_to(other.title, other.collection_path(base)))
        end
        tag.nav(tag.ul(join(items)), aria: { label: "Resources" })
      end

      def new_link
        return nil unless resource.allows?(:new)

        tag.p(h.link_to("New #{resource.singular}", "#{collection_path}/new"))
      end

      def back_link
        tag.p(h.link_to("Back to #{resource.title}", collection_path)) if resource.allows?(:index)
      end
    end
  end
end
