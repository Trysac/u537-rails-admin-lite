# frozen_string_literal: true

module Trysac
  module RailsAdminLite
    # Base class of every error raised by this library. {#code} is stable and machine readable.
    class Error < ArgumentError
      # Default machine-readable code.
      CODE = "rails_admin_lite_error"

      # @return [String] the stable error code of the class
      def code
        self.class::CODE
      end
    end

    # Raised when something that is not a concrete Active Record model is registered.
    class InvalidModelError < Error
      # Machine-readable code.
      CODE = "invalid_model"
    end

    # Raised when the list of actions given to `register` is unknown or empty.
    class InvalidActionError < Error
      # Machine-readable code.
      CODE = "invalid_action"
    end

    # Raised for a wrong setup, such as `authorize` without a block.
    class ConfigurationError < Error
      # Machine-readable code.
      CODE = "configuration_error"
    end
  end
end
