# frozen_string_literal: true

# Namespace of the library.
module Trysac
  module RailsAdminLite
    # Shared helpers of the parts of a screen; every value goes through ActionView tag helpers and is escaped.
    class Component
      # @param view [ActionView::Base] the view context of the controller
      # @param resource [Resource] the resource shown
      def initialize(view, resource)
        @h = view
        @resource = resource
      end

      private

      attr_reader :h, :resource

      def tag
        h.tag
      end

      def join(parts, separator = nil)
        h.safe_join(parts, separator)
      end

      def base
        h.request.script_name
      end

      def collection_path(params = {})
        resource.collection_path(base, params)
      end

      def member_path(record, suffix = "")
        resource.member_path(base, record, suffix)
      end

      def label(column)
        resource.model.human_attribute_name(column.name)
      end

      def display(record, column, limit: nil)
        text = text_of(record.read_attribute(column.name))
        limit ? text.truncate(limit) : text
      end

      def text_of(value)
        return "Yes" if value == true
        return "No" if value == false

        value.to_s
      end
    end
  end
end
