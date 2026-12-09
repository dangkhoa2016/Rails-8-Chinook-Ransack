require_relative "../../../support/bulk_action_requests"

class BulkActions::Playlists::BulkEditControllerTest < BulkActionRequestTest
  test "renames selected playlists without changing their memberships" do
    rock = playlists(:rock_classics)
    metal = playlists(:metal_hits)

    assert_difference("AuditEvent.count", 2) do
      submit_bulk_edit bulk_actions_playlists_bulk_edit_index_path, [rock, metal], name: "Summer Mix"
    end
    assert_response :success
    assert_equal ["Summer Mix", "Summer Mix"], [rock.reload.name, metal.reload.name]
    assert_equal "Empty Playlist", playlists(:empty_playlist).reload.name
    assert_equal [tracks(:stairway_to_heaven).id], rock.tracks.ids
    assert_bulk_audit rock, "update", :name
    assert_bulk_audit metal, "update", :name
  end

  test "rejects a bulk rename to a blank playlist name" do
    playlist = playlists(:rock_classics)

    assert_no_difference("AuditEvent.count") do
      submit_bulk_edit bulk_actions_playlists_bulk_edit_index_path, [playlist], name: ""
    end
    assert_response :unprocessable_entity
    assert_equal "Rock Classics", playlist.reload.name
  end
end
