require_relative "../../../support/bulk_action_requests"

class BulkActions::Albums::BulkDestroyControllerTest < BulkActionRequestTest
  test "deletes the selected albums without deleting their shared artist" do
    artist = artists(:metallica)
    first = Album.create!(title: "First demo", artist: artist)
    second = Album.create!(title: "Second demo", artist: artist)

    assert_bulk_deleted bulk_actions_albums_bulk_destroy_index_path, first, second

    assert Artist.exists?(artist.id)
    assert Album.exists?(albums(:black_album).id)
  end

  test "rolls back a batch when any selected album still has tracks" do
    removable = Album.create!(id: 1, title: "Empty album", artist: artists(:metallica))
    protected_album = albums(:black_album)

    assert_no_difference(["Album.count", "Track.count", "AuditEvent.count"]) do
      submit_bulk_delete bulk_actions_albums_bulk_destroy_index_path, removable, protected_album
    end
    assert_response :unprocessable_entity
    assert Album.exists?(removable.id)
    assert_equal protected_album.id, tracks(:enter_sandman).reload.album_id
  end
end
