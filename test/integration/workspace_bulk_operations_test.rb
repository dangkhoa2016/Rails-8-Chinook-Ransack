require "test_helper"

class WorkspaceBulkOperationsTest < ActionDispatch::IntegrationTest
  test "admin previews moves and deletes playlist memberships without removing tracks" do
    sign_in_admin
    members = [playlist_tracks(:pt_enter_sandman), playlist_tracks(:pt_nothing_else)]
    ids = members.map(&:id).join(",")
    destination = Playlist.create!(name: "Target playlist")

    get playlist_tracks_path
    assert_select "[data-workspace-selection-target='toolbar']", 1
    get new_bulk_actions_playlist_tracks_bulk_edit_path, params: { picked_ids: ids }
    assert_response :success
    assert_select "input[type=checkbox][value=playlist]"

    assert_difference("AuditEvent.count", 2) do
      post bulk_actions_playlist_tracks_bulk_edit_index_path,
        params: { picked_ids: ids, playlist_track: { playlist_id: destination.id } }
    end

    assert_response :success
    assert_equal [destination.id], members.map { |member| member.reload.playlist_id }.uniq

    get new_bulk_actions_playlist_tracks_bulk_destroy_path, params: { picked_ids: ids }
    assert_response :success
    assert_no_difference("Track.count") do
      assert_difference("PlaylistTrack.count", -2) do
        post bulk_actions_playlist_tracks_bulk_destroy_index_path, params: { picked_ids: ids }
      end
    end

    assert_response :success
  end

  test "a duplicate playlist membership rolls back the entire bulk edit" do
    sign_in_admin
    occupied = playlist_tracks(:pt_enter_sandman)
    source = Playlist.create!(name: "Source playlist")
    free = PlaylistTrack.create!(playlist: source, track: tracks(:stairway_to_heaven))
    duplicate = PlaylistTrack.create!(playlist: source, track: occupied.track)

    assert_no_difference("AuditEvent.count") do
      post bulk_actions_playlist_tracks_bulk_edit_index_path, params: {
        picked_ids: [free.id, duplicate.id].join(","),
        playlist_track: { playlist_id: occupied.playlist_id }
      }
    end

    assert_response :unprocessable_entity
    assert_includes response.body, "already exists in this playlist"
    assert_equal [source.id, source.id], [free.reload.playlist_id, duplicate.reload.playlist_id]
  end

  test "playlist membership previews and moves keep a constant read count" do
    sign_in_admin
    source = playlists(:metal_hits)
    destination = Playlist.create!(name: "Performance target")
    track_attributes = tracks(:enter_sandman).attributes.except("id", "created_at", "updated_at")
    track_ids = Track.insert_all!(Array.new(50, track_attributes), returning: %w[id]).rows.flatten

    member_ids = PlaylistTrack.insert_all!(
      track_ids.map { |id| { playlist_id: source.id, track_id: id } }, returning: %w[id]
    ).rows.flatten

    [new_bulk_actions_playlist_tracks_bulk_edit_path, new_bulk_actions_playlist_tracks_bulk_destroy_path].each do |path|
      one = count_selects { get path, params: { picked_ids: member_ids.first } }
      many = count_selects { get path, params: { picked_ids: member_ids.join(",") } }
      assert_response :success
      assert_equal one, many
      assert_operator many, :<=, 4
    end

    one = count_selects do
      post bulk_actions_playlist_tracks_bulk_edit_index_path, params: {
        picked_ids: member_ids.first, playlist_track: { playlist_id: destination.id }
      }
    end

    assert_response :success

    many = count_selects do
      post bulk_actions_playlist_tracks_bulk_edit_index_path, params: {
        picked_ids: member_ids.drop(1).join(","), playlist_track: { playlist_id: destination.id }
      }
    end

    assert_response :success
    assert_equal one, many
    assert_operator many, :<=, 3
    assert_equal 50, destination.playlist_tracks.count
  end

  test "regular users cannot write playlist memberships in bulk" do
    sign_in_regular_user
    membership = playlist_tracks(:pt_enter_sandman)

    get playlist_tracks_path
    assert_select "[data-workspace-selection-target='toolbar']", 0
    assert_no_difference("PlaylistTrack.count") do
      post bulk_actions_playlist_tracks_bulk_destroy_index_path, params: { picked_ids: membership.id }
    end

    assert_redirected_to root_path
  end

  test "bulk edit explicitly clears an optional value and preserves omitted columns" do
    sign_in_admin
    customer = customers(:john_doe)
    original_city = customer.city

    post bulk_actions_customers_bulk_edit_index_path,
      params: { picked_ids: customer.id, customer: { company: "" } }

    assert_response :success
    assert_nil customer.reload.company
    assert_equal original_city, customer.city
  end

  private

  def count_selects
    count = 0
    subscriber = ->(*, payload) do
      count += 1 if payload[:name] != "SCHEMA" && payload[:sql].match?(/\ASELECT\b/i)
    end

    ActiveSupport::Notifications.subscribed(subscriber, "sql.active_record") { yield }
    count
  end
end
