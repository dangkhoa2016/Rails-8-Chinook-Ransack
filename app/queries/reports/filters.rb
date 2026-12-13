module Reports
  class Filters
    PERIODS = %w[day month quarter year].freeze
    attr_reader :from, :to, :group_by, :country, :genre, :range

    def initialize(params, report)
      @report = report
      @invalid = false
      @range = scalar(params, :range, "all")
      @group_by = scalar(params, :group_by, "month")
      @country = scalar(params, :country, "") unless administration?
      @genre = scalar(params, :genre, "") if report == :music
      @invalid ||= !%w[all latest custom].include?(range) || !PERIODS.include?(group_by)
      start_date = scalar(params, :from, "")
      end_date = scalar(params, :to, "")
      @range = "custom" if range == "all" && (start_date.present? || end_date.present?)
      if range == "custom"
        @from = parse_date(start_date)
        @to = parse_date(end_date)
        @invalid ||= from.nil? || to.nil? || from > to
      elsif range == "latest"
        latest = administration? ? AuditEvent.maximum(:created_at) : Invoice.maximum(:invoice_date)
        if latest
          @from = latest.to_date.beginning_of_year
          @to = latest.to_date.end_of_year
        end
      end
      @invalid ||= genre.present? && !genre.match?(/\A[1-9]\d{0,17}\z/)
    end

    def valid? = !@invalid

    def invoices
      relation = within(Invoice.all, :invoice_date)
      country.present? ? relation.where(billing_country: country) : relation
    end

    def events = within(AuditEvent.all, :created_at)
    def registrations = events.where(action: "register", resource_type: "User")

    def tracks
      genre.present? ? Track.where(genre_id: genre) : Track.all
    end

    def period(column)
      # Column names are supplied only by query code; period is allowlisted above.
      if group_by == "quarter"
        Arel.sql("strftime('%Y', #{column}) || '-Q' || ((CAST(strftime('%m', #{column}) AS INTEGER) + 2) / 3)")
      else
        pattern = { "day" => "%Y-%m-%d", "month" => "%Y-%m", "year" => "%Y" }.fetch(group_by)
        Arel.sql("strftime('#{pattern}', #{column})")
      end
    end

    private

    def administration? = @report == :administration

    def within(relation, column)
      return relation.none unless valid?
      return relation if from.nil?

      relation.where(column => from.in_time_zone...to.next_day.in_time_zone)
    end

    def scalar(params, key, default)
      value = params[key]
      return default if value.nil?
      return value if value.is_a?(String) && value.length <= 200

      @invalid = true
      default
    end

    def parse_date(value)
      return unless value.match?(/\A\d{4}-\d{2}-\d{2}\z/)

      date = Date.iso8601(value)
      date if date.year.between?(1, 9998)
    rescue ArgumentError
      nil
    end
  end
end
