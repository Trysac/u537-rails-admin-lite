# frozen_string_literal: true

module Trysac
  # Namespace of the library.
  module RailsAdminLite
    # The mountable engine. Mount it in the routes of the application:
    # `mount Trysac::RailsAdminLite::Engine => "/admin"`.
    #
    # The controller lives under lib/ (the only folder the gem packages) and is autoloaded from there.
    class Engine < ::Rails::Engine
      engine_name "trysac_rails_admin_lite"
      config.root = File.expand_path("engine", __dir__)
    end
  end
end
