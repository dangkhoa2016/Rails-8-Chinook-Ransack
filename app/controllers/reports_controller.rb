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
        render :show, status: @filters.valid? ? :ok : :unprocessable_entity
      end
      format.csv do
        return head :unprocessable_entity unless @filters.valid?

        send_data report_csv, filename: "chinook-#{@report}.csv", type: "text/csv; charset=utf-8"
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
