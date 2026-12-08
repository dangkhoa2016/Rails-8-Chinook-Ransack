require "test_helper"

class SearchContractsTest < ActionView::TestCase
  tests Tools::FiltersHelper

  class FlatFilterService < Search::Base
    def self.model = "Album"

    def self.search_fields
      [
        [:test_fields, [
          { name: "quality", type: "select_field", label: "Quality", collection: -> { [["Lossless", "flac"]] } },
          { name: "source", type: "select_field", label: "Source", collection: -> { -> { [["Vinyl", "vinyl"]] } } }
        ]]
      ]
    end
  end

  test "select filter definitions can supply options through either callable form" do
    quality = FlatFilterService.from_search_field("quality", "flac", view)
    source = FlatFilterService.from_search_field("source", "vinyl", view)

    assert_equal [["Lossless", "flac"]], quality.dig(:field_props, :collection)
    assert_equal "flac", quality[:field_value]
    assert_equal [["Vinyl", "vinyl"]], source.dig(:field_props, :collection)
    assert_equal "vinyl", source[:field_value]
  end

  test "the base search service requires a resource and exposes empty default registries" do
    assert_raises(NotImplementedError) { Search::Base.model }
    assert_empty Search::Base.search_fields
    assert_empty Search::Base.filter_templates
    assert_nil Search::Album.from_template("missing_template", view)
  end

  test "legacy number range input and invalid dates parse without inventing bounds" do
    assert_equal({ min_value: 1, max_value: 2 }, Search::Track.parse_number_range_between("1 2"))
    assert_equal({ min_value: nil, max_value: "2025-03-01" },
      Search::Track.parse_date_range_between("2025-02-31,2025-03-01"))
    assert_equal({ min_value: nil, max_value: BigDecimal("0.99") },
      Search::Invoice.parse_number_range_between(",0.99"))
  end

  test "remote result labels resolve customer and invoice records without stale IDs" do
    line = invoice_lines(:line_one)
    invoice = invoices(:invoice_one)
    customer = customers(:john_doe)
    assert_equal [["ID: #{line.id}", line.id]],
      Search::InvoiceLine.get_collection_by_model_ids(:invoice_line, [line.id, -1])
    assert_equal [["John Doe", customer.id]],
      Search::InvoiceLine.get_collection_by_model_ids(:customer, [customer.id])
    assert_equal [["ID: #{invoice.id}", invoice.id]],
      Search::Invoice.get_collection_by_model_ids(:invoice, [invoice.id])
    assert_equal "Metal Hits · Enter Sandman", Search::Track.get_display_name(playlist_tracks(:pt_enter_sandman))

    [Search::Customer, Search::Employee, Search::Invoice, Search::InvoiceLine].each do |service|
      assert_equal "", service.get_display_name(nil), "#{service} blank label"
    end
  end

  test "ranked album, track, genre, media and playlist choices include their track counts" do
    assert_equal [["Black Album - 2 tracks", albums(:black_album).id]],
      Search::Album.load_album_by_number_tracks(2)
    assert_equal [["Metallica - 2 albums", artists(:metallica).id]],
      Search::Artist.load_artists_by_number_albums(2)
    assert_equal [["Metallica - 2 albums", artists(:metallica).id]],
      Search::Album.load_artists_by_number_albums(2)
    assert_equal [["Metal - 3 tracks", genres(:metal).id]],
      Search::Genre.load_genres_by_number_tracks(3)
    assert_equal [["MPEG audio file - 5 tracks", media_types(:mpeg).id]],
      Search::MediaType.load_media_types_by_number_tracks(5)
    assert_equal [["Metal Hits - 2 tracks", playlists(:metal_hits).id]],
      Search::Playlist.load_playlists_by_number_tracks(2)
    assert_equal [["MPEG audio file - 5 tracks", media_types(:mpeg).id]],
      Search::Track.load_media_type_by_number_tracks(5)
  end
end
