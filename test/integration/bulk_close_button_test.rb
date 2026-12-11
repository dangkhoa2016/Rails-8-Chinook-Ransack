require "test_helper"

class BulkCloseButtonTest < ActionDispatch::IntegrationTest
  test "bulk modal closes while standalone preview retains navigation" do
    sign_in_admin
    genre = genres(:jazz)
    path = new_bulk_actions_genres_bulk_edit_path(picked_ids: genre.id)

    get path
    assert_response :success
    assert_select "a", text: "Back to results"

    get path, headers: { "Turbo-Frame" => "workspace-bulk-frame" }
    assert_response :success
    assert_select "button[data-action='workspace-bulk-modal#dismiss']", text: "Close"
    assert_select "a", text: "Back to results", count: 0
    assert_select "button[data-bulk-edit-target='load'][disabled]"
    assert_select "input[data-bulk-edit-target='field'][data-action='change->bulk-edit#selectionChanged']"

    get new_bulk_actions_genres_bulk_destroy_path(picked_ids: genre.id, locale: "vi"),
        headers: { "Turbo-Frame" => "workspace-bulk-frame" }
    assert_response :success
    assert_select "button[data-action='workspace-bulk-modal#dismiss']", text: "Đóng"
  end
end
