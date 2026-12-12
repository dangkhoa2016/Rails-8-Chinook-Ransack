module Reports
  class Query
    LINE_REVENUE = Arel.sql("ROUND(SUM(invoice_lines.unit_price * invoice_lines.quantity), 2)")
    QUANTITY = Arel.sql("SUM(invoice_lines.quantity)")
    Section = Data.define(:key, :columns, :rows, :currency, :chart, :record_model, :record_ids)

    include Details

    attr_reader :metrics, :sections

    def initialize(report, filters)
      @report = report
      @filters = filters
      @metrics = {}
      @sections = []
      return unless filters.valid?

      public_send(report)
    end

    def overview
      sales_metrics
      add(:revenue_trend, %i[period revenue], revenue_trend, currency: [1], chart: :line)
      add(:countries, %i[country invoices revenue], country_sales, currency: [2])
      add(:genre_sales, %i[genre quantity item_revenue], ranked_lines(:genre, "genres", "name"), currency: [2], model: Genre)
    end

    def sales
      overview
      period = @filters.period("invoices.invoice_date")
      add(:invoice_trend, %i[period invoices], invoices.group(period).order(period).count.to_a, chart: :line)
      add(:cities, %i[country city invoices revenue],
          invoices.group(:billing_country, :billing_city).order(Arel.sql("SUM(total) DESC"), :billing_country, :billing_city)
            .pluck(:billing_country, :billing_city, Arel.sql("COUNT(*)"), Arel.sql("ROUND(SUM(total), 2)")), currency: [3])
      add(:artist_sales, %i[artist quantity item_revenue], ranked_lines(:artist, "artists", "name"), currency: [2], model: Artist)
      add(:album_sales, %i[album quantity item_revenue], ranked_lines(:album, "albums", "title"), currency: [2], model: Album)
    end

    def first_invoices
      invoices.where("invoices.invoice_date = (SELECT MIN(first_invoice.invoice_date) FROM invoices first_invoice WHERE first_invoice.customer_id = invoices.customer_id)")
    end

    def customers
      counts = invoices.group(:customer_id).count
      spending = invoices.group(:customer_id).sum(:total)
      people = Customer.all
      @metrics = {
        customers: people.count, purchasing_customers: counts.size,
        repeat_customers: counts.values.count { |count| count > 1 },
        inactive_customers: people.count - counts.size,
        average_spending: average(spending.values.sum, counts.size)
      }
      rows = people.order(:id).pluck(:id, :first_name, :last_name, :country).map do |id, first, last, country|
        ["#{first} #{last}", country, counts.fetch(id, 0), spending.fetch(id, 0), id]
      end
      add(:customer_spending, %i[customer country invoices revenue], rows.sort_by { |row| [-row[3], row[0]] }, currency: [3], model: Customer)
      add(:purchase_frequency, %i[segment customers], [[I18n.t("reports.segments.none"), @metrics[:inactive_customers]],
        [I18n.t("reports.segments.once"), counts.values.count(1)],
        [I18n.t("reports.segments.repeat"), @metrics[:repeat_customers]]], chart: :doughnut)
      add(:customer_countries, %i[country customers], people.group(:country).order(Arel.sql("COUNT(*) DESC"), :country).count.to_a, chart: :doughnut)
      # First purchase date is based on the actual earliest invoice, not customer creation.
      period = @filters.period("invoices.invoice_date")
      first_rows = first_invoices
      add(:first_purchases, %i[period customers], first_rows.group(period).order(period).distinct.count(:customer_id).to_a, chart: :line)
    end

    def music
      catalog = @filters.tracks
      sold = lines.where(track_id: catalog.select(:id))
      @metrics = {
        tracks: catalog.count, artists: catalog.joins(:album).distinct.count("albums.artist_id"),
        albums: catalog.distinct.count(:album_id), genres: catalog.distinct.count(:genre_id),
        tracks_sold: sold.sum(:quantity), item_revenue: line_total(sold),
        unsold_tracks: catalog.where.not(id: sold.select(:track_id)).count,
        average_price: catalog.average(:unit_price).to_f.round(2),
        average_duration: (catalog.average(:milliseconds).to_f / 1000).round(1)
      }
      add(:track_sales, %i[track quantity item_revenue], ranked_lines(:track, "tracks", "name", sold), currency: [2], model: Track)
      add(:artist_sales, %i[artist quantity item_revenue], ranked_lines(:artist, "artists", "name", sold), currency: [2], model: Artist)
      add(:album_sales, %i[album quantity item_revenue], ranked_lines(:album, "albums", "title", sold), currency: [2], model: Album)
      add(:genre_sales, %i[genre quantity item_revenue], ranked_lines(:genre, "genres", "name", sold), currency: [2], model: Genre)
      add(:unsold_catalog, %i[track price duration_seconds],
          catalog.where.not(id: sold.select(:track_id)).order(:name, :id)
            .pluck(:name, :unit_price, Arel.sql("ROUND(milliseconds / 1000.0, 1)"), :id), currency: [1], model: Track)
      add(:catalog_genres, %i[genre tracks], catalog.joins(:genre).group("genres.id", "genres.name").order(Arel.sql("COUNT(*) DESC"), "genres.name").count("tracks.id").map { |(id, label), count| [label, count, id] }, chart: :doughnut, model: Genre)
      add(:media_types, %i[media_type tracks], catalog.joins(:media_type).group("media_types.id", "media_types.name").order(Arel.sql("COUNT(*) DESC"), "media_types.name").count("tracks.id").map { |(id, label), count| [label, count, id] }, chart: :doughnut, model: MediaType)
      add(:playlists, %i[playlist tracks duration_seconds], PlaylistTrack.joins(:playlist, :track).where(track_id: catalog.select(:id))
        .group("playlists.id", "playlists.name").order(Arel.sql("COUNT(*) DESC"), "playlists.name")
        .pluck("playlists.name", Arel.sql("COUNT(*)"), Arel.sql("ROUND(SUM(tracks.milliseconds) / 1000.0, 1)"), "playlists.id"), model: Playlist)
    end

    def employees
      assigned = Customer.group(:support_rep_id).count
      counts = invoices.joins(:customer).group("customers.support_rep_id").count
      revenue = invoices.joins(:customer).group("customers.support_rep_id").sum(:total)
      @metrics = { employees: Employee.count, support_representatives: assigned.keys.compact.size, revenue: invoices.sum(:total) }
      rows = Employee.order(:id).pluck(:id, :first_name, :last_name, :title).map do |id, first, last, title|
        count = counts.fetch(id, 0)
        amount = revenue.fetch(id, 0)
        ["#{first} #{last}", title, assigned.fetch(id, 0), count, amount, average(amount, count), id]
      end
      add(:employee_sales, %i[employee job_title customers invoices revenue average_invoice], rows.sort_by { |row| [-row[4], row[0]] }, currency: [4, 5], model: Employee)
      managers = Employee.group(:reports_to).count
      add(:direct_reports, %i[employee employees], Employee.order(:id).pluck(:id, :first_name, :last_name)
        .map { |id, first, last| ["#{first} #{last}", managers.fetch(id, 0), id] }
        .sort_by { |row| [-row[1], row[0]] }, model: Employee)
      add(:job_titles, %i[job_title employees], Employee.group(:title).order(Arel.sql("COUNT(*) DESC"), :title).count.to_a)
    end

    def administration
      events = @filters.events
      user_count = User.count
      locked_count = User.where.not(locked_at: nil).count(&:access_locked?)
      @metrics = { users: user_count, locked_accounts: locked_count, active_accounts: user_count - locked_count,
                   roles: Role.count, permissions: Permission.count, activity: events.count,
                   demo_resets: events.where(action: "reset", resource_type: "ChinookData").count }
      period = @filters.period("audit_events.created_at")
      add(:activity_trend, %i[period activity], events.group(period).order(period).count.to_a, chart: :line)
      add(:activity_actions, %i[action activity], events.group(:action).order(Arel.sql("COUNT(*) DESC"), :action).count.to_a, chart: :doughnut)
      add(:activity_resources, %i[resource activity], events.group(:resource_type).order(Arel.sql("COUNT(*) DESC"), :resource_type).count.to_a)
      add(:user_roles, %i[role users], User.group(:role).order(:role).count.to_a, chart: :doughnut)
      add(:role_permissions, %i[role permissions], Role.order(:key).includes(:permissions).map do |role|
        [role.name, Permission::KEYS.count { |key| role.allows?(key) }, role.id]
      end, model: Role)
      user_period = @filters.period("users.created_at")
      add(:user_registrations, %i[period users], @filters.registrations.group(user_period).order(user_period).count.to_a, chart: :line)
      add(:user_activity, %i[user activity], events.left_joins(:user).group("users.id", "users.name")
        .order(Arel.sql("COUNT(*) DESC"), "users.id").count.map { |(id, name), count| [name, count, id] }, model: User)
    end

    private

    def invoices = @filters.invoices
    def lines = InvoiceLine.where(invoice_id: invoices.select(:id))

    def add(key, columns, rows, currency: [], chart: :bar, model: nil)
      ids = model ? rows.map(&:last) : []
      values = model ? rows.map { |row| row[0...-1] } : rows
      @sections << Section.new(key:, columns:, rows: values, currency:, chart:, record_model: model, record_ids: ids)
    end

    def average(total, count)
      count.zero? ? 0 : (total.to_d / count).round(2)
    end

    def line_total(relation)
      relation.sum(Arel.sql("invoice_lines.unit_price * invoice_lines.quantity")).to_d.round(2)
    end

    def sales_metrics
      count = invoices.count
      revenue = invoices.sum(:total)
      item_revenue = line_total(lines)
      customers = invoices.distinct.count(:customer_id)
      @metrics = { revenue:, invoices: count, purchasing_customers: customers, tracks_sold: lines.sum(:quantity),
                   average_invoice: average(revenue, count), average_spending: average(revenue, customers),
                   item_revenue:, revenue_difference: (revenue - item_revenue).round(2) }
    end

    def revenue_trend
      period = @filters.period("invoices.invoice_date")
      invoices.group(period).order(period).sum(:total).to_a
    end

    def country_sales
      invoices.group(:billing_country).order(Arel.sql("SUM(total) DESC"), :billing_country)
        .pluck(:billing_country, Arel.sql("COUNT(*)"), Arel.sql("ROUND(SUM(total), 2)"))
    end

    def ranked_lines(association, table, label, relation = lines)
      relation.joins(association).group("#{table}.id", "#{table}.#{label}")
        .order(Arel.sql("SUM(invoice_lines.quantity) DESC"), "#{table}.id")
        .pluck("#{table}.#{label}", QUANTITY, LINE_REVENUE, "#{table}.id")
    end
  end
end
