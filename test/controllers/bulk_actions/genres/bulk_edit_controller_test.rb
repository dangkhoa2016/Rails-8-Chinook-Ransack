require_relative "../../../support/bulk_action_requests"

class BulkActions::Genres::BulkEditControllerTest < BulkActionRequestTest
  test "renames only the selected genres while tracks keep their genre IDs" do
    selected = [genres(:metal), genres(:rock)]

    assert_difference("AuditEvent.count", 2) do
      submit_bulk_edit bulk_actions_genres_bulk_edit_index_path, selected, name: "Live Music"
    end
    assert_response :success
    assert_equal(["Live Music", "Live Music"], selected.map { |genre| genre.reload.name })
    assert_equal "Jazz", genres(:jazz).reload.name
    assert_equal selected.first.id, tracks(:enter_sandman).reload.genre_id
    selected.each { |genre| assert_bulk_audit(genre, "update", :name) }
  end

  test "rejects clearing the required genre name" do
    genre = genres(:metal)

    assert_no_difference("AuditEvent.count") do
      submit_bulk_edit bulk_actions_genres_bulk_edit_index_path, [genre], name: ""
    end
    assert_response :unprocessable_entity
    assert_equal "Metal", genre.reload.name
  end
end
