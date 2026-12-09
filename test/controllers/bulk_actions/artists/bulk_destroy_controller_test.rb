require_relative "../../../support/bulk_action_requests"

class BulkActions::Artists::BulkDestroyControllerTest < BulkActionRequestTest
  test "deletes an artist without albums and retains artists outside the selection" do
    artist = artists(:no_albums_artist)

    assert_bulk_deleted bulk_actions_artists_bulk_destroy_index_path, artist

    assert Artist.exists?(artists(:metallica).id)
  end

  test "a regular user cannot delete an otherwise removable artist" do
    sign_in_regular_user
    artist = artists(:no_albums_artist)

    assert_no_difference(["Artist.count", "AuditEvent.count"]) do
      submit_bulk_delete bulk_actions_artists_bulk_destroy_index_path, artist
    end
    assert_redirected_to root_path
    assert Artist.exists?(artist.id)
  end
end
