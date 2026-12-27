# frozen_string_literal: true

require "rails"
require "active_record"
require "action_controller"
require_relative "rails_admin_lite/version"
require_relative "rails_admin_lite/errors"
require_relative "rails_admin_lite/resource"
require_relative "rails_admin_lite/query"
require_relative "rails_admin_lite/component"
require_relative "rails_admin_lite/table"
require_relative "rails_admin_lite/form_fields"
require_relative "rails_admin_lite/page"
require_relative "rails_admin_lite/engine"

module Trysac
  # Mountable Rails engine that builds list, search, create, edit and delete screens from Active Record models.
  #
  # Register models with {register}, declare who may use the screens with {authorize} and mount {Engine}.
  module RailsAdminLite
    # Maximum number of registered models; registering more raises {ConfigurationError}.
    MAX_RESOURCES = 200

    @mutex = Mutex.new
    @resources = {}
    @authorizer = nil

    class << self
      # Registers a model so that the engine serves screens for it.
      #
      # @param model [Class] a concrete Active Record model class
      # @param only [Array<Symbol>] the actions served; the others answer 404
      # @return [Resource] the registered resource
      # @raise [InvalidModelError] when the model is not a concrete Active Record class
      # @raise [InvalidActionError] when an action name is unknown or the list is empty
      # @raise [ConfigurationError] when too many models are registered
      def register(model, only: Resource::ACTIONS)
        resource = Resource.new(model, only)
        @mutex.synchronize do
          if !@resources.key?(resource.key) && @resources.size >= MAX_RESOURCES
            raise ConfigurationError, "too many registered models (maximum #{MAX_RESOURCES})"
          end

          @resources[resource.key] = resource
        end
        resource
      end

      # Declares the permission check. The block receives the controller and must return a truthy value to allow
      # the request. Without a block configured every request answers 403.
      #
      # @yieldparam controller [ActionController::Base] the controller handling the request
      # @return [nil]
      # @raise [ConfigurationError] when no block is given
      def authorize(&block)
        raise ConfigurationError, "RailsAdminLite.authorize needs a block" unless block

        @mutex.synchronize { @authorizer = block }
        nil
      end

      # @return [Array<Resource>] the registered resources
      def resources
        @mutex.synchronize { @resources.values }
      end

      # Finds a resource by its route key (for example "books").
      #
      # @param key [Object] the route key; anything but a String gives nil
      # @return [Resource, nil] the resource or nil
      def resource_for(key)
        return nil unless key.is_a?(String)

        @mutex.synchronize { @resources[key] }
      end

      # Runs the permission check for a request.
      #
      # @param controller [ActionController::Base] the controller handling the request
      # @return [Symbol] :unconfigured, :allowed or :denied
      def authorization_for(controller)
        block = @mutex.synchronize { @authorizer }
        return :unconfigured unless block

        block.call(controller) ? :allowed : :denied
      end

      # Forgets every registered model and the permission check (used by tests).
      #
      # @return [nil]
      def reset!
        @mutex.synchronize do
          @resources = {}
          @authorizer = nil
        end
        nil
      end
    end
  end
end
