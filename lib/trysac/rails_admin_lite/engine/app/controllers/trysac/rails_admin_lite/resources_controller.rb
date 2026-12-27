# frozen_string_literal: true

module Trysac
  module RailsAdminLite
    # Serves the list, detail, form and delete screens of every registered model.
    #
    # Order of checks: permission (403), CSRF token (422), registered model and served action (404).
    class ResourcesController < ActionController::Base
      layout false

      before_action :authorize_request
      protect_from_forgery with: :exception
      before_action :load_resource
      before_action :load_record, only: %i[show edit update destroy]

      rescue_from ActionController::InvalidAuthenticityToken, with: :invalid_token
      rescue_from ActiveRecord::RecordNotFound, with: :not_found

      # Lists, searches, sorts and paginates the rows.
      def index
        render_page page.index(Query.new(@resource, params))
      end

      # Shows one row.
      def show
        render_page page.show(@record)
      end

      # Shows the empty form.
      def new
        render_page page.form(@resource.model.new)
      end

      # Creates a row from the editable columns.
      def create
        record = @resource.model.new
        if assign_and_save(record)
          redirect_to @resource.member_path(request.script_name, record), status: :see_other
        else
          render_page page.form(record), status: 422
        end
      end

      # Shows the form of an existing row.
      def edit
        render_page page.form(@record)
      end

      # Updates a row from the editable columns.
      def update
        if assign_and_save(@record)
          redirect_to @resource.member_path(request.script_name, @record), status: :see_other
        else
          render_page page.form(@record), status: 422
        end
      end

      # Deletes a row; only reachable with a DELETE request and a valid CSRF token.
      def destroy
        if destroyed?
          redirect_to @resource.collection_path(request.script_name), status: :see_other
        else
          render plain: "The record could not be deleted", status: 422
        end
      end

      private

      def authorize_request
        case RailsAdminLite.authorization_for(self)
        when :unconfigured then render plain: "RailsAdminLite.authorize is not configured", status: 403
        when :denied then render plain: "Forbidden", status: 403
        end
      end

      def load_resource
        @resource = RailsAdminLite.resource_for(params[:resource])
        not_found unless @resource&.allows?(action_name)
      end

      def load_record
        @record = @resource.model.find(params[:id].to_s)
      end

      def not_found(_error = nil)
        render plain: "Not Found", status: 404
      end

      def invalid_token(_error = nil)
        render plain: "Invalid CSRF token", status: 422
      end

      def page
        Page.new(view_context, @resource)
      end

      def render_page(html, status: 200)
        render html: html, status: status, layout: false
      end

      def permitted_attributes
        raw = params[@resource.param_key]
        return {} unless raw.respond_to?(:permit)

        names = @resource.writable_columns.map(&:name)
        raw.slice(*names).permit(*names)
      end

      def assign_and_save(record)
        record.assign_attributes(permitted_attributes)
        record.save
      rescue ArgumentError
        record.errors.add(:base, "Invalid value")
        false
      end

      def destroyed?
        @record.destroy ? true : false
      rescue ActiveRecord::InvalidForeignKey
        false
      end
    end
  end
end
