require "test_helper"

class CatalogRankingsTest < ActiveSupport::TestCase
  test "catalog rankings apply inclusive count thresholds without including empty records" do
    metallica = artists(:metallica).id
    one_album_artists = { artists(:led_zeppelin).id => 1, artists(:ac_dc).id => 1 }
    black_album = albums(:black_album).id
    one_track_albums = {
      albums(:master_of_puppets).id => 1, albums(:led_zeppelin_iv).id => 1, albums(:back_in_black).id => 1
    }

    [Album, Artist].each do |model|
      assert_ranking model, :artist_ids_with_most_albums, 2, { metallica => 2 }
      assert_ranking model, :artist_ids_with_fewest_albums, 1, one_album_artists
    end
    assert_ranking Album, :album_ids_with_most_tracks, 2, { black_album => 2 }
    assert_ranking Album, :album_ids_with_fewest_tracks, 1, one_track_albums
    assert_ranking Genre, :genre_ids_with_most_tracks, 3, { genres(:metal).id => 3 }
    assert_ranking Genre, :genre_ids_with_fewest_tracks, 2, { genres(:rock).id => 2 }
    assert_ranking MediaType, :media_type_ids_with_most_tracks, 5, { media_types(:mpeg).id => 5 }
    assert_ranking MediaType, :media_type_ids_with_fewest_tracks, 5, { media_types(:mpeg).id => 5 }
    assert_ranking Playlist, :playlist_ids_with_most_tracks, 2, { playlists(:metal_hits).id => 2 }
    assert_ranking Playlist, :playlist_ids_with_fewest_tracks, 1, { playlists(:rock_classics).id => 1 }
  end

  test "track rankings expose the longest, shortest, largest and smallest titles in the catalog" do
    longest = tracks(:master_of_puppets_track)
    shortest = tracks(:back_in_black_track)
    {
      top_tracks_with_longest_duration: [longest.id, 515_239],
      top_tracks_with_shortest_duration: [shortest.id, 255_320],
      top_tracks_with_most_bytes: [longest.id, 16_686_626],
      top_tracks_with_fewest_bytes: [shortest.id, 8_331_286]
    }.each do |method, (id, measurement)|
      assert_equal({ id => measurement }, Track.public_send(method, 1))
      assert_equal id, Track.public_send("first_of_#{method}")
      assert_equal id, Track.public_send("last_of_#{method}")
    end
  end

  test "track association rankings agree with the grouped catalog counts" do
    {
      album: [2, { albums(:black_album).id => 2 }, 1, {
        albums(:master_of_puppets).id => 1, albums(:led_zeppelin_iv).id => 1, albums(:back_in_black).id => 1
      }],
      genre: [3, { genres(:metal).id => 3 }, 2, { genres(:rock).id => 2 }],
      media_type: [5, { media_types(:mpeg).id => 5 }, 5, { media_types(:mpeg).id => 5 }]
    }.each do |model, (minimum, high, maximum, low)|
      assert_ranking Track, "top_#{model}_ids_with_most_tracks", minimum, high
      assert_equal low, Track.public_send("top_#{model}_ids_with_fewest_tracks", maximum)
      assert_includes low.keys, Track.public_send("first_of_top_#{model}_ids_with_fewest_tracks", maximum)
      assert_includes low.keys, Track.public_send("last_of_fewest_tracks_by_#{model}", maximum)
    end
  end

  test "invoice and customer rankings report the highest and lowest totals" do
    first = invoices(:invoice_one)
    second = invoices(:invoice_two)
    john = customers(:john_doe)
    jane = customers(:jane_smith)
    Invoice.create!(first.attributes.except("id"))

    assert_invoice_ranking :customers_ids_with_most_invoices, :most_invoiced_customer_id, 2, john.id, 2
    assert_invoice_ranking :customers_ids_with_fewest_invoices, :fewest_invoiced_customer_id, 1, jane.id, 1
    assert_invoice_ranking :invoice_ids_with_most_tracks, :most_tracks_invoice_id, 2, first.id, 2
    assert_invoice_ranking :invoice_ids_with_fewest_tracks, :fewest_tracks_invoice_id, 1, second.id, 1
    assert_ranking Invoice, :top_most_expensive_invoice_ids, 1, { first.id => BigDecimal("1.98") }
    assert_ranking Invoice, :top_fewest_expensive_invoice_ids, 1, { second.id => BigDecimal("0.99") }
  end

  test "employee rankings exclude the missing manager and keep threshold boundaries" do
    manager = employees(:general_manager)
    representative = employees(:sales_agent)
    assert_equal({ manager.id => 1 }, Employee.employees_ids_with_most_subordinates(1))
    assert_equal({ manager.id => 1 }, Employee.employees_ids_with_fewest_subordinates(1))
    assert_equal({ representative.id => 2 }, Employee.employees_ids_with_most_customers(2))
    assert_equal({ representative.id => 2 }, Employee.employees_ids_with_fewest_customers(2))

    assert_nil Employee.first_of_employees_ids_with_most_subordinates
    assert_nil Employee.last_of_employees_ids_with_most_subordinates
    assert_equal manager.id, Employee.first_of_employees_ids_with_fewest_subordinates
    assert_equal manager.id, Employee.last_of_employees_ids_with_fewest_subordinates
    assert_nil Employee.first_of_employees_ids_with_most_customers
    assert_nil Employee.last_of_employees_ids_with_most_customers
    assert_equal representative.id, Employee.first_of_employees_ids_with_fewest_customers
    assert_equal representative.id, Employee.last_of_employees_ids_with_fewest_customers
  end

  private

  def assert_ranking(model, method, threshold, expected)
    assert_equal expected, model.public_send(method, threshold)
    assert_includes expected.keys, model.public_send("first_of_#{method}", threshold)
    assert_includes expected.keys, model.public_send("last_of_#{method}", threshold)
  end

  def assert_invoice_ranking(method, boundary_name, threshold, id, count)
    assert_equal({ id => count }, Invoice.public_send(method, threshold))
    assert_equal id, Invoice.public_send("first_of_#{boundary_name}", threshold)
    assert_equal id, Invoice.public_send("last_of_#{boundary_name}", threshold)
  end
end
