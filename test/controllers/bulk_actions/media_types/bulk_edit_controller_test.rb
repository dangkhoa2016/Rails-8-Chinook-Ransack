require_relative "../../../support/bulk_action_requests"

class BulkActions::MediaTypes::BulkEditControllerTest < BulkActionRequestTest
  test "renames only the selected media types and attributes the audit to the admin" do
    selected = [media_types(:aac), media_types(:flac)]

    assert_difference("AuditEvent.count", 2) do
      submit_bulk_edit bulk_actions_media_types_bulk_edit_index_path, selected, name: "Remastered audio file"
    end
    assert_response :success
    assert_equal(["Remastered audio file", "Remastered audio file"], selected.map { |media_type| media_type.reload.name })
    assert_equal "MPEG audio file", media_types(:mpeg).reload.name
    selected.each { |media_type| assert_bulk_audit(media_type, "update", :name) }
  end

  test "rejects clearing a media type name" do
    media_type = media_types(:flac)

    assert_no_difference("AuditEvent.count") do
      submit_bulk_edit bulk_actions_media_types_bulk_edit_index_path, [media_type], name: ""
    end
    assert_response :unprocessable_entity
    assert_equal "FLAC audio file", media_type.reload.name
  end
end
