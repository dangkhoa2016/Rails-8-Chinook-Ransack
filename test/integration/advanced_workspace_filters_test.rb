require "test_helper"
require "csv"

class AdvancedWorkspaceFiltersTest < ActionDispatch::IntegrationTest
  setup { sign_in_regular_user }

  test "combine independent album scopes with AND" do
    empty_album = Album.create!(title: "Empty album", artist: artists(:metallica))

    assert_includes export_ids(albums_path, has_tracks: "no"), empty_album.id
    assert_includes export_ids(albums_path, number_of_tracks_between: "1,10"), albums(:black_album).id
    assert_empty export_ids(albums_path, has_tracks: "no", number_of_tracks_between: "1,10")
  end

  test "invoice totals retain cents and preserve an open lower bound" do
    invoice = invoices(:invoice_one)
    invoice.update!(total: "1.50")
    invoices(:invoice_two).update!(total: "0.99")

    assert_equal [invoice.id], export_ids(invoices_path, total_between: "1.49,1.51")
    assert_equal [invoices(:invoice_two).id], export_ids(invoices_path, total_between: ",1.00")
  end

  test "date ranges include the last day and exclude the next one" do
    included = albums(:black_album)
    excluded = albums(:master_of_puppets)
    included.update_columns(created_at: Time.utc(2005, 4, 10, 23, 59, 59))
    excluded.update_columns(created_at: Time.utc(2005, 4, 11))
    assert_equal [included.id], export_ids(albums_path, created_at_between: "2005-04-10,2005-04-10")
    assert_equal [included.id], export_ids(albums_path, created_at_to: "2005-04-10")
  end

  test "created or updated range requires either timestamp to be inside the range" do
    matching = albums(:black_album)
    straddling = albums(:master_of_puppets)
    matching.update_columns(created_at: Time.utc(2005, 4, 9), updated_at: Time.utc(2005, 4, 10, 18))
    straddling.update_columns(created_at: Time.utc(2005, 4, 9), updated_at: Time.utc(2005, 4, 11))

    assert_equal [matching.id], export_ids(albums_path, created_at_or_updated_at_between: "2005-04-10,2005-04-10")
  end

  test "stale association selections render and do not expand the results" do
    deleted_id = Artist.maximum(:id) + 1
    get albums_path, params: { artist_ids: [deleted_id] }
    assert_response :success

    assert_empty export_ids(albums_path, artist_ids: [deleted_id])
    assert_includes export_ids(albums_path, artist_ids: [artists(:metallica).id, deleted_id]), albums(:black_album).id
  end

  test "playlist memberships can combine playlist and track filters" do
    membership = playlist_tracks(:pt_enter_sandman)
    query = { playlist_ids: [membership.playlist_id], track_ids: [membership.track_id] }

    get playlist_tracks_path, params: query
    assert_response :success
    assert_select ".workspace-table tbody tr", 1
    assert_equal [membership.id], export_ids(playlist_tracks_path, **query)

    get tools_filters_path, params: {
      name: "playlist_ids,track_ids",
      model: "PlaylistTrack",
      target: ".filter-holder > .loading"
    }

    assert_response :success
    assert_match "json_list_for_select_element", response.body

    get json_list_for_select_element_playlists_path, params: { keyword: "Metal" }
    assert_response :success
    assert_includes response.parsed_body.pluck("value"), membership.playlist_id
  end

  test "indexed track names preserve substring and associated keyword matches" do
    track = tracks(:enter_sandman)
    assert_equal [track.id], export_ids(tracks_path, name: "sAnDm")
    assert_equal [track.id], export_ids(tracks_path, name: "nd")
    assert_equal Track.where(album: albums(:black_album)).order(:id).ids,
      export_ids(tracks_path, q: "black album", sort: "id", direction: "asc")

    track.update_columns(name: "Écho Nova")
    assert_empty export_ids(tracks_path, name: "Sandman")
    assert_equal [track.id], export_ids(tracks_path, q: "Écho")
    assert_empty export_ids(tracks_path, name: "echo nova")

    inserted = Track.insert_all!([track.attributes.except("id").merge("name" => "New starlight")],
      returning: %w[id]).rows.first.first

    assert_equal [inserted], export_ids(tracks_path, name: "arlight")
    Track.delete(inserted)
    assert_empty export_ids(tracks_path, name: "arlight")
  end

  private

  def export_ids(path, **query)
    get path, params: query.merge(export: "csv")
    assert_response :success
    CSV.parse(response.body, headers: true).map { |row| row["id"].to_i }
  end
end
