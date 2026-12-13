class ReportsController < ApplicationController
  include CsvExportable

  def show
    @report = params[:report].to_s.to_sym
    raise ActiveRecord::RecordNotFound unless ReportsHelper::PAGES.key?(@report)

    authorize @report, request.format.csv? ? :export? : :show?, policy_class: ReportPolicy
    @filters = Reports::Filters.new(params, @report)
    @result = Reports::Query.new(@report, @filters)
    @filter_params = { range: @filters.range, group_by: @filters.group_by,
                       country: @filters.country, genre: @filters.genre }.compact
    @filter_params.merge!(from: @filters.from&.iso8601, to: @filters.to&.iso8601) if @filters.range == "custom"
    respond_to do |format|
      format.html do
        @countries = Invoice.distinct.order(:billing_country).pluck(:billing_country).compact if @report != :administration
        @genres = Genre.order(:name).pluck(:name, :id) if @report == :music
        if @filters.valid? && params[:drill].present?
          section = @result.sections.find { |item| item.key.to_s == params[:drill] }
          raise ActiveRecord::RecordNotFound unless section && params[:row].is_a?(String)

          @detail, @detail_label, @detail_value = @result.row_detail(section, params[:row])
          raise ActiveRecord::RecordNotFound unless @detail

          @metric = @detail.key
          @drill_params = { drill: section.key, row: params[:row] }
        elsif @filters.valid? && params[:metric].present?
          @metric = @result.metrics.keys.find { |key| key.to_s == params[:metric] }
          raise ActiveRecord::RecordNotFound unless @metric

          @detail = @result.metric_detail(@metric)
        end
        if @filters.valid? && turbo_frame_request?
          section = @detail || @result.sections.find { |item| item.key.to_s == params[:section] }
          if section && turbo_frame_request_id == "report-table-#{section.key}"
            return render partial: "table", locals: { section: section }
          end
        end
        render :show, status: @filters.valid? ? :ok : :unprocessable_entity
        if @filters.valid? && !turbo_frame_request? && !@drill_params && params[:apply].is_a?(String) && params[:apply].present?
          AuditEvent.create!(user: current_user, action: "filter", resource_type: "Report/#{@report}",
                             resource_id: 0, changed_fields: @filter_params.keys.map(&:to_s))
        end
      end
      format.csv do
        return head :unprocessable_entity unless @filters.valid?

        csv = report_csv
        AuditEvent.create!(user: current_user, action: "export", resource_type: "Report/#{@report}",
                           resource_id: 0, changed_fields: @filter_params.keys.map(&:to_s))
        send_data csv, filename: "chinook-#{@report}.csv", type: "text/csv; charset=utf-8"
      end
    end
  end

  private

  def report_csv
    CSV.generate do |csv|
      csv << [t("reports.title"), t("reports.pages.#{@report}")]
      @filter_params.each { |key, value| csv << [key, csv_value(value)] }
      csv << []
      @result.metrics.each { |key, value| csv << [t("reports.labels.#{key}"), value] }
      @result.sections.each do |section|
        csv << []
        csv << [t("reports.sections.#{section.key}")]
        csv << section.columns.map { |column| t("reports.labels.#{column}") }
        section.rows.each { |row| csv << row.map { |value| csv_value(value) } }
      end
    end
  end

  def handle_not_authorized(exception)
    return head :forbidden if request.format.csv?

    super
  end
end
