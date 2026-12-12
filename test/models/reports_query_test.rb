require "test_helper"

class ReportsQueryTest < ActiveSupport::TestCase
  def report(name, params = {})
    Reports::Query.new(name, Reports::Filters.new(params, name))
  end

  test "sales do not multiply invoice totals and quantity is included in item revenue" do
    invoice_lines(:line_one).update!(quantity: 3)
    result = report(:sales)
    assert_equal 2.97, result.metrics[:revenue].to_f
    assert_equal 4.95, result.metrics[:item_revenue].to_f
    assert_equal(-1.98, result.metrics[:revenue_difference].to_f)
    assert_equal 5, result.metrics[:tracks_sold]
    assert_equal([["2024-01", 1.98], ["2024-02", 0.99]], result.sections.first.rows.map { |label, value| [label, value.to_f] })
  end

  test "custom boundaries, country, latest year and period grouping" do
    result = report(:sales, range: "custom", from: "2024-01-15", to: "2024-01-15", group_by: "day")
    assert_equal 1, result.metrics[:invoices]
    assert_equal "2024-01-15", result.sections.first.rows.first.first
    assert_equal 0, report(:sales, country: "missing").metrics[:invoices]
    assert_equal 2, report(:sales, range: "latest").metrics[:invoices]
    assert_equal "2024-Q1", report(:sales, group_by: "quarter").sections.first.rows.first.first
    assert_equal "2024", report(:sales, group_by: "year").sections.first.rows.first.first
  end

  test "invalid filters do not widen the query" do
    [{ range: "custom", from: "bad", to: "2024-01-01" },
     { range: "custom", from: "2024-02-30", to: "2024-03-01" },
     { range: "custom", from: "2024-02-01", to: "2024-01-01" },
     { range: [] }, { group_by: "sql" }, { range: "unknown" }].each do |params|
      filters = Reports::Filters.new(params, :sales)
      assert_not filters.valid?
      assert_empty filters.invoices
      assert_empty report(:sales, params).metrics
    end
    assert_not Reports::Filters.new({ genre: "1 OR 1" }, :music).valid?
  end

  test "administration groups audit events and uses the latest recorded activity year" do
    AuditEvent.create!(user: users(:admin_user), action: "update", resource_type: "Track", resource_id: tracks(:enter_sandman).id, created_at: Time.utc(2024, 1, 15))
    AuditEvent.create!(action: "reset", resource_type: "ChinookData", resource_id: 0, created_at: Time.utc(2025, 2, 12))
    result = report(:administration, range: "latest", group_by: "year")
    assert_equal 1, result.metrics[:activity]
    assert_equal 1, result.metrics[:demo_resets]
    assert_equal [["2025", 1]], result.sections.find { |s| s.key == :activity_trend }.rows
    assert_equal [[nil, 1]], result.sections.find { |s| s.key == :user_activity }.rows
    assert_equal 2, report(:administration).metrics[:activity]
  end

  test "customer segmentation, drill-down identities and effective role grants use live records" do
    result = report(:customers)
    assert_equal Customer.count, result.sections.find { |s| s.key == :purchase_frequency }.rows.sum(&:last)
    spending = result.sections.find { |s| s.key == :customer_spending }
    assert_equal Customer, spending.record_model
    assert_equal customers(:john_doe).id, spending.record_ids.first
    assert_equal 4, spending.rows.first.length
    permissions = report(:administration).sections.find { |s| s.key == :role_permissions }
    assert_equal Permission::KEYS.size, permissions.rows.to_h.fetch(roles(:admin).name)
    user = users(:regular_user)
    user.update!(locked_at: Time.current)
    assert_equal 1, report(:administration).metrics[:locked_accounts]
    assert_equal User.count - 1, report(:administration).metrics[:active_accounts]
  end

  test "all six reports produce actual grouped data" do
    assert_equal 2, report(:overview).metrics[:purchasing_customers]
    assert_equal 2, report(:customers).metrics[:purchasing_customers]
    assert_equal 2, report(:customers).sections.find { |s| s.key == :first_purchases }.rows.sum(&:last)
    music = report(:music)
    assert_equal Track.count, music.metrics[:tracks]
    assert_equal 3, music.metrics[:tracks_sold]
    assert_equal 2, report(:music, genre: genres(:metal).id.to_s).metrics[:tracks_sold]
    assert_equal 1, report(:employees).metrics[:support_representatives]
    assert_equal User.count, report(:administration).metrics[:users]
  end
end
