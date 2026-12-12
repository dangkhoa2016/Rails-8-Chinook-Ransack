require "test_helper"

class WorkspaceDashboardTest < ActionDispatch::IntegrationTest
  test "website title and navigation display the full brand in both locales" do
    sign_in_regular_user
    %w[en vi].each do |locale|
      get root_path, params: { locale: locale }
      assert_response :success
      assert_select "title", text: "Chinook Management"
      assert_select ".workspace-brand", text: "Chinook Management"
      assert_select "#workspace-navigation-label", text: "Chinook Management"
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
end
