require_relative "../../../support/bulk_action_requests"

class BulkActions::Tracks::BulkDestroyControllerTest < BulkActionRequestTest
  test "deletes both selected unreferenced tracks and leaves their albums intact" do
    selected = [tracks(:master_of_puppets_track), tracks(:back_in_black_track)]

    assert_no_difference(["Album.count", "InvoiceLine.count", "PlaylistTrack.count"]) do
      assert_bulk_deleted bulk_actions_tracks_bulk_destroy_index_path, *selected
    end

    assert Track.exists?(tracks(:enter_sandman).id)
  end

  test "retains a purchased track that also belongs to a playlist" do
    track = tracks(:enter_sandman)

    assert_no_difference(["Track.count", "InvoiceLine.count", "PlaylistTrack.count", "AuditEvent.count"]) do
      submit_bulk_delete bulk_actions_tracks_bulk_destroy_index_path, track
    end
    assert_response :unprocessable_entity
    assert Track.exists?(track.id)
    assert_equal track.id, invoice_lines(:line_one).reload.track_id
    assert_equal track.id, playlist_tracks(:pt_enter_sandman).reload.track_id
  end
end
