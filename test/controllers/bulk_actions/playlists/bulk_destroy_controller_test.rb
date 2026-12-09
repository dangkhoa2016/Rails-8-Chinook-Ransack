require_relative "../../../support/bulk_action_requests"

class BulkActions::Playlists::BulkDestroyControllerTest < BulkActionRequestTest
  test "deletes an empty playlist and preserves tracks and playlists outside the selection" do
    assert_no_difference(["Track.count", "PlaylistTrack.count"]) do
      assert_bulk_deleted bulk_actions_playlists_bulk_destroy_index_path, playlists(:empty_playlist)
    end

    assert Playlist.exists?(playlists(:rock_classics).id)
  end

  test "retains a playlist that still contains tracks" do
    playlist = playlists(:rock_classics)

    assert_no_difference(["Playlist.count", "PlaylistTrack.count", "AuditEvent.count"]) do
      submit_bulk_delete bulk_actions_playlists_bulk_destroy_index_path, playlist
    end
    assert_response :unprocessable_entity
    assert Playlist.exists?(playlist.id)
    assert_equal playlist.id, playlist_tracks(:pt_stairway).reload.playlist_id
  end
end
