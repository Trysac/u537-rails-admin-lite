# frozen_string_literal: true

require "spec_helper"
require "cgi"

RSpec.describe "Admin screens" do
  include Rack::Test::Methods

  let(:admin) { Trysac::RailsAdminLite }

  def app
    Rails.application
  end

  def html
    last_response.body
  end

  def header_texts
    html.scan(%r{<th[^>]*>(.*?)</th>}m).flatten.map { |cell| cell.gsub(/<[^>]+>/, "").strip }
  end

  def record_count
    html.scan('class="record"').size
  end

  before do
    [Book, Author, Shelf].each(&:delete_all)
    admin.reset!
    admin.register(Book)
    admin.authorize { true }
  end

  after { admin.reset! }

  describe "list" do
    it "answers 200 with a table with the headers Id, Title and Pages" do
      get "/admin/books"
      expect(last_response.status).to eq(200)
      expect(header_texts).to include("Id", "Title", "Pages", "Actions")
      expect(header_texts).not_to include("Created at", "Updated at", "Api token")
    end

    it "serves GET /admin/books" do
      get "/admin/books"
      expect(last_response.status).to eq(200)
    end

    it "serves POST /admin/books" do
      post "/admin/books", book: { title: "Dune" }
      expect(last_response.redirect?).to be(true)
    end

    it "shows an empty message" do
      get "/admin/books"
      expect(html).to include("No records found.")
    end

    it "finds Dune with ?q=dun in the text columns" do
      Book.create!(title: "Dune")
      Book.create!(title: "Emma")
      get "/admin/books?q=dun"
      expect(html).to include("Dune")
      expect(html).not_to include("Emma")
    end

    it "escapes wildcards so that q=% finds only rows with that character" do
      Book.create!(title: "100% pure")
      Book.create!(title: "Dune")
      get "/admin/books", q: "%"
      expect(html).to include("100% pure")
      expect(html).not_to include("Dune")
    end

    it "escapes the underscore wildcard too" do
      Book.create!(title: "a_b")
      Book.create!(title: "axb")
      get "/admin/books", q: "_"
      expect(html).to include("a_b")
      expect(html).not_to include("axb")
    end

    it "orders with ?sort=title&dir=desc" do
      %w[Alpha Gamma Beta].each { |title| Book.create!(title: title) }
      get "/admin/books?sort=title&dir=desc"
      expect(html.index("Gamma")).to be < html.index("Beta")
      expect(html.index("Beta")).to be < html.index("Alpha")
      expect(html).to include('aria-sort="descending"')
    end

    it "answers 200 with the default order for sort=title;DROP TABLE books" do
      %w[Gamma Alpha Beta].each { |title| Book.create!(title: title) }
      get "/admin/books", sort: "title;DROP TABLE books"
      expect(last_response.status).to eq(200)
      expect(html.index("Gamma")).to be < html.index("Alpha")
      expect(Book.count).to eq(3)
    end

    it "sixty rows give three pages", :aggregate_failures do
      now = Time.now
      Book.insert_all(Array.new(60) { |index| { title: "Book #{index}", created_at: now, updated_at: now } })
      counts = [1, 2, 3].map do |page|
        get "/admin/books", page: page
        record_count
      end
      expect(counts).to eq([25, 25, 10])
      expect(html).to include("Page 3 of 3 (60 records)")
      get "/admin/books", page: 4
      expect(record_count).to eq(0)
    end

    it "links to the next page and keeps the search" do
      now = Time.now
      Book.insert_all(Array.new(30) { |index| { title: "Dune #{index}", created_at: now, updated_at: now } })
      get "/admin/books", q: "dune", sort: "title", dir: "desc"
      expect(html).to include("Next")
      expect(html).to include("page=2")
      expect(html).to include("q=dune")
    end

    it "shows a value <script>alert(1)</script> escaped on the list and on the detail page", :aggregate_failures do
      book = Book.create!(title: "<script>alert(1)</script>")
      get "/admin/books"
      expect(html).not_to include("<script>alert(1)</script>")
      expect(html).to include("&lt;script&gt;alert(1)&lt;/script&gt;")
      get "/admin/books/#{book.id}"
      expect(html).not_to include("<script>alert(1)</script>")
      expect(html).to include("&lt;script&gt;alert(1)&lt;/script&gt;")
    end

    it "never shows the api_token column or its value" do
      book = Book.create!(title: "Dune", api_token: "VALUE-OF-THE-KEY")
      ["/admin/books", "/admin/books/#{book.id}", "/admin/books/#{book.id}/edit", "/admin/books/new"].each do |path|
        get path
        expect(html).not_to include("VALUE-OF-THE-KEY")
        expect(html).not_to include("api_token")
      end
    end
  end

  describe "authorization" do
    it "answers 403 with the text RailsAdminLite.authorize is not configured when no block is set",
       :aggregate_failures do
      admin.reset!
      admin.register(Book)
      get "/admin/books"
      expect(last_response.status).to eq(403)
      expect(html).to include("RailsAdminLite.authorize is not configured")
      post "/admin/books", book: { title: "Dune" }
      expect(last_response.status).to eq(403)
      delete "/admin/books/1"
      expect(last_response.status).to eq(403)
      expect(Book.count).to eq(0)
    end

    it "answers 403 when the block says no and passes the controller to the block", :aggregate_failures do
      admin.authorize { |controller| controller.request.headers["X-Admin"] == "yes" }
      get "/admin/books"
      expect(last_response.status).to eq(403)
      expect(html).to include("Forbidden")
      header "X-Admin", "yes"
      get "/admin/books"
      expect(last_response.status).to eq(200)
    end

    it "answers 403 before 404 so that registered names are not probed" do
      admin.authorize { false }
      get "/admin/nothing"
      expect(last_response.status).to eq(403)
    end
  end

  describe "create" do
    it "creates the row with the title Dune and redirects to its page", :aggregate_failures do
      post "/admin/books", book: { title: "Dune" }
      book = Book.find_by!(title: "Dune")
      expect(last_response.redirect?).to be(true)
      expect(last_response.headers["Location"]).to end_with("/admin/books/#{book.id}")
      follow_redirect!
      expect(last_response.status).to eq(200)
      expect(html).to include("Dune")
    end

    it "answers 422 and shows Title can't be blank next to the field", :aggregate_failures do
      post "/admin/books", book: { title: "" }
      expect(last_response.status).to eq(422)
      text = CGI.unescapeHTML(html)
      expect(text).to match(%r{id="book_title"[^>]*>[[:space:]]*<span[^>]*>Title can't be blank</span>})
      expect(text).to include('aria-invalid="true"')
      expect(Book.count).to eq(0)
    end

    it "answers 422 for a missing form and for an enum value that does not exist", :aggregate_failures do
      post "/admin/books", other: "x"
      expect(last_response.status).to eq(422)
      post "/admin/books", book: { title: "Dune", status: "bogus" }
      expect(last_response.status).to eq(422)
      expect(html).to include("Invalid value")
      post "/admin/books", book: "text"
      expect(last_response.status).to eq(422)
      expect(Book.count).to eq(0)
    end

    it "ignores id, timestamps and columns that match password, token, secret or digest, tested with api_token" do
      post "/admin/books", book: { title: "Dune", api_token: "evil", id: "999", created_at: "2000-01-01",
                                   updated_at: "2000-01-01" }
      book = Book.find_by!(title: "Dune")
      expect(book.api_token).to be_nil
      expect(book.id).not_to eq(999)
      expect(book.created_at.year).to be > 2000
    end

    it "stores every field kind" do
      author = Author.create!(name: "Herbert")
      post "/admin/books", book: { title: "Dune", pages: "412", published: "1", published_on: "1965-08-01",
                                   summary: "Sand", status: "published", price: "9.5",
                                   released_at: "1965-08-01T10:00:00", author_id: author.id.to_s }
      book = Book.find_by!(title: "Dune")
      expect([book.pages, book.published, book.status, book.author_id]).to eq([412, true, "published", author.id])
      expect(book.published_on.to_s).to eq("1965-08-01")
      get "/admin/books/#{book.id}/edit"
      expect(html).to include('value="9.5"', 'value="1965-08-01T10:00:00"', "checked")
    end
  end

  describe "edit and update" do
    let!(:book) { Book.create!(title: "Dune") }

    it "shows the form filled in" do
      get "/admin/books/#{book.id}/edit"
      expect(last_response.status).to eq(200)
      expect(html).to include('value="Dune"')
      expect(html).to include('name="_method" value="patch"')
    end

    it "updates with PATCH and PUT" do
      patch "/admin/books/#{book.id}", book: { title: "Emma" }
      expect(last_response.redirect?).to be(true)
      expect(book.reload.title).to eq("Emma")
      put "/admin/books/#{book.id}", book: { title: "Dune 2" }
      expect(book.reload.title).to eq("Dune 2")
    end

    it "answers 422 for an invalid update" do
      patch "/admin/books/#{book.id}", book: { title: "" }
      expect(last_response.status).to eq(422)
      expect(book.reload.title).to eq("Dune")
    end

    it "answers 404 for a row that does not exist" do
      get "/admin/books/0"
      expect(last_response.status).to eq(404)
    end
  end

  describe "fields" do
    it "gives the matching field for boolean, integer, date, text and enum columns" do
      get "/admin/books/new"
      expect(html).to include('type="checkbox"', 'type="number"', 'type="date"', 'type="datetime-local"', "<textarea")
      expect(html).to match(/<select[^>]*id="book_status"/)
      expect(html).to include('value="draft"', 'value="published"')
    end

    it "gives each input a label with a matching for" do
      get "/admin/books/new"
      ids = html.scan(/<(?:input|select|textarea)[^>]*[[:space:]]id="([^"]+)"/).flatten
      expect(ids).to include("book_title", "book_pages", "book_status", "book_author_id")
      ids.each { |id| expect(html).to include(%(<label for="#{id}">)) }
    end

    it "gives a belongs_to a list with at most 100 options" do
      now = Time.now
      Author.insert_all(Array.new(150) { |index| { name: "Author #{index}", created_at: now, updated_at: now } })
      get "/admin/books/new"
      select = html[%r{<select[^>]*id="book_author_id".*?</select>}m]
      values = select.scan(/<option[^>]*value="([^"]*)"/).flatten.reject(&:empty?)
      expect(values.size).to eq(100)
    end
  end

  describe "delete" do
    let!(:book) { Book.create!(title: "Dune") }

    def with_forgery_protection
      controller = Trysac::RailsAdminLite::ResourcesController
      controller.allow_forgery_protection = true
      yield
    ensure
      controller.allow_forgery_protection = false
    end

    it "never deletes on GET" do
      get "/admin/books/#{book.id}"
      get "/admin/books/#{book.id}/destroy"
      get "/admin/books/#{book.id}/delete"
      expect(last_response.status).to eq(404)
      expect(Book.exists?(book.id)).to be(true)
    end

    it "needs a DELETE request with a valid CSRF token", :aggregate_failures do
      with_forgery_protection do
        get "/admin/books"
        token = html[/<meta name="csrf-token" content="([^"]+)"/, 1]
        expect(html).to include('name="_method" value="delete"', 'name="authenticity_token"')
        expect(delete_with(book, nil)).to eq(422)
        expect(delete_with(book, "wrong")).to eq(422)
        expect(Book.exists?(book.id)).to be(true)
        delete_with(book, token)
        expect(Book.exists?(book.id)).to be(false)
      end
    end

    def delete_with(book, token)
      header "X-CSRF-Token", token if token
      delete("/admin/books/#{book.id}").status
    end

    it "answers 422 when the model refuses the deletion" do
      admin.register(Author)
      author = Author.create!(name: "Herbert")
      Book.create!(title: "Emma", author: author)
      delete "/admin/authors/#{author.id}"
      expect(last_response.status).to eq(422)
      expect(html).to include("could not be deleted")
      expect(Author.exists?(author.id)).to be(true)
    end
  end

  describe "registration options" do
    it "answers 404 on the other actions for a model registered with only: [:index, :show]", :aggregate_failures do
      admin.register(Book, only: %i[index show])
      book = Book.create!(title: "Dune")
      get "/admin/books"
      expect(last_response.status).to eq(200)
      expect(html).not_to include("Delete")
      expect(get("/admin/books/#{book.id}").status).to eq(200)
      expect(statuses_of_other_actions(book)).to eq([404] * 5)
      expect(Book.count).to eq(1)
    end

    def statuses_of_other_actions(book)
      [get("/admin/books/new"), get("/admin/books/#{book.id}/edit"),
       post("/admin/books", book: { title: "Emma" }),
       patch("/admin/books/#{book.id}", book: { title: "Emma" }),
       delete("/admin/books/#{book.id}")].map(&:status)
    end

    it "answers 404 for a model that is not registered" do
      get "/admin/authors"
      expect(last_response.status).to eq(404)
    end
  end
end
