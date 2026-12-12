require "test_helper"

class WorkspaceTest < ActionDispatch::IntegrationTest
  test "album results and export use the same filter and sort" do
    sign_in_regular_user
    artist = artists(:metallica)
    query = { q: "Album", artist_ids: [artist.id], sort: "title", direction: "asc" }

    get albums_path, params: query
    assert_response :success
    assert_select ".workspace-record h2", text: "Black Album", count: 1
    assert_select ".workspace-record h2", text: "Back in Black", count: 0

    get albums_path, params: query.merge(export: "csv")
    assert_response :success
    assert_equal "text/csv", response.media_type
    assert_equal(["Black Album"], CSV.parse(response.body, headers: true).map { |row| row["title"] })
  end

  test "CSV keeps sorted rows and escapes spreadsheet formulas across batches" do
    sign_in_regular_user
    album = albums(:black_album)
    titles = Array.new(501, "Zebra Batch") + ["=Batch", "Alpha Batch"]
    Album.insert_all!(titles.reverse.map { |title| { title: title, artist_id: album.artist_id } })

    get albums_path, params: {
      export: "csv", q: "Batch", sort: "title", direction: "desc"
    }

    assert_response :success
    assert_match "attachment", response.headers["Content-Disposition"]
    assert_match "albums.csv", response.headers["Content-Disposition"]
    rows = CSV.parse(response.body, headers: true)
    assert_equal titles[0...501] + ["Alpha Batch", "'=Batch"], rows.pluck("title")
    assert_equal rows[0...501].pluck("id").map(&:to_i).sort, rows[0...501].pluck("id").map(&:to_i)
  end

  test "saved views belong to the signed in user" do
    sign_in_regular_user
    post saved_views_path, params: { saved_view: { resource: "albums", name: "My albums", query_string: "q=Black&sort=title" } }
    assert_redirected_to "/albums?q=Black&sort=title"
    view = users(:regular_user).saved_views.find_by!(name: "My albums")

    sign_in_admin
    get albums_path

    assert_select ".workspace-saved-views a", text: "My albums", count: 0
    assert_no_difference("SavedView.count") { delete saved_view_path(view) }
  end

  test "regular users can browse but bulk changes require an admin" do
    sign_in_regular_user
    album = albums(:black_album)

    get albums_path
    assert_response :success
    assert_select "[data-workspace-selection-target='toolbar']", count: 0

    assert_no_difference("AuditEvent.count") do
      post bulk_actions_albums_bulk_edit_index_path, params: { picked_ids: album.id, album: { title: "Other title" } }
    end

    assert_redirected_to root_path
    assert_equal "Black Album", album.reload.title
  end

  test "admin bulk edits are atomic and recorded in the activity log" do
    sign_in_admin

    album = albums(:black_album)
    assert_difference("AuditEvent.count", 1) do
      post bulk_actions_albums_bulk_edit_index_path, params: { picked_ids: album.id, album: { title: "New title" } }
    end

    assert_response :success
    assert_equal "New title", album.reload.title
    assert_equal ["title"], AuditEvent.last.changed_fields
    assert_equal users(:admin_user), AuditEvent.last.user

    get audit_events_path
    assert_response :success
    assert_select "td", /Album #/
  end
  test "track table is default and sortable headers retain the current filters" do
    sign_in_regular_user
    genre = genres(:metal)
    get tracks_path, params: { genre_ids: genre.id, sort: "name", direction: "asc" }
    assert_response :success
    assert_select ".workspace-table tbody tr", count: Track.where(genre: genre).count
    assert_select "th[aria-sort='ascending'] a" do |links|
      query = Rack::Utils.parse_nested_query(URI.parse(links.first["href"]).query)
      assert_equal genre.id.to_s, query["genre_ids"]
      assert_equal "desc", query["direction"]
    end
    assert_select ".workspace-filter-count", text: "1"
    assert_select "a.workspace-export", text: "Export CSV"
    assert_select "#workspace-advanced .advanced-form"
    get tracks_path, params: { mode: "card" }
    assert_select ".workspace-card-grid"
  end

  test "dashboard genre links open the corresponding filtered track list" do
    sign_in_regular_user
    get root_path
    assert_response :success
    links = assert_select ".workspace-chart a", text: "Metal"
    get links.first["href"]
    assert_response :success
    assert_select ".workspace-table tbody tr", count: Track.where(genre: genres(:metal)).count
  end

  test "album cards expose metadata and admin actions without repeated edit links" do
    sign_in_admin
    get albums_path, params: { q: "Black Album" }
    assert_response :success
    assert_select ".workspace-album h2", text: "Black Album"
    assert_select ".workspace-album-artist .workspace-card-field-value", text: "Metallica"
    assert_select ".workspace-album-count .workspace-card-field-value", text: "2"
    assert_select ".workspace-record-actions .dropdown-item", text: "Edit"
  end

  test "Vietnamese album results support singular counts" do
    sign_in_regular_user
    album = albums(:master_of_puppets)
    assert_equal 1, album.tracks.count
    get albums_path, params: { locale: "vi", q: album.title }
    assert_response :success
    assert_select ".workspace-album-count .workspace-card-field-value", text: "1"
    assert_select ".workspace-title p", text: /1 kết quả/
  end

  test "Vietnamese track headers and dollar amounts retain their meaning" do
    sign_in_regular_user
    get tracks_path, params: { locale: "vi" }
    assert_response :success
    assert_select "th", text: "Nghệ sĩ"
    assert_select "th", text: /Thời lượng/
    assert_select ".workspace-table td", text: /0,99 \$/
    get root_path, params: { locale: "vi" }
    assert_response :success
    assert_select ".workspace-chart-label strong", text: /\d,\d{2} \$/
  end

  test "activity log explains empty history and remains admin only" do
    sign_in_admin
    AuditEvent.delete_all
    get audit_events_path
    assert_response :success
    assert_select "h1", text: "Activity log"
    assert_select "[role='status']", text: /No changes have been recorded yet/
    sign_in_regular_user
    get audit_events_path
    assert_redirected_to root_path
  end

  test "catalog create update and destroy generate real audit events" do
    sign_in_admin
    assert_difference("AuditEvent.count", 3) do
      post playlists_path, params: { playlist: { name: "Audit demo" } }
      playlist = Playlist.find_by!(name: "Audit demo")
      patch playlist_path(playlist), params: { playlist: { name: "Audit demo updated" } }
      delete playlist_path(playlist)
      assert_not Playlist.exists?(playlist.id)
      events = AuditEvent.where(resource_type: "Playlist", resource_id: playlist.id).order(:id)
      assert_equal %w[create update destroy], events.pluck(:action)
      assert_equal [users(:admin_user).id], events.pluck(:user_id).uniq
      assert_equal ["name"], events.second.changed_fields
    end
    get audit_events_path
    assert_response :success
    assert_select "tbody tr", count: 4
  end

  test "only supported artist filters appear as chips and in the filter count" do
    sign_in_regular_user
    get artists_path, params: { has_albums: "false", utm_source: "example.com",
                                unknown: "ignored", has_tracks: "true", mode: "table" }
    assert_response :success
    assert_select ".workspace-filter-chip", count: 1, text: /Has albums/
    assert_select ".workspace-filter-count", text: "1"
    assert_select "[data-filter-key='has_albums']", count: 1
    assert_select ".workspace-table tbody tr", text: /Unknown Artist/, count: 1
    assert_select ".workspace-table tbody tr", text: /Metallica/, count: 0
    assert_select ".workspace-filters a", text: "Clear filters" do |links|
      query = Rack::Utils.parse_nested_query(URI.parse(links.first["href"]).query)
      assert_not query.key?("has_albums")
      assert_equal "example.com", query["utm_source"]
      assert_equal "ignored", query["unknown"]
      assert_equal "true", query["has_tracks"]
      assert_equal "table", query["mode"]
    end
  end

  test "unsupported query parameters alone do not display filter controls" do
    sign_in_regular_user
    get artists_path, params: { utm_source: "example.com", has_tracks: "true",
                                playlist_id: playlists(:metal_hits).id }
    assert_response :success
    assert_select ".workspace-filter-chip", count: 0
    assert_select ".workspace-filter-count", count: 0
    assert_select ".workspace-filters", count: 0
  end

  test "track playlist context remains a removable chip" do
    sign_in_regular_user
    playlist = playlists(:metal_hits)
    get tracks_path, params: { playlist_id: playlist.id, utm_source: "example.com" }
    assert_response :success
    assert_select ".workspace-filter-chip", count: 1
    assert_select ".workspace-filter-count", text: "1"
    assert_select ".workspace-table tbody tr", count: playlist.tracks.count
    assert_select ".workspace-filter-chip-remove" do |links|
      query = Rack::Utils.parse_nested_query(URI.parse(links.first["href"]).query)
      assert_not query.key?("playlist_id")
    end
    get tracks_path, params: { playlist_id: "invalid" }
    assert_response :success
    assert_select ".workspace-filter-chip", count: 0
  end


  test "iframe locale persists through navigation and authentication without a separate cookie" do
    previous = ENV["CHINOOK_IFRAME_ENABLED"]
    ENV["CHINOOK_IFRAME_ENABLED"] = "1"
    sign_in_regular_user
    get tracks_path
    assert_select "html[lang=en]"
    get tracks_path, params: { locale: "vi" }
    assert_select "html[lang=vi]"
    assert_nil cookies[:locale]
    get albums_path
    assert_select "html[lang=vi]"
    get artists_path, params: { locale: "invalid" }
    assert_select "html[lang=vi]"
    delete destroy_user_session_path
    get new_user_session_path
    assert_select "html[lang=vi]"
    sign_in_regular_user
    get tracks_path
    assert_select "html[lang=vi]"
    get albums_path, params: { locale: "en" }
    assert_select "html[lang=en]"
    get artists_path
    assert_select "html[lang=en]"
  ensure
    ENV["CHINOOK_IFRAME_ENABLED"] = previous
  end

  test "ordinary hosting retains its locale cookie across navigation" do
    previous = ENV["CHINOOK_IFRAME_ENABLED"]
    ENV["CHINOOK_IFRAME_ENABLED"] = "0"
    sign_in_regular_user
    get tracks_path, params: { locale: "vi" }
    assert_select "html[lang=vi]"
    assert_equal "vi", cookies[:locale]
    get albums_path
    assert_select "html[lang=vi]"
    get artists_path, params: { locale: "en" }
    assert_select "html[lang=en]"
    get tracks_path
    assert_select "html[lang=en]"
  ensure
    ENV["CHINOOK_IFRAME_ENABLED"] = previous
  end

end
