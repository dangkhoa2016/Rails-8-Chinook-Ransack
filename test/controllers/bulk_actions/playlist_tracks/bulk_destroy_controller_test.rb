require_relative "../../../support/bulk_action_requests"

class BulkActions::PlaylistTracks::BulkDestroyControllerTest < BulkActionRequestTest
  test "deletes only selected memberships and leaves both parent resources intact" do
    selected = [playlist_tracks(:pt_enter_sandman), playlist_tracks(:pt_stairway)]

    assert_no_difference(["Playlist.count", "Track.count"]) do
      assert_bulk_deleted bulk_actions_playlist_tracks_bulk_destroy_index_path, *selected
    end

    assert PlaylistTrack.exists?(playlist_tracks(:pt_nothing_else).id)
  end

  test "lists only the selected track and playlist in the delete preview" do
    membership = playlist_tracks(:pt_stairway)

    assert_no_difference(["PlaylistTrack.count", "AuditEvent.count"]) do
      get new_bulk_actions_playlist_tracks_bulk_destroy_path, params: { picked_ids: membership.id }
    end
    assert_response :success
    assert_select "form input[name='picked_ids'][value='#{membership.id}']", 1
    assert_includes response.body, "Rock Classics · Stairway to Heaven"
    assert_not_includes response.body, "Metal Hits · Enter Sandman"
  end
end
