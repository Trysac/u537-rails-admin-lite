# frozen_string_literal: true

require "spec_helper"

RSpec.describe Trysac::RailsAdminLite::Query do
  let(:resource) { Trysac::RailsAdminLite::Resource.new(Book) }
  let(:rng) { Random.new(42) }
  let(:alphabet) { ["a", "b", "%", "_", 92.chr, " ", "D"] }

  before { Book.delete_all }

  def random_text(rng, alphabet, size)
    Array.new(size) { alphabet.sample(random: rng) }.join
  end

  it "finds exactly what a plain substring search finds, wildcards included" do
    30.times do
      Book.delete_all
      titles = Array.new(10) { random_text(rng, alphabet, rng.rand(1..6)) }
      titles.each { |title| Book.new(title: title).save(validate: false) }
      needle = random_text(rng, alphabet, rng.rand(1..2))
      expected = titles.select { |title| title.downcase.include?(needle.strip.downcase) }
      actual = described_class.new(resource, { q: needle }).records.map(&:title)
      expect(actual.sort).to eq(expected.sort)
    end
  end

  it "never raises and never returns more than one page for random parameters" do
    Book.new(title: "one").save(validate: false)
    junk = [nil, "", "title", "id", "x;y", "desc", "asc", "-1", "0", "999999999999", "%", ["a"], { "a" => 1 }]
    60.times do
      params = { q: junk.sample(random: rng), sort: junk.sample(random: rng), dir: junk.sample(random: rng),
                 page: junk.sample(random: rng) }
      query = described_class.new(resource, params)
      expect(query.records.size).to be <= described_class::PER_PAGE
      expect(query.page).to be_between(1, described_class::MAX_PAGE)
    end
  end
end
