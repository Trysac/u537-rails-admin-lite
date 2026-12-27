# frozen_string_literal: true

require "spec_helper"

RSpec.describe Trysac::RailsAdminLite::Resource do
  subject(:resource) { described_class.new(Book) }

  before { [Book, Author, Shelf].each(&:delete_all) }

  def column(name)
    Book.columns.find { |item| item.name == name }
  end

  it "names itself from the model" do
    expect([resource.key, resource.param_key, resource.singular, resource.title]).to eq(%w[books book Book Books])
  end

  it "shows the id but never timestamps or sensitive columns" do
    names = resource.readable_columns.map(&:name)
    expect(names).to include("id", "title", "pages")
    expect(names).not_to include("created_at", "updated_at", "api_token")
  end

  it "does not write the id" do
    expect(resource.writable_columns.map(&:name)).not_to include("id", "created_at", "updated_at", "api_token")
  end

  it "hides names that look sensitive", :aggregate_failures do
    %w[password password_digest auth_token client_secret].each { |name| expect(resource.hidden?(name)).to be(true) }
    expect(resource.hidden?("title")).to be(false)
  end

  it "only sorts by the exact name of a shown column", :aggregate_failures do
    expect(resource.sortable?("title")).to be(true)
    expect(resource.sortable?("api_token")).to be(false)
    expect(resource.sortable?("title;DROP TABLE books")).to be(false)
    expect(resource.sortable?(:title)).to be(false)
  end

  it "searches text columns but not enums or hidden columns" do
    expect(resource.text_columns.map(&:name)).to contain_exactly("title", "summary")
  end

  it "maps columns to field kinds" do
    kinds = %w[title pages published published_on summary status price released_at author_id].to_h do |name|
      [name, resource.kind(column(name))]
    end
    expect(kinds).to eq("title" => :string, "pages" => :integer, "published" => :boolean, "published_on" => :date,
                        "summary" => :text, "status" => :enum, "price" => :decimal, "released_at" => :datetime,
                        "author_id" => :belongs_to)
  end

  it "knows the enum values and the belongs_to of a column" do
    expect(resource.enum_values("status")).to eq(%w[draft published])
    expect(resource.belongs_to("author_id").name).to eq(:author)
    expect(resource.belongs_to("title")).to be_nil
  end

  it "limits the options of a belongs_to to 100" do
    now = Time.now
    Author.insert_all(Array.new(150) { |index| { name: "Author #{index}", created_at: now, updated_at: now } })
    options = resource.options_for(resource.belongs_to("author_id"))
    expect(options.size).to eq(100)
    expect(options.first.first).to start_with("Author")
  end

  it "labels records without a name by their id" do
    shelf = Shelf.create!(code: "A")
    expect(resource.options_for(resource.belongs_to("shelf_id"))).to eq([["Shelf ##{shelf.id}", shelf.id]])
  end

  it "checks actions", :aggregate_failures do
    limited = described_class.new(Book, %w[index show])
    expect(limited.allows?(:index)).to be(true)
    expect(limited.allows?("show")).to be(true)
    expect(limited.allows?(:destroy)).to be(false)
  end

  it "builds paths and drops blank parameters" do
    book = Book.create!(title: "Dune")
    expect(resource.collection_path("/admin", q: "a b", sort: nil, dir: "")).to eq("/admin/books?q=a+b")
    expect(resource.collection_path("")).to eq("/books")
    expect(resource.member_path("/admin", book, "/edit")).to eq("/admin/books/#{book.id}/edit")
  end
end
