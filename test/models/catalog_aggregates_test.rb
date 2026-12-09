require "test_helper"

class CatalogAggregatesTest < ActiveSupport::TestCase
  test "track count filters support both bounds and an upper bound alone" do
    assert_equal [albums(:black_album).id], Album.with_tracks_count_in_range_via_join(2, 2).ids
    assert_equal [genres(:metal).id], Genre.with_tracks_count_in_range(3).ids
    assert_equal [genres(:rock).id, genres(:jazz).id].sort, Genre.with_tracks_count_in_range(nil, 2).ids.sort
    assert_equal [media_types(:mpeg).id], MediaType.with_tracks_count_in_range(4, 6).ids
    assert_equal [playlists(:metal_hits).id], Playlist.with_tracks_count_in_range(2, 2).ids
    assert_equal [playlists(:rock_classics).id],
      Playlist.where(id: Track.playlist_ids_by_track_count_range(nil, 1)).ids
  end

  test "countable scopes handle missing and reversed bounds and keep inclusive bounds" do
    assert_empty PlaylistTrack.count_in_range(:playlist, nil, nil)
    assert_empty PlaylistTrack.count_in_range(:playlist, 3, 1)

    [
      [2, 2, %i[metal_hits]],
      [1, 3, %i[metal_hits rock_classics]],
      [nil, 1, %i[rock_classics]],
      [2, nil, %i[metal_hits]]
    ].each do |minimum, maximum, expected|
      qualifying_playlists = Playlist.where(
        id: PlaylistTrack.related_ids_by_record_count_range(:playlist, minimum, maximum)
      )
      assert_equal expected.map { |label| playlists(label).id }.sort, qualifying_playlists.ids.sort
    end
  end

  test "boolean filters distinguish catalogs with and without associated tracks" do
    assert_equal [genres(:metal).id, genres(:rock).id].sort, Genre.has_tracks.ids.sort
    assert_equal [genres(:jazz).id], Genre.has_tracks(false).ids
    assert_equal [media_types(:mpeg).id], MediaType.has_tracks.ids
    assert_equal [media_types(:aac).id, media_types(:flac).id].sort, MediaType.has_tracks(false).ids.sort
    assert_equal [playlists(:metal_hits).id, playlists(:rock_classics).id].sort, Playlist.has_tracks.ids.sort
    assert_equal [playlists(:empty_playlist).id], Playlist.has_tracks(false).ids

    track = tracks(:enter_sandman)
    track.update!(composer: nil)
    assert_equal [track.id], Track.has_composers(false).ids
  end

  test "album edit history filtering matches either timestamp" do
    album = albums(:black_album)
    album.update_columns(created_at: Time.utc(2006, 5, 1), updated_at: Time.utc(2007, 4, 11))
    albums(:master_of_puppets).update_columns(
      created_at: Time.utc(2007, 4, 9), updated_at: Time.utc(2008, 1, 1)
    )

    assert_equal [album.id], Album.created_or_updated_within(Time.utc(2007, 4, 10), Time.utc(2007, 4, 20)).ids
    assert_equal [artists(:metallica).id], Artist.where(
      id: Album.artist_ids_by_album_count_range(2, 3)
    ).ids
    assert_equal [artists(:ac_dc).id, artists(:led_zeppelin).id].sort, Artist.where(
      id: Album.artist_ids_by_album_count_range(nil, 1)
    ).ids.sort
    assert_equal [artists(:metallica).id], Artist.where(
      id: Album.artist_ids_by_album_count_range(2, nil)
    ).ids

    assert_empty Artist.where(id: Album.artist_ids_by_album_count_range(nil, nil))
    assert_empty Artist.where(id: Album.artist_ids_by_album_count_range(3, 1))
    assert_empty Album.where(id: Track.album_ids_by_track_count_range(nil, nil))
    assert_empty Album.where(id: Track.album_ids_by_track_count_range(3, 1))
  end

  test "customer and employee count filters return real records for complete and open ranges" do
    john = customers(:john_doe)
    jane = customers(:jane_smith)
    representative = employees(:sales_agent)
    manager = employees(:general_manager)
    Invoice.create!(invoices(:invoice_one).attributes.except("id"))

    assert_ranges Customer, :with_invoices_count_in_range, [
      [nil, nil, []], [3, 1, []], [2, 2, [john]], [1, 3, [jane, john]],
      [nil, 1, [jane]], [2, nil, [john]], [3, nil, []]
    ]
    assert_ranges Employee, :with_customers_count_in_range, [
      [nil, nil, []], [3, 1, []], [2, 2, [representative]], [1, 3, [representative]],
      [nil, 2, [representative, manager]], [2, nil, [representative]], [3, nil, []]
    ]
    assert_equal [representative.id], Employee.has_customers.ids
    assert_equal [manager.id], Employee.has_customers(false).ids
    assert_equal [manager.id], Employee.has_subordinates.ids
    assert_equal [representative.id], Employee.has_subordinates(false).ids

    nonbuyer = Customer.create!(
      first_name: "Mary", last_name: "Lee", address: "11 King St", support_rep: representative
    )
    assert_equal [jane.id, john.id].sort, Customer.has_invoices.ids.sort
    assert_equal [nonbuyer.id], Customer.has_invoices(false).ids
  end

  test "subordinate count filters return the managers who meet the bounds" do
    manager = employees(:general_manager)
    assert_ranges Employee, :with_subordinates_count_in_range, [
      [nil, nil, []], [2, 1, []], [1, 1, [manager]], [1, 2, [manager]],
      [nil, 1, [manager, employees(:sales_agent)]], [1, nil, [manager]], [2, nil, []]
    ]
  end

  test "all parent count filters include zero and stay composable" do
    empty_album = Album.create!(title: "Empty", artist: artists(:metallica))
    empty_customer = Customer.create!(first_name: "No", last_name: "Purchases", address: "1 St", support_rep: employees(:sales_agent))
    empty_invoice = Invoice.create!(invoices(:invoice_one).attributes.except("id"))
    [
      [Album, :with_tracks_count_in_range, [empty_album]],
      [Artist, :with_albums_count_in_range, [artists(:no_albums_artist)]],
      [Genre, :with_tracks_count_in_range, [genres(:jazz)]],
      [MediaType, :with_tracks_count_in_range, [media_types(:aac), media_types(:flac)]],
      [Playlist, :with_tracks_count_in_range, [playlists(:empty_playlist)]],
      [Customer, :with_invoices_count_in_range, [empty_customer]],
      [Employee, :with_customers_count_in_range, [employees(:general_manager)]],
      [Employee, :with_subordinates_count_in_range, [employees(:sales_agent)]],
      [Invoice, :with_invoice_lines_count_in_range, [empty_invoice]]
    ].each do |model, scope, empty|
      assert_ranges model, scope, [[0, 0, empty], [nil, 0, empty], [0, nil, model.all.to_a]]
      assert_equal empty.map(&:id).sort, model.where(id: empty.map(&:id)).public_send(scope, 0, 0).ids.sort
    end
  end

  test "employees cannot report to themselves" do
    employee = employees(:sales_agent)
    employee.reporting_to = employee

    assert_not employee.save
    assert employee.errors[:reports_to].present?
    assert_equal employees(:general_manager), employee.reload.reporting_to
  end

  test "invoice line and invoice filters retain relation IDs" do
    first = invoices(:invoice_one)
    second = invoices(:invoice_two)
    assert_ranges Invoice, :with_invoice_lines_count_in_range, [
      [1, 2, [first, second]], [2, 2, [first]], [3, 5, []], [nil, 1, [second]]
    ]
    assert_equal [first.id], Invoice.where(
      id: InvoiceLine.related_ids_by_record_count_range(:invoice, 2)
    ).ids
    assert_equal [tracks(:enter_sandman).id, tracks(:nothing_else_matters).id, tracks(:stairway_to_heaven).id].sort,
      Track.where(id: InvoiceLine.track_ids_by_invoice_line_count_range(1, 1)).ids.sort
    assert_equal [invoice_lines(:line_one).id, invoice_lines(:line_two).id].sort,
      InvoiceLine.by_customer_ids([customers(:john_doe).id]).ids.sort
    assert_equal [invoice_lines(:line_three).id], InvoiceLine.by_customer_name("Smith").ids
  end

  test "aggregates return empty counts for unsupported associations" do
    assert_empty Invoice.count_by_model_ids(:arbitrary, [1])
    assert_empty InvoiceLine.count_by_model_ids(:arbitrary, [1])
    assert_empty PlaylistTrack.count_by_model_ids(:arbitrary, [1])
    assert_empty Track.count_by_model_ids(:arbitrary, [1])
    assert_equal({ playlists(:metal_hits).id => 2 },
      PlaylistTrack.count_by_model_ids(:playlist, [playlists(:metal_hits).id]))
  end

  test "sales aggregates count distinct invoices and sum the fixture unit prices" do
    first = invoices(:invoice_one)
    second = invoices(:invoice_two)
    track = tracks(:enter_sandman)
    InvoiceLine.create!(invoice: first, track: track, unit_price: "0.99", quantity: 1)
    InvoiceLine.create!(invoice: second, track: track, unit_price: "0.99", quantity: 1)

    assert_equal({ track.id => 2 }, Track.count_invoices_by_ids([track.id]))
    assert_equal({ first.id => 3, second.id => 2 }, Invoice.count_tracks_by_invoice_ids([first.id, second.id]))
    assert_equal BigDecimal("2.97"), first.total_price
    assert_equal track.id, Track.first_of_top_tracks_with_most_orders
    assert_equal track.id, Track.last_of_top_tracks_with_most_orders
    one_order = [tracks(:nothing_else_matters).id, tracks(:stairway_to_heaven).id]
    assert_includes one_order, Track.first_of_top_tracks_with_fewest_orders
    assert_includes one_order, Track.last_of_top_tracks_with_fewest_orders
  end

  test "invoice aggregate ranges preserve values and handle open bounds" do
    first = invoices(:invoice_one).id
    second = invoices(:invoice_two).id

    assert_aggregate_ranges :invoices_ids_with_number_of_invoice_lines_between, [
      [nil, nil, {}], [3, 1, {}], [2, 2, { first => 2 }], [1, 2, { first => 2, second => 1 }],
      [nil, 1, { second => 1 }], [2, nil, { first => 2 }]
    ]
    one_line = BigDecimal("0.99")
    two_lines = BigDecimal("1.98")
    assert_aggregate_ranges :invoices_ids_with_total_price_between, [
      [nil, nil, {}], [3, 1, {}], [two_lines, two_lines, { first => two_lines }],
      [one_line, two_lines, { first => two_lines, second => one_line }],
      [nil, one_line, { second => one_line }], [two_lines, nil, { first => two_lines }]
    ]
  end

  private

  def assert_ranges(model, scope, cases)
    cases.each do |minimum, maximum, expected|
      assert_equal expected.map(&:id).sort, model.public_send(scope, minimum, maximum).ids.sort,
        "#{model}.#{scope} with bounds #{[minimum, maximum].inspect}"
    end
  end

  def assert_aggregate_ranges(method, cases)
    cases.each do |minimum, maximum, expected|
      assert_equal expected, Invoice.public_send(method, minimum, maximum), "#{method} with bounds #{[minimum, maximum].inspect}"
    end
  end
end
