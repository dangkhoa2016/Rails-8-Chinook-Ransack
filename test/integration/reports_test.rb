require "test_helper"
require "csv"

class ReportsTest < ActionDispatch::IntegrationTest
  test "all report pages render in both languages with real metrics and chart data" do
    sign_in_admin
    %w[en vi].each do |locale|
      ReportsHelper::PAGES.each_key do |name|
        get report_path(report: name), params: { locale: locale }
        assert_response :success
        assert_select "h1", text: I18n.t("reports.pages.#{name}", locale: locale)
        assert_select "#report-metrics [data-report-metric]", minimum: 1
        assert_select "canvas[data-report-chart-target=canvas]", minimum: 1
        assert_no_match(/translation missing/i, response.body)
      end
    end
  end

  test "navigation and direct report access honor configured grants" do
    sign_in_regular_user
    get root_path
    assert_select "a[href=?]", reports_path, count: 0
    get reports_path
    assert_redirected_to root_path
    get report_path(report: :sales, format: :csv)
    assert_response :forbidden
    roles(:user).permissions << permissions(:reports_sales)
    get report_path(report: :sales)
    assert_response :success
    assert_select "a[href=?]", report_path(report: :sales), minimum: 1
    assert_select "a[href=?]", report_path(report: :administration), count: 0
    get report_path(report: :administration)
    assert_redirected_to root_path
    get report_path(report: :sales, format: :csv)
    assert_response :forbidden
    roles(:user).permissions << permissions(:reports_export)
    get report_path(report: :sales, format: :csv)
    assert_response :success
    get report_path(report: :customers, format: :csv)
    assert_response :forbidden
  end

  test "filtered CSV and HTML agree and invalid filters never expose totals" do
    sign_in_admin
    filter = { range: "custom", from: "2024-01-15", to: "2024-01-15", group_by: "day", locale: "en" }
    get report_path(report: :sales), params: filter
    assert_response :success
    assert_select '[data-report-metric="revenue"] strong', text: "$1.98"
    get report_path(report: :sales, format: :csv), params: filter
    assert_response :success
    assert_includes response.media_type, "text/csv"
    assert_includes CSV.parse(response.body), ["Invoice revenue", "1.98"]
    get report_path(report: :sales), params: filter.merge(to: "2023-01-01")
    assert_response :unprocessable_entity
    assert_select "#report-metrics", count: 0
    get report_path(report: :sales, format: :csv), params: filter.merge(to: "bad")
    assert_response :unprocessable_entity
  end

  test "CSV prevents spreadsheet formulas in customer names" do
    sign_in_admin
    customers(:john_doe).update!(first_name: "=1+1")
    get report_path(report: :customers, format: :csv), params: { locale: "en" }
    assert_response :success
    assert(CSV.parse(response.body).any? { |row| row.first == "'=1+1 Doe" })
  end

  test "signed out users must authenticate before seeing reports" do
    get reports_path
    assert_redirected_to new_user_session_path
  end
end
