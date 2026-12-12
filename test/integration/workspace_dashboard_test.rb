require "test_helper"

class WorkspaceDashboardTest < ActionDispatch::IntegrationTest
  test "website title and navigation display the full brand in both locales" do
    sign_in_regular_user
    %w[en vi].each do |locale|
      get root_path, params: { locale: locale }
      assert_response :success
      assert_select "title", text: "Rails 8 Chinook Ransack"
      assert_select ".workspace-brand", text: "Rails 8 Chinook Ransack"
      assert_select "#workspace-navigation-label", text: "Rails 8 Chinook Ransack"
    end
  end

  test "only administrators see live administration metrics" do
    sign_in_admin
    AuditEvent.create!(user: users(:admin_user), action: "update", resource_type: "User", resource_id: users(:regular_user).id, changed_fields: [])
    %w[en vi].each do |locale|
      get root_path, params: { locale: locale }
      assert_response :success
      assert_select "#administration-metrics .workspace-metric", 3
      assert_select "#administration-metrics a[href=?] strong", admin_users_path, text: User.count.to_s
      assert_select "#administration-metrics a[href=?] strong", admin_roles_path, text: Role.count.to_s
      assert_select "#administration-metrics a[href=?] strong", audit_events_path, text: AuditEvent.count.to_s
    end
    sign_in_regular_user
    get root_path
    assert_response :success
    assert_select "#administration-metrics", 0
    assert_select ".workspace-metric", 4
  end

  test "the dashboard reports catalog sizes and aggregates invoices and genres" do
    sign_in_regular_user
    get root_path

    assert_response :success
    assert_select ".workspace-metric[href='#{albums_path}'] strong", text: "4"
    assert_select ".workspace-metric[href='#{tracks_path}'] strong", text: "5"
    assert_select ".workspace-metric[href='#{invoices_path}'] strong", text: "2"
    assert_includes response.body, "$1.98"
    assert_includes response.body, "Metal"
  end

  test "catalog navigation and dashboard use localized collection labels" do
    sign_in_regular_user
    labels = {
      "en" => ["Artists", "Albums", "Tracks", "Genres", "Media Types", "Playlists", "Playlist tracks",
        "Customers", "Invoices", "Invoice Lines", "Employees"],
      "vi" => ["Nghệ sĩ", "Bộ sưu tập", "Bài hát", "Thể loại", "Loại phương tiện", "Danh sách phát",
        "Bài hát trong danh sách phát", "Khách hàng", "Hóa đơn", "Chi tiết hóa đơn", "Nhân viên"]
    }
    paths = [artists_path, albums_path, tracks_path, genres_path, media_types_path, playlists_path,
      playlist_tracks_path, customers_path, invoices_path, invoice_lines_path, employees_path]
    labels.each do |locale, expected|
      get root_path, params: { locale: locale }
      assert_response :success
      paths.zip(expected).each do |path, label|
        assert_select "#workspace-navigation a[href=?] span", path, text: label
      end
      [albums_path, tracks_path, customers_path, invoices_path].each do |path|
        assert_select ".workspace-metric[href=?] .workspace-metric-label", path, text: expected[paths.index(path)]
      end
      get playlist_tracks_path
      assert_response :success
      assert_select "h1", text: expected[paths.index(playlist_tracks_path)]
    end
  end

end
