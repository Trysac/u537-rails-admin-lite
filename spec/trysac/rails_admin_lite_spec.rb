# frozen_string_literal: true

require "spec_helper"

RSpec.describe Trysac::RailsAdminLite do
  before { described_class.reset! }

  after { described_class.reset! }

  it "has a version" do
    expect(described_class::VERSION).to be_a(String)
  end

  it "registers a model and returns its resource" do
    resource = described_class.register(Book)
    expect(resource.key).to eq("books")
    expect(described_class.resources).to eq([resource])
    expect(described_class.resource_for("books")).to be(resource)
  end

  it "replaces a model that is registered twice" do
    described_class.register(Book)
    described_class.register(Book, only: %i[index])
    expect(described_class.resources.size).to eq(1)
    expect(described_class.resource_for("books").actions).to eq(%i[index])
  end

  it "gives nil for a key that is not a string or not registered" do
    described_class.register(Book)
    expect(described_class.resource_for(:books)).to be_nil
    expect(described_class.resource_for("nothing")).to be_nil
  end

  it "refuses what is not a concrete model" do
    [String, "Book", nil, ActiveRecord::Base].each do |value|
      expect { described_class.register(value) }.to raise_error(Trysac::RailsAdminLite::InvalidModelError) { |error|
        expect(error.code).to eq("invalid_model")
      }
    end
  end

  it "refuses unknown or empty action lists" do
    expect { described_class.register(Book, only: %i[fly]) }.to raise_error(Trysac::RailsAdminLite::InvalidActionError)
    expect do
      described_class.register(Book, only: [])
    end.to raise_error(Trysac::RailsAdminLite::InvalidActionError) { |error|
             expect(error.code).to eq("invalid_action")
           }
  end

  it "caps the number of registered models" do
    stub_const("Trysac::RailsAdminLite::MAX_RESOURCES", 1)
    described_class.register(Book)
    expect { described_class.register(Author) }.to raise_error(Trysac::RailsAdminLite::ConfigurationError) { |error|
      expect(error.code).to eq("configuration_error")
    }
    expect { described_class.register(Book) }.not_to raise_error
  end

  it "needs a block to authorize" do
    expect { described_class.authorize }.to raise_error(Trysac::RailsAdminLite::ConfigurationError)
  end

  it "reports the authorization state" do
    controller = Object.new
    expect(described_class.authorization_for(controller)).to eq(:unconfigured)
    described_class.authorize { |given| given.equal?(controller) }
    expect(described_class.authorization_for(controller)).to eq(:allowed)
    expect(described_class.authorization_for(Object.new)).to eq(:denied)
  end

  it "has a stable code on the base error" do
    expect(Trysac::RailsAdminLite::Error.new.code).to eq("rails_admin_lite_error")
  end
end
