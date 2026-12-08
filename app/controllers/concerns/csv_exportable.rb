require "csv"

module CsvExportable
  CSV_BATCH_SIZE = 500

  private

  def export_records(relation, model)
    columns = model.column_names - %w[created_at updated_at]
    table = model.arel_table
    projection = columns.map { |column| table[column] }
    records = relation.except(:includes, :preload).order(table[model.primary_key].asc)

    send_file_headers!(filename: "#{model.model_name.plural}.csv", type: "text/csv; charset=utf-8")
    self.response_body = Enumerator.new do |body|
      body << CSV.generate_line(columns)

      model.connection_pool.with_connection do
        model.uncached do
          model.transaction do
            offset = 0
            loop do
              rows = records.limit(CSV_BATCH_SIZE).offset(offset).pluck(*projection)
              break if rows.empty?

              chunk = CSV.generate do |document|
                rows.each { |row| document << row.map { |value| csv_value(value) } }
              end
              body << chunk
              break if rows.size < CSV_BATCH_SIZE

              offset += CSV_BATCH_SIZE
            end
          end
        end
      end
    end
  end

  def csv_value(value)
    if value.is_a?(String) && value.match?(/\A[[:space:]]*[=+\-@]|\A[\t\r\n]/)
      "'#{value}"
    else
      value
    end
  end
end
