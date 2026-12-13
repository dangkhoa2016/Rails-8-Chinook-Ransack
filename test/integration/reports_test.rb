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
    event = AuditEvent.where(resource_type: "Report/sales", action: "export").sole
    assert_equal users(:admin_user), event.user
    assert_includes event.changed_fields, "from"
    assert_not_includes event.changed_fields, "2024-01-15"
    get report_path(report: :sales), params: filter.merge(to: "2023-01-01")
    assert_response :unprocessable_entity
    assert_select "#report-metrics", count: 0
    get report_path(report: :sales, format: :csv), params: filter.merge(to: "bad")
    assert_response :unprocessable_entity
  end

  test "overview dates, tabs and filtered metric detail links" do
    sign_in_admin
    filter = { range: "all", from: "2024-01-15", to: "2024-01-15", group_by: "month", locale: "en" }
    get reports_path, params: filter
    assert_response :success
    assert_select "select#range option[selected][value=custom]"
    assert_select '[data-report-metric="revenue"] strong', text: "$1.98"
    assert_select "#report-metrics.report-overview-metrics [data-report-metric] a[target=_blank][rel=noopener]", count: 8
    assert_select "[role=tab]", count: 3
    assert_select ".tab-pane.active", count: 1
    paths = css_select("#report-metrics a").map { |link| link["href"] }
    assert_equal 8, paths.size
    paths.each do |path|
      assert_includes path, "range=custom"
      get path
      assert_response :success
      assert_select "#report-metrics", count: 0
      assert_select "tbody tr", minimum: 1
      assert_no_match(/translation missing/i, response.body)
    end
    get reports_path, params: filter.merge(metric: "invoices")
    assert_select "tbody tr", count: 1
    assert_select "tbody a[href=?]", invoice_path(invoices(:invoice_one)), count: 1
    get reports_path, params: filter.merge(to: "")
    assert_response :unprocessable_entity
    get reports_path, params: { metric: "unknown" }
    assert_redirected_to root_path
    get reports_path, params: filter.merge(from: "1900-01-01", to: "1900-01-02", metric: "invoices")
    assert_response :success
    assert_select "tbody tr", count: 0
  end

  test "overview row drill-downs retain the selected period, country and genre" do
    sign_in_admin
    invoices(:invoice_two).update!(billing_country: "Canada")
    filter = { range: "custom", from: "2024-01-01", to: "2024-02-29", group_by: "month" }
    get reports_path, params: filter
    { revenue_trend: ["2024-01", 1], countries: ["USA", 1], genre_sales: ["Metal", 2] }.each do |key, (label, count)|
      assert_select "#report-table-#{key} tbody tr a[target=_blank]", minimum: 1
      link = css_select("#report-table-#{key} tbody a").find { |a| a.text == label }
      assert link
      get link["href"]
      assert_response :success
      assert_select "h2", text: /#{label}/
      assert_select "tbody tr", count: count
      assert_select "tbody a[data-turbo-frame=_top]", count: count
      get reports_path, params: filter
    end
    get reports_path, params: filter.merge(drill: "countries", row: "not-a-group")
    assert_redirected_to root_path
    get reports_path, params: filter.merge(country: "Canada", drill: "countries", row: "USA".to_json)
    assert_redirected_to root_path
    get reports_path, params: filter.merge(section: "revenue_trend", page: 1),
        headers: { "Turbo-Frame" => "report-table-revenue_trend" }
    assert_response :success
    assert_select "turbo-frame#report-table-revenue_trend", count: 1
    assert_select "canvas, #report-metrics, [role=tab]", count: 0
    assert_select "tbody tr", count: 2
  end

  test "all report metrics and chart rows open scoped detail pages" do
    sign_in_admin
    AuditEvent.create!(user: users(:admin_user), action: "update", resource_type: "Track", resource_id: tracks(:enter_sandman).id)
    ReportsHelper::PAGES.each_key do |name|
      get report_path(report: name), params: { locale: "en" }
      assert_response :success
      assert_select "[role=tab]", count: Reports::Query.new(name, Reports::Filters.new({}, name)).sections.size
      assert_select ".tab-pane.active", count: 1
      assert_select "#report-metrics.report-overview-metrics"
      links = css_select("#report-metrics a, .tab-pane tbody a")
      assert links.any?
      links.each do |link|
        assert_equal "_blank", link["target"]
        get link["href"]
        assert_response :success, link["href"]
        assert_select "#report-metrics", count: 0
        assert_select "h2", minimum: 1
        assert_no_match(/translation missing/i, response.body)
      end
    end
  end

  test "music details retain genre scope and administration cannot be accessed by viewers" do
    sign_in_admin
    get report_path(report: :music), params: { genre: genres(:metal).id, metric: "tracks" }
    assert_response :success
    assert_select "tbody tr", count: 3
    assert_select "tbody", text: /Enter Sandman/
    assert_select "tbody", text: /Stairway to Heaven/, count: 0
    get report_path(report: :music), params: { genre: genres(:metal).id, metric: "item_revenue" }
    assert_select "tbody tr", count: 2
    sign_in_regular_user
    get report_path(report: :administration), params: { metric: "users" }
    assert_redirected_to root_path
    get report_path(report: :administration), params: { section: "user_roles", page: 1 },
        headers: { "Turbo-Frame" => "report-table-user_roles" }
    assert_redirected_to root_path
  end

  test "explicit report filters audit only valid submissions and administration explains empty activity" do
    sign_in_admin
    AuditEvent.delete_all
    get report_path(report: :administration)
    assert_response :success
    assert_select ".tab-pane p", text: I18n.t("reports.no_activity_in_scope"), count: 4
    assert_select ".tab-pane a[href=?]", audit_events_path, count: 4
    assert_no_difference("AuditEvent.count") do
      get reports_path
      get reports_path, params: { range: "all", section: "countries", page: 1 }, headers: { "Turbo-Frame" => "report-table-countries" }
      get reports_path, params: { apply: "Apply filters", range: "custom", from: "bad", to: "2024-01-01" }
      assert_response :unprocessable_entity
    end
    assert_difference("AuditEvent.count", 1) do
      get report_path(report: :sales), params: { apply: "Apply filters", country: "USA", range: "all" }
      assert_response :success
    end
    event = AuditEvent.last
    assert_equal ["filter", "Report/sales", users(:admin_user).id], [event.action, event.resource_type, event.user_id]
    assert_includes event.changed_fields, "country"
    assert_not_includes event.changed_fields, "USA"
    get report_path(report: :administration)
    %w[activity_trend activity_actions activity_resources user_activity].each do |key|
      assert_select "#pane-#{key} canvas", count: 1
    end
  end

  test "CSV prevents spreadsheet formulas in customer names" do
    sign_in_admin
    customers(:john_doe).update!(first_name: "=1+1")
    get report_path(report: :customers, format: :csv), params: { locale: "en" }
    assert_response :success
    assert(CSV.parse(response.body).any? { |row| row.first == "'=1+1 Doe" })
  end

  test "drill-down links and paginated tables retain record identity and export all rows" do
    sign_in_admin
    original = tracks(:enter_sandman)
    22.times do |index|
      original.dup.tap { |track| track.name = "Unsold report track #{index.to_s.rjust(2, '0')}" }.save!
    end
    get report_path(report: :music), params: { locale: "en", section: "unsold_catalog", page: 2 }
    assert_response :success
    assert_select "#report-unsold_catalog tbody tr", count: Track.where.not(id: InvoiceLine.select(:track_id)).count - 20
    assert_select "#report-unsold_catalog a", text: "Unsold report track 21"
    get report_path(report: :music, format: :csv), params: { locale: "en", section: "unsold_catalog", page: 2 }
    assert_response :success
    assert_equal(22, CSV.parse(response.body).count { |row| row.first.to_s.start_with?("Unsold report track ") })
    get report_path(report: :customers)
    link = css_select("#report-customer_spending tbody a").find { |item| item.text == customers(:john_doe).full_name }
    assert link
    get link["href"]
    assert_select "tbody a[href=?]", invoice_path(invoices(:invoice_one)), count: 1
  end

  test "signed out users must authenticate before seeing reports" do
    get reports_path
    assert_redirected_to new_user_session_path
  end
end
