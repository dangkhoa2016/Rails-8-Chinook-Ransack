module ReportsHelper
  PAGES = { overview: "pie-chart", sales: "graph-up", customers: "people",
            music: "music-note-list", employees: "person-vcard", administration: "shield-check" }.freeze
  CURRENCY_METRICS = %i[revenue average_invoice average_spending item_revenue revenue_difference average_price].freeze
  PAGE_SIZE = 20

  def report_destination(name, **options)
    name == :overview ? reports_path(**options) : report_path(report: name, **options)
  end

  def report_value(value, currency: false)
    return t("reports.unknown") if value.nil?
    return number_to_currency(value, unit: "$", precision: 2) if currency
    return number_with_delimiter(value) if value.is_a?(Numeric)

    value
  end

  def report_page(section)
    requested_page = params[:section] == section.key.to_s ? params[:page].to_s : "1"
    page = requested_page.match?(/\A[1-9]\d{0,8}\z/) ? requested_page.to_i : 1
    total_pages = [(section.rows.length.to_f / PAGE_SIZE).ceil, 1].max
    [page.clamp(1, total_pages), total_pages]
  end

  def report_chart_data(section)
    index = section.columns.index(:revenue) || section.columns.index(:item_revenue) || section.columns.index(:quantity) || section.columns.length - 1
    rows = section.chart == :line ? section.rows.last(120) : section.rows.first(10)
    { labels: rows.map { |row| row[0...index].reject { |part| part.is_a?(Numeric) }.map { |part| part || t("reports.unknown") }.join(" · ") },
      values: rows.map { |row| row[index].to_f },
      label: t("reports.labels.#{section.columns[index]}"), type: section.chart.to_s }
  end
end
