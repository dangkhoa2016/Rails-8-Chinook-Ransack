require "test_helper"

class AdminAuditActivityTest < ActionDispatch::IntegrationTest
  test "filtered catalog and export record field names but never raw values" do
    sign_in_regular_user
    assert_difference("AuditEvent.count", 1) do
      get albums_path, params: { q: "private-search-value", artist_ids: artists(:metallica).id, apply: "1" }
      assert_response :redirect
      follow_redirect!
      assert_response :success
    end
    event = AuditEvent.last
    assert_equal "filter", event.action
    assert_equal "Album", event.resource_type
    assert_equal 0, event.resource_id
    assert_equal users(:regular_user), event.user
    assert_includes event.changed_fields, "title_or_artist_name_cont"
    assert_not_includes event.changed_fields.join, "private-search-value"

    assert_no_difference("AuditEvent.count") do
      get albums_path
      get albums_path, params: { sort: "title", unknown: "ignored" }
      get albums_path, params: { q: "Black", partial_only: "true" }
    end

    assert_difference("AuditEvent.count", 1) do
      get albums_path, params: { q: "Black", export: "csv" }
      assert_response :success
    end
    assert_equal "export", AuditEvent.last.action
    assert_equal users(:regular_user), AuditEvent.last.user
    assert_difference("AuditEvent.count", 1) do
      get tracks_path, params: { playlist_id: playlists(:metal_hits).id, apply: "1" }
      assert_response :redirect
      follow_redirect!
      assert_response :success
    end
    assert_equal ["playlist_id"], AuditEvent.last.changed_fields
    get admin_user_path(users(:regular_user))
    assert_redirected_to root_path
    get audit_events_path
    assert_redirected_to root_path
  end

  test "user details include actions by and changes to this account only" do
    account = users(:regular_user)
    sign_in_regular_user
    get albums_path, params: { q: "Black", apply: "1" }
    follow_redirect!
    sign_in_admin
    patch admin_user_path(account), params: { user: { name: "Updated account" } }
    post playlists_path, params: { playlist: { name: "Unrelated admin action" } }
    get admin_user_path(account)
    assert_response :success
    assert_select "h1", text: "Updated account"
    assert_select "[data-permission-resource='albums'] .workspace-permission-badge", text: "Read / view"
    assert_select "tbody tr", count: 4
    assert_select "tbody tr", text: /Filtered/
    assert_select "tbody tr", text: /Updated/
    assert_select "tbody tr", text: /Playlist/, count: 0
    get admin_permissions_path
    assert_select ".workspace-badge-success", text: "Allowed"
    assert_select ".workspace-badge-danger", text: "Denied"
    get admin_user_path(account), params: { locale: "vi" }
    assert_response :success
    assert_no_match(/translation missing/i, response.body)
    get audit_events_path
    assert_response :success
    assert_select "tbody tr", count: 6
  end
end
