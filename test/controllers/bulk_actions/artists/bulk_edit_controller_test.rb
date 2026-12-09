require_relative "../../../support/bulk_action_requests"

class BulkActions::Artists::BulkEditControllerTest < BulkActionRequestTest
  test "updates each selected artist without changing IDs or album associations" do
    selected = [artists(:metallica), artists(:led_zeppelin)]

    assert_difference("AuditEvent.count", 2) do
      submit_bulk_edit bulk_actions_artists_bulk_edit_index_path, selected, name: "Festival Artists", id: 1
    end
    assert_response :success
    assert_equal(["Festival Artists", "Festival Artists"], selected.map { |artist| artist.reload.name })
    assert_equal "AC/DC", artists(:ac_dc).reload.name
    assert_equal selected.first.id, albums(:black_album).reload.artist_id
    assert_not Artist.exists?(1)
    selected.each { |artist| assert_bulk_audit(artist, "update", :name) }
  end

  test "rejects a whitespace-only artist name" do
    artist = artists(:metallica)

    assert_no_difference("AuditEvent.count") do
      submit_bulk_edit bulk_actions_artists_bulk_edit_index_path, [artist], name: "  "
    end
    assert_response :unprocessable_entity
    assert_equal "Metallica", artist.reload.name
  end
end
