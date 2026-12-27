# frozen_string_literal: true

module Trysac
  module RailsAdminLite
    # A registered model and the rules that decide which of its columns are shown, searched and written.
    class Resource
      # Every action the engine can serve.
      ACTIONS = %i[index show new create edit update destroy].freeze
      # Columns that are never shown nor written.
      HIDDEN_COLUMNS = %w[created_at updated_at].freeze
      # Column names that look sensitive are never shown nor written.
      SENSITIVE = /password|token|secret|digest/i
      # Maximum number of options of a belongs_to list.
      MAX_OPTIONS = 100
      # Attributes tried, in order, to label a record in a list of options.
      LABEL_ATTRIBUTES = %w[name title label].freeze

      # @return [Class] the Active Record model
      attr_reader :model
      # @return [Array<Symbol>] the served actions
      attr_reader :actions

      # @param model [Class] a concrete Active Record model class
      # @param only [Array<Symbol>] the served actions
      # @raise [InvalidModelError] when the model is not a concrete Active Record class
      # @raise [InvalidActionError] when an action is unknown or none is given
      def initialize(model, only = ACTIONS)
        unless model.is_a?(Class) && model < ActiveRecord::Base && !model.abstract_class?
          raise InvalidModelError, "register needs a concrete ActiveRecord model class"
        end

        @model = model
        @actions = normalize_actions(only).freeze
      end

      # @return [String] the route key, for example "books"
      def key
        model.model_name.route_key
      end

      # @return [String] the parameter key of the forms, for example "book"
      def param_key
        model.model_name.param_key
      end

      # @return [String] the human name of one record, for example "Book"
      def singular
        model.model_name.human
      end

      # @return [String] the human name of the list, for example "Books"
      def title
        singular.pluralize
      end

      # @param action [String, Symbol] an action name
      # @return [Boolean] whether the action is served
      def allows?(action)
        actions.include?(action.to_s.to_sym)
      end

      # @param name [String] a column name
      # @return [Boolean] whether the column is never shown nor written
      def hidden?(name)
        HIDDEN_COLUMNS.include?(name) || SENSITIVE.match?(name)
      end

      # @return [Array<ActiveRecord::ConnectionAdapters::Column>] the columns shown on screens
      def readable_columns
        model.columns.reject { |column| hidden?(column.name) }
      end

      # @return [Array<ActiveRecord::ConnectionAdapters::Column>] the columns accepted on write
      def writable_columns
        readable_columns.reject { |column| column.name == "id" || column.name == primary_key_name }
      end

      # @return [Array<ActiveRecord::ConnectionAdapters::Column>] the text columns the search looks at
      def text_columns
        readable_columns.select { |column| %i[string text].include?(column.type) && !enum?(column.name) }
      end

      # @param name [Object] a requested sort column
      # @return [Boolean] whether it is exactly the name of a shown column
      def sortable?(name)
        name.is_a?(String) && readable_columns.any? { |column| column.name == name }
      end

      # @return [String, nil] the single primary key column name
      def primary_key_name
        key = model.primary_key
        key.is_a?(String) ? key : nil
      end

      # @param name [String] a column name
      # @return [Boolean] whether the column is backed by an enum
      def enum?(name)
        model.defined_enums.key?(name)
      end

      # @param name [String] an enum column name
      # @return [Array<String>] the enum keys
      def enum_values(name)
        model.defined_enums.fetch(name).keys
      end

      # @param name [String] a foreign key column name
      # @return [ActiveRecord::Reflection::AssociationReflection, nil] the belongs_to behind it
      def belongs_to(name)
        model.reflect_on_all_associations(:belongs_to).find do |reflection|
          !reflection.polymorphic? && reflection.foreign_key.to_s == name
        end
      end

      # @param column [ActiveRecord::ConnectionAdapters::Column] a column
      # @return [Symbol] the kind of field: :enum, :belongs_to, :boolean, :integer, :decimal, :date, :datetime,
      #   :text or :string
      def kind(column)
        return :enum if enum?(column.name)
        return :belongs_to if belongs_to(column.name)

        case column.type
        when :boolean, :integer, :date, :text then column.type
        when :decimal, :float then :decimal
        when :datetime, :timestamp then :datetime
        else :string
        end
      end

      # Builds the options of a belongs_to list, at most {MAX_OPTIONS}.
      #
      # @param reflection [ActiveRecord::Reflection::AssociationReflection] the belongs_to
      # @return [Array<Array>] pairs of label and value
      def options_for(reflection)
        scope = reflection.klass.all
        primary = reflection.klass.primary_key
        scope = scope.order(primary) if primary.is_a?(String)
        scope.limit(MAX_OPTIONS).map { |record| [label_for(record), record[reflection.association_primary_key]] }
      end

      # @param base [String] the mount path
      # @param params [Hash] query parameters; blank values are dropped
      # @return [String] the path of the list
      def collection_path(base, params = {})
        path = "#{base}/#{key}"
        query = params.reject { |_name, value| value.nil? || value.to_s.empty? }.to_query
        query.empty? ? path : "#{path}?#{query}"
      end

      # @param base [String] the mount path
      # @param record [ActiveRecord::Base] a record
      # @param suffix [String] text appended to the path, for example "/edit"
      # @return [String] the path of the record
      def member_path(base, record, suffix = "")
        "#{base}/#{key}/#{ERB::Util.url_encode(record.to_param.to_s)}#{suffix}"
      end

      private

      def normalize_actions(only)
        list = Array(only).map { |action| action.respond_to?(:to_sym) ? action.to_sym : action }
        raise InvalidActionError, "only needs at least one action" if list.empty?

        unknown = list - ACTIONS
        raise InvalidActionError, "unknown actions: #{unknown.first(5).join(", ")[0, 100]}" unless unknown.empty?

        list.uniq
      end

      def label_for(record)
        attribute = LABEL_ATTRIBUTES.find { |name| record.class.column_names.include?(name) }
        return record[attribute].to_s.truncate(100) if attribute

        "#{record.class.model_name.human} ##{record.id}"
      end
    end
  end
end
