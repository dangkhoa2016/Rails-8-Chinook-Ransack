require "test_helper"

class WorkspaceToolsContractsTest < ActionDispatch::IntegrationTest
  setup { sign_in_admin }

  test "the base bulk controller requires a concrete write operation" do
    assert_raises(NotImplementedError) { BulkActions::BaseController.new.create }
  end

  {
    albums: [:black_album, "Black Album", "title"],
    artists: [:metallica, "Metallica", "name"],
    tracks: [:enter_sandman, "Enter Sandman", "name"]
  }.each do |resource, (label, title, field)|
    test "#{resource} bulk previews show the selected record before requesting a write" do
      record = public_send(resource, label)
      edit_path = public_send("new_bulk_actions_#{resource}_bulk_edit_path")
      delete_path = public_send("new_bulk_actions_#{resource}_bulk_destroy_path")

      assert_no_difference("AuditEvent.count") do
        get edit_path, params: { picked_ids: record.id }
        assert_response :success
        assert_select "input[type=checkbox][value='#{field}']"
        assert_includes response.body, title

        get delete_path, params: { picked_ids: record.id }
        assert_response :success
        assert_includes response.body, title
      end
    end
  end

  test "bulk operations reject an empty or oversized selection" do
    missing = Artist.maximum(:id) + 1
    get new_bulk_actions_artists_bulk_destroy_path, params: { picked_ids: "invalid,#{missing}" }
    assert_response :unprocessable_entity
    assert_includes response.body, I18n.t("workspace.no_selection")

    ids = Artist.insert_all!(Array.new(51) { |i| { name: "New Artist #{i}" } }, returning: %w[id]).rows.flatten

    assert_no_difference("Artist.count") do
      post bulk_actions_artists_bulk_destroy_index_path, params: { picked_ids: ids.join(",") }
      assert_response :unprocessable_entity
      assert_includes response.body, I18n.t("workspace.selection_limit", count: 50)
    end
  end

  test "a missing track change or a restricted deletion leaves records untouched" do
    track = tracks(:enter_sandman)

    assert_no_difference("AuditEvent.count") do
      post bulk_actions_tracks_bulk_edit_index_path, params: { picked_ids: track.id }
      assert_response :unprocessable_entity
    end

    assert_equal "Enter Sandman", track.reload.name

    empty_artist = Artist.create!(id: 1, name: "Removable")
    catalog_artist = artists(:metallica)

    assert_no_difference(["Artist.count", "AuditEvent.count"]) do
      post bulk_actions_artists_bulk_destroy_index_path, params: { picked_ids: "#{empty_artist.id},#{catalog_artist.id}" }
      assert_response :unprocessable_entity
    end

    assert_equal "Removable", empty_artist.reload.name
  end

  test "bulk form tool renders only editable fields for the requested resource" do
    get tools_bulk_edit_index_path, params: { model: "Album", fields: "id,title,artist,invalid" }
    assert_response :success
    assert_select "input[name='album[title]']"
    assert_select "select[name='album[artist_id]']"
    assert_select "input[name='album[id]'], input[name='album[invalid]']", count: 0
  end

  test "bulk form tool rejects malformed requests and non-catalog models" do
    [
      { model: "Album" },
      { fields: "name" },
      { model: "MissingResource", fields: "name" },
      { model: "User", fields: "name" }
    ].each do |request_params|
      get tools_bulk_edit_index_path, params: request_params
      assert_response :bad_request
      assert response.parsed_body["error"].present?
    end

    sign_in_regular_user
    get tools_bulk_edit_index_path(format: :json), params: { model: "Album", fields: "title" }
    assert_response :forbidden
    assert_equal "Forbidden", response.parsed_body.fetch("error")
  end

  test "workspace panels keep the selected mode and carry the resource's action paths" do
    get "/tools/offcanvas/display_settings", params: { model: "Album", mode: "table" }
    assert_response :success
    assert_select "#display-settings button.btn-success .bi-list"
    assert_select "div[data-sorting-model-value='Album']"

    get "/tools/offcanvas/bulk_actions", params: { model: "Album" }
    assert_response :success
    assert_select "#bulk-actions a[data-href='#{new_bulk_actions_albums_bulk_edit_path}']"
    assert_select "#bulk-actions a[data-href='#{new_bulk_actions_albums_bulk_destroy_path}']"

    get "/tools/offcanvas/bulk_actions", params: { model: "MissingResource" }
    assert_response :bad_request
  end

  test "saved views reject incompatible query parameter shapes" do
    assert_no_difference("SavedView.count") do
      post saved_views_path, params: {
        saved_view: { name: "Malformed", resource: "albums", query_string: "artist_ids=1&artist_ids[]=2" }
      }

      assert_response :bad_request
    end
  end

  test "a user can remove their saved view and returns to the same catalog" do
    view = users(:admin_user).saved_views.create!(name: "Tracks view", resource: "tracks", query_string: "q=Rock")

    assert_difference("SavedView.count", -1) do
      delete saved_view_path(view)
    end

    assert_redirected_to tracks_path
  end

  test "an invalid return query falls back to the catalog path" do
    get album_path(albums(:black_album)), params: { return_query: "artist_ids=1&artist_ids[]=2" }

    assert_response :success
    assert_select "a[href='#{albums_path}']", text: I18n.t("workspace.back_to_results")
  end
end
