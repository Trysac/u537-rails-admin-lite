# frozen_string_literal: true

module Trysac
  module RailsAdminLite
    # The fields and the error summary of the form screen.
    class FormFields < Component
      # @param record [ActiveRecord::Base] a new or existing record, possibly with errors
      # @return [Array<ActiveSupport::SafeBuffer>] one field per writable column
      def all(record)
        resource.writable_columns.map { |column| field(record, column) }
      end

      # @param record [ActiveRecord::Base] a record, possibly with errors
      # @return [ActiveSupport::SafeBuffer, nil] the alert box or nil without errors
      def error_summary(record)
        return nil if record.errors.empty?

        summary = tag.p("Could not save: #{record.errors.count} problem(s) found.")
        tag.div(join([summary, base_list(record)]), role: "alert")
      end

      private

      def base_list(record)
        items = record.errors.full_messages_for(:base).map { |message| tag.li(message) }
        tag.ul(join(items)) unless items.empty?
      end

      def field(record, column)
        id = "#{resource.param_key}_#{column.name}"
        messages = messages_for(record, column)
        parts = [h.label_tag(id, label(column)), control(record, column, id, extra(id, messages)),
                 message_span(id, messages)]
        tag.div(join(parts), class: "field")
      end

      def extra(id, messages)
        return {} if messages.empty?

        { "aria-describedby": "#{id}_error", "aria-invalid": "true" }
      end

      def message_span(id, messages)
        return nil if messages.empty?

        tag.span(join(messages, " "), class: "error", id: "#{id}_error")
      end

      def messages_for(record, column)
        names = [column.name.to_sym]
        reflection = resource.belongs_to(column.name)
        names << reflection.name if reflection
        names.flat_map { |name| record.errors.full_messages_for(name) }
      end

      def control(record, column, id, extra)
        kind = resource.kind(column)
        name = "#{resource.param_key}[#{column.name}]"
        value = record.read_attribute(column.name)
        options = { id: id }.merge(extra)
        return choice(kind, column, name, value, options) if %i[enum belongs_to].include?(kind)
        return boolean(name, value, options) if kind == :boolean

        typed_input(kind, name, value, options)
      end

      def choice(kind, column, name, value, options)
        pairs = if kind == :enum
                  resource.enum_values(column.name).map { |key| [key.humanize, key] }
                else
                  resource.options_for(resource.belongs_to(column.name))
                end
        h.select_tag(name, h.options_for_select([["", ""]] + pairs, value), **options)
      end

      def boolean(name, value, options)
        join([h.hidden_field_tag(name, "0", id: nil), h.check_box_tag(name, "1", value == true, **options)])
      end

      def input_value(kind, value)
        return value.to_s("F") if value.is_a?(BigDecimal)
        return value&.strftime("%Y-%m-%dT%H:%M:%S") if kind == :datetime

        value
      end

      def typed_input(kind, name, value, options)
        value = input_value(kind, value)
        case kind
        when :integer then h.number_field_tag(name, value, step: 1, **options)
        when :decimal then h.number_field_tag(name, value, step: "any", **options)
        when :date then h.date_field_tag(name, value, **options)
        when :datetime then h.datetime_local_field_tag(name, value, **options)
        when :text then h.text_area_tag(name, value, rows: 6, **options)
        else h.text_field_tag(name, value, **options)
        end
      end
    end
  end
end
