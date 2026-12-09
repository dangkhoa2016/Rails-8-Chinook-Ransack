require_relative "../../../support/bulk_action_requests"

class BulkActions::Tracks::BulkEditControllerTest < BulkActionRequestTest
  test "clears the optional composer on selected tracks while keeping required fields" do
    selected = [tracks(:enter_sandman), tracks(:nothing_else_matters)]

    assert_difference("AuditEvent.count", 2) do
      submit_bulk_edit bulk_actions_tracks_bulk_edit_index_path, selected, composer: ""
    end
    assert_response :success
    selected.each { |track| assert_nil track.reload.composer }
    assert_equal "Enter Sandman", selected.first.name
    assert_equal 331_180, selected.first.milliseconds
    assert_equal "Jimmy Page", tracks(:stairway_to_heaven).reload.composer
    selected.each { |track| assert_bulk_audit(track, "update", :composer) }
  end

  test "rejects clearing the required unit price" do
    track = tracks(:enter_sandman)

    assert_no_difference("AuditEvent.count") do
      submit_bulk_edit bulk_actions_tracks_bulk_edit_index_path, [track], unit_price: ""
    end
    assert_response :unprocessable_entity
    assert_equal BigDecimal("0.99"), track.reload.unit_price
  end
end
