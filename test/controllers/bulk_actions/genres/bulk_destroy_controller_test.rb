require_relative "../../../support/bulk_action_requests"

class BulkActions::Genres::BulkDestroyControllerTest < BulkActionRequestTest
  test "deletes an unused genre without changing the track catalog" do
    assert_no_difference("Track.count") do
      assert_bulk_deleted bulk_actions_genres_bulk_destroy_index_path, genres(:jazz)
    end

    assert_equal genres(:metal).id, tracks(:enter_sandman).reload.genre_id
  end

  test "protects a genre used by existing tracks" do
    genre = genres(:metal)

    assert_no_difference(["Genre.count", "Track.count", "AuditEvent.count"]) do
      submit_bulk_delete bulk_actions_genres_bulk_destroy_index_path, genre
    end
    assert_response :unprocessable_entity
    assert Genre.exists?(genre.id)
    assert_equal genre.id, tracks(:enter_sandman).reload.genre_id
  end
end
