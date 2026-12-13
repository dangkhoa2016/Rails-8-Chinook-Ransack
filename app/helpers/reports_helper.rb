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

  def report_cell(section, row_index, column_index, value)
    formatted = report_value(value, currency: section.currency.include?(column_index))
    return formatted unless column_index.zero?

    if !@metric
      link_to formatted, report_destination(@report, **@filter_params, drill: section.key, row: @result.row_key(section, row_index)),
              target: "_blank", rel: "noopener", data: { turbo: false }
    elsif section.record_model
      id = section.record_ids.fetch(row_index)
      destination = case section.record_model.name
      when "User" then admin_user_path(id)
      when "Role" then edit_admin_role_path(id)
      else public_send("#{section.record_model.model_name.singular_route_key}_path", id)
      end
      link_to formatted, destination, data: { turbo_frame: "_top" }
    else
      formatted
    end
  end

  def report_page(section)
    requested_page = params[:section] == section.key.to_s ? params[:page].to_s : "1"
    page = requested_page.match?(/\A[1-9]\d{0,8}\z/) ? requested_page.to_i : 1
    total_pages = [(section.rows.length.to_f / PAGE_SIZE).ceil, 1].max
    [page.clamp(1, total_pages), total_pages]
  end

  def report_chart_data(section)
    index = section.columns.index(:revenue) || section.columns.index(:item_revenue) || section.columns.index(:quantity) || section.columns.index(:price) || section.columns.length - 1
    type = section.chart == :doughnut && section.rows.size > 10 ? :bar : section.chart
    rows = type == :line ? section.rows.last(120) : section.rows.first(10)
    { labels: rows.map { |row| row[0...index].reject { |part| part.is_a?(Numeric) }.map { |part| part || t("reports.unknown") }.join(" · ") },
      values: rows.map { |row| row[index].to_f },
      label: t("reports.labels.#{section.columns[index]}"), type: type.to_s }
  end
end
