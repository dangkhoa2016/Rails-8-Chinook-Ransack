require_relative "../../../support/bulk_action_requests"

class BulkActions::MediaTypes::BulkDestroyControllerTest < BulkActionRequestTest
  test "deletes both selected unused media types without affecting tracks" do
    assert_no_difference("Track.count") do
      assert_bulk_deleted bulk_actions_media_types_bulk_destroy_index_path, media_types(:aac), media_types(:flac)
    end

    assert_equal media_types(:mpeg).id, tracks(:enter_sandman).reload.media_type_id
  end

  test "retains a media type referenced by tracks" do
    media_type = media_types(:mpeg)

    assert_no_difference(["MediaType.count", "Track.count", "AuditEvent.count"]) do
      submit_bulk_delete bulk_actions_media_types_bulk_destroy_index_path, media_type
    end
    assert_response :unprocessable_entity
    assert MediaType.exists?(media_type.id)
    assert_equal media_type.id, tracks(:enter_sandman).reload.media_type_id
  end
end
