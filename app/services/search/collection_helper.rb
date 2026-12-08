module Search
  module CollectionHelper
    def get_collection_by_model_ids(model, ids, includes = nil)
      return [] if ids.blank? || model.blank?

      model_class = get_model_class(model)
      return [] unless model_class

      records = model_class.includes(includes).where(id: ids).index_by { |record| record.id.to_s }
      ids.filter_map do |id|
        record = records[id.to_s]
        [get_display_name(record, includes), record.id] if record
      end
    end

    def get_model_class(model)
      model = model.to_s.gsub(/_ids\z/, '')
      "::#{model.classify}".constantize rescue nil
    end

    def get_display_name(record, _includes = nil)
      return '' unless record.present?

      %i[name title full_name display_name].each do |method|
        return record.public_send(method) if record.respond_to?(method)
      end

      record.to_s
    end

    def parse_date_range_between(value)
      lower, upper = range_bounds(value)
      { min_value: parse_filter_date(lower), max_value: parse_filter_date(upper) }
    end

    def parse_number_range_between(value)
      lower, upper = range_bounds(value, whitespace: true)
      { min_value: parse_filter_number(lower), max_value: parse_filter_number(upper) }
    end

    def parse_filter_date(value)
      candidate = value.to_s.strip
      return unless candidate.match?(/\A(?:\d{4}[-\/]\d{1,2}[-\/]\d{1,2}|\d{1,2}[-\/]\d{1,2}[-\/]\d{4}|\d{1,2}\s+[A-Za-z.]{3,9}\s+\d{4})\z/)

      format_date(Date.parse(candidate))
    rescue Date::Error
      nil
    end

    def range_bounds(value, whitespace: false)
      return value if value.is_a?(Array)
      return [] unless value.is_a?(String)

      if whitespace && !value.match?(/[,;]/)
        value.split
      else
        value.split(/[,;]/, -1)
      end
    end

    def parse_filter_number(value)
      candidate = value.to_s.strip
      return unless candidate.match?(/\A-?\d+(?:\.\d+)?\z/)

      candidate.include?('.') ? BigDecimal(candidate) : Integer(candidate, 10)
    end

    def format_date(date)
      return if date.blank?
      date.strftime('%Y-%m-%d')
    end
  end
end
