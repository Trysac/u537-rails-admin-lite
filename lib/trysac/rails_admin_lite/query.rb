# frozen_string_literal: true

module Trysac
  module RailsAdminLite
    # The search, order and page of a list, built from untrusted request parameters.
    class Query
      # Rows per page.
      PER_PAGE = 25
      # Maximum length of the search text; longer text is cut.
      MAX_QUERY_LENGTH = 100
      # Highest accepted page number.
      MAX_PAGE = 100_000
      # Escape character of the LIKE patterns.
      ESCAPE_CHAR = 92.chr

      # @return [String] the search text, possibly empty
      attr_reader :q
      # @return [String, nil] the sort column when it is a shown column
      attr_reader :sort
      # @return [String] "asc" or "desc"
      attr_reader :dir
      # @return [Integer] the page number, at least 1
      attr_reader :page

      # @param resource [Resource] the resource listed
      # @param params [#[]] request parameters read with the keys :q, :sort, :dir and :page
      def initialize(resource, params)
        @resource = resource
        @q = clean_text(params[:q])
        @sort = resource.sortable?(params[:sort]) ? params[:sort] : nil
        @dir = params[:dir] == "desc" ? "desc" : "asc"
        @page = page_number(params[:page])
      end

      # @return [Hash] the parameters that keep the search and the order in links
      def url_params
        { q: q, sort: sort, dir: (dir if sort) }
      end

      # @return [Integer] the number of rows matching the search
      def total
        @total ||= scope.count
      end

      # @return [Integer] the number of pages, at least 1
      def pages
        [(total / PER_PAGE.to_f).ceil, 1].max
      end

      # @return [Array<ActiveRecord::Base>] the rows of the current page
      def records
        @records ||= ordered(scope).offset((page - 1) * PER_PAGE).limit(PER_PAGE).to_a
      end

      private

      attr_reader :resource

      def clean_text(value)
        return "" unless value.is_a?(String)

        value.scrub[0, MAX_QUERY_LENGTH].strip
      end

      def page_number(value)
        number = value.is_a?(String) ? Integer(value, 10, exception: false) : nil
        (number || 1).clamp(1, MAX_PAGE)
      end

      def scope
        relation = resource.model.all
        return relation if q.empty?

        columns = resource.text_columns
        return relation.none if columns.empty?

        relation.where(search_condition(columns))
      end

      def search_condition(columns)
        pattern = "%#{resource.model.sanitize_sql_like(q)}%"
        table = resource.model.arel_table
        columns.map { |column| table[column.name].matches(pattern, ESCAPE_CHAR) }.reduce(:or)
      end

      def ordered(relation)
        orders = [sort_order, primary_order].compact
        orders.empty? ? relation : relation.order(*orders)
      end

      def sort_order
        return nil unless sort

        column = resource.model.arel_table[sort]
        dir == "desc" ? column.desc : column.asc
      end

      def primary_order
        primary = resource.primary_key_name
        resource.model.arel_table[primary].asc if primary && primary != sort
      end
    end
  end
end
