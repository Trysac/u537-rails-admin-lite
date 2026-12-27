# frozen_string_literal: true

require "spec_helper"

RSpec.describe Trysac::RailsAdminLite::Query do
  let(:resource) { Trysac::RailsAdminLite::Resource.new(Book) }

  before { Book.delete_all }

  def query(params)
    described_class.new(resource, params)
  end

  it "clamps the page number", :aggregate_failures do
    expect(query({ page: "abc" }).page).to eq(1)
    expect(query({ page: "-5" }).page).to eq(1)
    expect(query({ page: "0" }).page).to eq(1)
    expect(query({ page: "7" }).page).to eq(7)
    expect(query({ page: "99999999999999999999" }).page).to eq(described_class::MAX_PAGE)
    expect(query({ page: ["2"] }).page).to eq(1)
  end

  it "cuts the search text to 100 characters and ignores non-text", :aggregate_failures do
    expect(query({ q: "a" * 300 }).q.length).to eq(100)
    expect(query({ q: "  dun  " }).q).to eq("dun")
    expect(query({ q: ["dun"] }).q).to eq("")
    expect(query({ q: nil }).q).to eq("")
  end

  it "accepts only shown columns and two directions", :aggregate_failures do
    expect(query({ sort: "title", dir: "desc" }).sort).to eq("title")
    expect(query({ sort: "title;DROP TABLE books" }).sort).to be_nil
    expect(query({ sort: "api_token" }).sort).to be_nil
    expect(query({ dir: "sideways" }).dir).to eq("asc")
    expect(query({ sort: "title", dir: "desc" }).url_params).to eq(q: "", sort: "title", dir: "desc")
    expect(query({}).url_params).to eq(q: "", sort: nil, dir: nil)
  end

  it "orders and counts", :aggregate_failures do
    %w[b c a].each { |title| Book.create!(title: title) }
    expect(query({ sort: "title" }).records.map(&:title)).to eq(%w[a b c])
    expect(query({ sort: "title", dir: "desc" }).records.map(&:title)).to eq(%w[c b a])
    expect(query({}).records.map(&:title)).to eq(%w[b c a])
    expect(query({}).total).to eq(3)
    expect(query({}).pages).to eq(1)
  end

  it "gives one page for an empty table" do
    expect(query({}).pages).to eq(1)
    expect(query({ q: "x" }).records).to eq([])
  end

  it "finds nothing when a model has no text column" do
    bare = Trysac::RailsAdminLite::Resource.new(Class.new(ActiveRecord::Base) { self.table_name = "books" })
    allow(bare).to receive(:text_columns).and_return([])
    expect(described_class.new(bare, { q: "x" }).records).to eq([])
  end
end
