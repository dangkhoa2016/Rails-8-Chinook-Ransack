require "application_system_test_case"

class ReportsSystemTest < ApplicationSystemTestCase
  test "administrator can browse charts, change theme and apply report filters" do
    login_as users(:admin_user), scope: :user
    visit reports_path(locale: "en")
    assert_selector "h1", text: "Overview"
    assert_selector "[data-report-metric='revenue']", text: "$2.97", wait: 15
    assert_selector "canvas", minimum: 1
    assert_chart_rendered
    page.execute_script("document.documentElement.dataset.bsTheme = 'dark'")
    assert_chart_rendered
    visit report_path(report: :sales, locale: "en")
    select "Custom dates", from: "range"
    # Native date inputs use locale-dependent keyboard order in Chromium.
    %w[from to].each do |id|
      page.execute_script("document.getElementById(arguments[0]).value = arguments[1]", id, "2024-01-15")
      assert_equal "2024-01-15", find("##{id}").value
    end
    click_button "Apply filters"
    assert_selector "[data-report-metric='revenue']", text: "$1.98", wait: 15
    assert_selector "[data-report-metric='invoices'] strong", text: "1"
    assert_chart_rendered
    visit report_path(report: :customers, locale: "en")
    assert_chart_rendered
    click_button "Purchase frequency"
    assert_chart_rendered
    assert page.evaluate_script("Chart.getChart(document.querySelector('#pane-purchase_frequency canvas')).config.type === 'doughnut'")
    visit report_path(report: :music, locale: "vi")
    assert_selector "h1", text: "Phân tích âm nhạc"
    assert_chart_rendered
    window = page.current_window
    original_size = window.size
    window.resize_to(390, 844)
    assert_operator page.evaluate_script("document.documentElement.scrollWidth"), :<=, 390
  ensure
    window&.resize_to(*original_size) if original_size
  end

  test "overview switches custom dates, chart tabs and responsive metric layout" do
    login_as users(:admin_user), scope: :user
    visit reports_path(locale: "en")
    assert_selector "#report-metrics [data-report-metric]", count: 8
    assert_equal 4, page.evaluate_script("getComputedStyle(document.querySelector('#report-metrics')).gridTemplateColumns.split(' ').length")
    %w[from to].each do |id|
      page.execute_script("const input = document.getElementById(arguments[0]); input.value = '2024-01-15'; input.dispatchEvent(new Event('input', { bubbles: true }))", id)
    end
    assert_equal "custom", find("#range").value
    click_button "Apply filters"
    assert_selector "[data-report-metric='revenue'] strong", text: "$1.98", wait: 15
    click_button "Sales by billing country"
    assert_selector "#pane-countries.active canvas", visible: true
    click_button "Genre sales (item revenue)"
    assert_selector "#pane-genre_sales.active canvas", visible: true
    assert_chart_rendered
    window = page.current_window
    original_size = window.size
    window.resize_to(390, 844)
    assert_equal 2, page.evaluate_script("getComputedStyle(document.querySelector('#report-metrics')).gridTemplateColumns.split(' ').length")
    assert_operator page.evaluate_script("document.documentElement.scrollWidth"), :<=, 390
    select "All available dates", from: "range"
    assert_equal "", find("#from").value
    assert_equal "", find("#to").value
    click_button "Apply filters"
    assert_selector "[data-report-metric='revenue'] strong", text: "$2.97", wait: 15
  ensure
    window&.resize_to(*original_size) if original_size
  end

  test "overview pagination replaces only the selected table frame" do
    21.times do |i|
      invoice = invoices(:invoice_one).dup
      invoice.update!(invoice_date: Date.new(2022, 1, 1) >> i, billing_country: "Country #{i}")
      genre = Genre.create!(name: "Genre #{i}")
      track = tracks(:enter_sandman).dup
      track.update!(genre: genre)
      InvoiceLine.create!(invoice: invoice, track: track, unit_price: 0.99, quantity: 1)
    end
    login_as users(:admin_user), scope: :user
    visit reports_path(locale: "en")
    page.execute_script("window.reportMetrics = document.querySelector('#report-metrics'); window.reportCharts = Array.from(document.querySelectorAll('canvas')).map(c => Chart.getChart(c)).filter(Boolean)")
    { revenue_trend: "Invoice revenue over time", countries: "Sales by billing country", genre_sales: "Genre sales (item revenue)" }.each do |key, label|
      click_button label unless key == :revenue_trend
      assert_chart_rendered
      within "#report-table-#{key}" do
        assert_selector "tbody tr", count: 20
        click_link "Next"
        assert_text "Page 2 of 2"
        assert_selector "tbody tr", count: key == :countries ? 2 : 3
        click_link "Previous"
        assert_text "Page 1 of 2"
      end
      assert_selector "#pane-#{key}.active"
      assert page.evaluate_script("window.reportMetrics === document.querySelector('#report-metrics') && window.reportCharts.every(c => Chart.getChart(c.canvas) === c)")
    end
  end

  test "all other reports retain charts and tabs on frame pagination" do
    21.times do |i|
      invoice = invoices(:invoice_one).dup
      invoice.update!(invoice_date: Date.new(2022, 1, 1) >> i, billing_country: "Country #{i}")
      AuditEvent.create!(user: users(:admin_user), action: "update", resource_type: "Track", resource_id: i, created_at: invoice.invoice_date)
      Employee.create!(employees(:general_manager).attributes.except("id", "created_at", "updated_at").merge("title" => "Title #{i}"))
    end
    21.times do |i|
      track = tracks(:enter_sandman).dup
      track.update!(name: "Unsold #{i}")
      customer = customers(:john_doe).dup
      customer.update!(last_name: "Customer #{i}", email: "report-#{i}@example.com")
    end
    login_as users(:admin_user), scope: :user
    { sales: "revenue_trend", customers: "customer_spending", music: "unsold_catalog", employees: "job_titles", administration: "activity_trend" }.each do |report, section|
      visit report_path(report: report, locale: "en", section: section)
      assert_selector "#pane-#{section}.active"
      assert_chart_rendered
      page.execute_script("window.reportMetrics = document.querySelector('#report-metrics'); window.reportCharts = Array.from(document.querySelectorAll('canvas')).map(c => Chart.getChart(c)).filter(Boolean)")
      within "#report-table-#{section}" do
        assert_selector "tbody tr", count: 20
        click_link "Next"
        assert_text "Page 2 of 2"
        assert_selector "tbody a[target=_blank]", minimum: 1
        click_link "Previous"
        assert_text "Page 1 of 2"
      end
      assert_selector "#pane-#{section}.active"
      assert page.evaluate_script("window.reportMetrics === document.querySelector('#report-metrics') && window.reportCharts.every(c => Chart.getChart(c.canvas) === c)")
    end
  end

  test "report tables do not create a vertical scrollbar for hidden captions" do
    AuditEvent.create!(user: users(:admin_user), action: "update", resource_type: "Track", resource_id: 1)
    login_as users(:admin_user), scope: :user
    window = page.current_window
    original_size = window.size

    %w[administration overview sales customers music employees].each do |report|
      visit report_path(report: report, locale: "en")
      assert_selector ".tab-pane.active .table-responsive tbody tr", minimum: 1
      assert_selector ".tab-pane.active .table-responsive tbody tr", count: 1 if report == "administration"
      [1400, 390].each do |width|
        window.resize_to(width, 900)
        %w[light dark].each do |theme|
          page.execute_script("document.documentElement.dataset.bsTheme = arguments[0]", theme)
          dimensions = page.evaluate_script(<<~JS)
            Array.from(document.querySelectorAll(".tab-pane.active .table-responsive")).map(table => ({
              client: table.clientHeight, scroll: table.scrollHeight
            }))
          JS
          assert dimensions.all? { |size| size["client"] == size["scroll"] }, "#{report} #{width} #{theme}: #{dimensions}"
        end
      end
      window.resize_to(*original_size)
    end
    visit admin_users_path(locale: "en")
    window.resize_to(390, 900)
    assert_selector ".table-responsive tbody tr", minimum: 1
    assert page.evaluate_script("(() => { const table = document.querySelector('.table-responsive'); return table.scrollWidth > table.clientWidth && table.scrollHeight === table.clientHeight })()")
  ensure
    window&.resize_to(*original_size) if original_size
  end

  private

  def assert_chart_rendered
    assert_selector "canvas", minimum: 1
    assert_selector ".tab-pane.active canvas[style]", minimum: 1, wait: 15
    assert page.evaluate_script("Array.from(document.querySelectorAll('canvas')).filter(canvas => canvas.getClientRects().length).every(canvas => window.Chart && Chart.getChart(canvas))")
  end
end
