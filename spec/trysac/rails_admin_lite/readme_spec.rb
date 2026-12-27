# frozen_string_literal: true

require "spec_helper"

RSpec.describe "README examples" do
  include Rack::Test::Methods

  def app
    Rails.application
  end

  def ruby_blocks
    text = File.read(File.expand_path("../../../README.md", __dir__))
    text.split("```").each_with_index.filter_map do |part, index|
      next unless index.odd?

      lines = part.lines
      lines.drop(1).join if lines.first.strip == "ruby"
    end
  end

  def run_block(code)
    if code.include?("mount")
      Rails.application.routes.draw { instance_eval(code, "README.md", 1) }
    else
      instance_eval(code, "README.md", 1)
    end
  end

  after { Trysac::RailsAdminLite.reset! }

  it "runs every ruby block as written" do
    expect(ruby_blocks).not_to be_empty
    ruby_blocks.each { |code| run_block(code) }
    get "/admin/books"
    expect(last_response.status).to eq(200)
    get "/admin/authors/new"
    expect(last_response.status).to eq(404)
  end
end
