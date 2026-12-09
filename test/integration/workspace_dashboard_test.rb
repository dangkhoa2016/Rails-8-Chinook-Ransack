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
