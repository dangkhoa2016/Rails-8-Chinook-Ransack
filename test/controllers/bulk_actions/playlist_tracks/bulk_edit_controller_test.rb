require_relative "../../../support/bulk_action_requests"

class BulkActions::PlaylistTracks::BulkEditControllerTest < BulkActionRequestTest
  test "changes the selected track in two different playlists" do
    metal = playlist_tracks(:pt_enter_sandman)
    rock = playlist_tracks(:pt_stairway)
    replacement = tracks(:back_in_black_track)

    assert_difference("AuditEvent.count", 2) do
      submit_bulk_edit bulk_actions_playlist_tracks_bulk_edit_index_path, [metal, rock], track_id: replacement.id
    end
    assert_response :success
    assert_equal replacement.id, metal.reload.track_id
    assert_equal replacement.id, rock.reload.track_id
    assert_equal playlists(:metal_hits).id, metal.playlist_id
    assert_equal playlists(:rock_classics).id, rock.playlist_id
    assert_equal tracks(:nothing_else_matters).id, playlist_tracks(:pt_nothing_else).reload.track_id
    [metal, rock].each { |membership| assert_bulk_audit(membership, "update", :track_id) }
  end

  test "rejects a replacement track that no longer exists" do
    membership = playlist_tracks(:pt_stairway)
    missing_track_id = Track.maximum(:id) + 1

    assert_no_difference("AuditEvent.count") do
      submit_bulk_edit bulk_actions_playlist_tracks_bulk_edit_index_path, [membership], track_id: missing_track_id
    end
    assert_response :unprocessable_entity
    assert_equal tracks(:stairway_to_heaven).id, membership.reload.track_id
  end
end
