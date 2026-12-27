# frozen_string_literal: true

ENV["RAILS_ENV"] = "test"
ENV["DATABASE_URL"] ||= "sqlite3::memory:"

require "logger"
require "rails"
require "active_record/railtie"
require "action_controller/railtie"
require "action_view/railtie"
require "rack/test"
require "trysac/rails_admin_lite"

require "tzinfo"

# Minimal UTC-only time zone source, used when the machine has no zoneinfo files and no tzinfo-data gem.
class UtcOnlySource < TZInfo::DataSource
  def get_timezone_info(identifier)
    load_timezone_info(identifier.to_s)
  end

  # ActiveSupport maps "UTC" to "Etc/UTC" when it looks up a zone, so both names must resolve.
  IDENTIFIERS = %w[Etc/UTC UTC].freeze

  def timezone_identifiers
    IDENTIFIERS
  end

  def validate_timezone_identifier(identifier)
    unless IDENTIFIERS.include?(identifier.to_s)
      raise TZInfo::InvalidTimezoneIdentifier, "Invalid identifier: #{identifier}"
    end

    identifier.to_s
  end

  def load_timezone_info(identifier)
    name = validate_timezone_identifier(identifier)
    offset = TZInfo::TimezoneOffset.new(0, 0, "UTC")
    TZInfo::DataSources::ConstantOffsetDataTimezoneInfo.new(name, offset)
  end

  def data_timezone_identifiers
    IDENTIFIERS
  end

  def linked_timezone_identifiers
    []
  end

  def load_country_info(code)
    raise TZInfo::InvalidCountryCode, "Invalid country code: #{code}"
  end

  def country_codes
    []
  end
end

begin
  TZInfo::DataSource.get
rescue TZInfo::DataSourceNotFound
  # Rails reads the default source during initialize!, so a rescue here is not enough: install the source.
  TZInfo::DataSource.set(UtcOnlySource.new)
end

# A small real Rails application used by the specs: in-memory SQLite, the engine mounted at /admin.
class RailsAdminLiteTestApp < Rails::Application
  config.root = File.expand_path("..", __dir__)
  config.load_defaults 8.1
  config.enable_reloading = false
  config.eager_load = false
  config.secret_key_base = "a" * 64
  config.logger = Logger.new(File::NULL)
  config.cache_store = :null_store
  config.hosts.clear
  config.consider_all_requests_local = false
  config.action_dispatch.show_exceptions = :rescuable
  config.action_controller.allow_forgery_protection = false
  config.active_support.report_deprecations = false
end

Rails.application.initialize!
Rails.application.routes.draw { mount Trysac::RailsAdminLite::Engine => "/admin" }
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Migration.verbose = false

ActiveRecord::Schema.define do
  create_table :authors do |t|
    t.string :name
    t.timestamps
  end
  create_table :shelves do |t|
    t.string :code
    t.timestamps
  end
  create_table :books do |t|
    t.string :title
    t.integer :pages
    t.string :api_token
    t.boolean :published, default: false
    t.date :published_on
    t.text :summary
    t.integer :status
    t.decimal :price, precision: 8, scale: 2
    t.datetime :released_at
    t.bigint :author_id
    t.bigint :shelf_id
    t.timestamps
  end
end

# Test model with a restricted delete.
class Author < ActiveRecord::Base
  has_many :books, dependent: :restrict_with_error
end

# Test model whose label falls back to its id.
class Shelf < ActiveRecord::Base
end

# Test model with every field kind.
class Book < ActiveRecord::Base
  belongs_to :author, optional: true
  belongs_to :shelf, optional: true
  enum :status, { draft: 0, published: 1 }
  validates :title, presence: true
end
