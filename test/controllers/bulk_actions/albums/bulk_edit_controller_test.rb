require_relative "../../../support/bulk_action_requests"

class BulkActions::Albums::BulkEditControllerTest < BulkActionRequestTest
  test "moves only the selected albums to the new artist and audits each change" do
    selected = [albums(:black_album), albums(:master_of_puppets)]
    new_artist = artists(:led_zeppelin)

    assert_difference("AuditEvent.count", 2) do
      submit_bulk_edit bulk_actions_albums_bulk_edit_index_path, selected, artist_id: new_artist.id
    end
    assert_response :success
    assert_equal([new_artist.id, new_artist.id], selected.map { |album| album.reload.artist_id })
    assert_equal "Black Album", selected.first.title
    assert_equal artists(:ac_dc), albums(:back_in_black).reload.artist
    selected.each { |album| assert_bulk_audit(album, "update", :artist_id) }
  end

  test "rejects an overlong album title without changing the selected albums" do
    selected = [albums(:black_album), albums(:master_of_puppets)]

    assert_no_difference("AuditEvent.count") do
      submit_bulk_edit bulk_actions_albums_bulk_edit_index_path, selected, title: "A" * 161
    end
    assert_response :unprocessable_entity
    assert_equal(["Black Album", "Master of Puppets"], selected.map { |album| album.reload.title })
  end
end
