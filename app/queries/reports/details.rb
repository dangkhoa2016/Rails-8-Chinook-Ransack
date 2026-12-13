module Reports
  module Details
    SALES_MODELS = { track_sales: :track, artist_sales: :artist, album_sales: :album, genre_sales: :genre }.freeze

    def row_key(section, index)
      value = if section.record_model
        section.record_ids.fetch(index)
      elsif section.key == :cities
        section.rows.fetch(index).first(2)
      else
        section.rows.fetch(index).first
      end
      value.to_json
    end

    def row_detail(section, key)
      index = section.rows.each_index.find { |i| row_key(section, i) == key }
      return unless index

      row = section.rows.fetch(index)
      id = section.record_ids[index]
      detail = case section.key
      when :revenue_trend, :invoice_trend
        invoice_detail(invoices.where("#{@filters.period('invoices.invoice_date')} = ?", row.first), section.columns.last)
      when :countries, :cities
        scope = invoices.where(billing_country: row.first)
        scope = scope.where(billing_city: row[1]) if section.key == :cities
        invoice_detail(scope)
      when *SALES_MODELS.keys
        association = SALES_MODELS.fetch(section.key)
        line_detail(sold_lines.joins(association).where(association.to_s.pluralize => { id: id }))
      when :customer_spending
        invoice_detail(invoices.where(customer_id: id))
      when :purchase_frequency
        counts = invoices.group(:customer_id).count
        ids = [Customer.where.not(id: counts.keys).ids, counts.select { |_, count| count == 1 }.keys, counts.select { |_, count| count > 1 }.keys]
        customer_detail(Customer.where(id: ids.fetch(index)), :customers)
      when :customer_countries
        customer_detail(Customer.where(country: row.first), :customers)
      when :first_purchases
        customer_detail(Customer.where(id: first_invoices.where("#{@filters.period('invoices.invoice_date')} = ?", row.first).select(:customer_id)), :customers)
      when :unsold_catalog
        track_detail(@filters.tracks.where(id: id), :unsold_tracks)
      when :catalog_genres
        track_detail(@filters.tracks.where(genre_id: id))
      when :media_types
        track_detail(@filters.tracks.where(media_type_id: id))
      when :playlists
        playlist_detail(PlaylistTrack.where(playlist_id: id, track_id: @filters.tracks.select(:id)))
      when :employee_sales
        invoice_detail(invoices.where(customer_id: Customer.where(support_rep_id: id).select(:id)))
      when :direct_reports
        employee_detail(Employee.where(reports_to: id))
      when :job_titles
        employee_detail(Employee.where(title: row.first))
      when :activity_trend
        event_detail(@filters.events.where("#{@filters.period('audit_events.created_at')} = ?", row.first))
      when :activity_actions
        event_detail(@filters.events.where(action: row.first))
      when :activity_resources
        event_detail(@filters.events.where(resource_type: row.first))
      when :user_roles
        user_detail(User.where(role: row.first))
      when :role_permissions
        permission_detail(Role.find(id))
      when :user_registrations
        event_detail(@filters.registrations.where("#{@filters.period('audit_events.created_at')} = ?", row.first))
      when :user_activity
        event_detail(@filters.events.where(user_id: id))
      end
      return unless detail

      label = section.key == :cities ? row.first(2).compact.join(" · ") : row.first
      value = section.key == :unsold_catalog ? 1 : row.fetch(section.columns.index(detail.key) || section.columns.length - 1)
      [detail, label, value]
    end

    def metric_detail(key)
      case key
      when :customers
        customer_detail(Customer.all, key)
      when :purchasing_customers, :average_spending, :repeat_customers, :inactive_customers
        counts = invoices.group(:customer_id).count
        scope = case key
        when :repeat_customers then Customer.where(id: counts.select { |_, count| count > 1 }.keys)
        when :inactive_customers then Customer.where.not(id: counts.keys)
        else Customer.where(id: counts.keys)
        end
        customer_detail(scope, key)
      when :tracks_sold, :item_revenue
        line_detail(sold_lines, key)
      when :tracks, :average_price, :average_duration
        track_detail(@filters.tracks, key)
      when :unsold_tracks
        track_detail(@filters.tracks.where.not(id: sold_lines.select(:track_id)), key)
      when :artists
        detail_section(key, %i[artist], Artist.where(id: @filters.tracks.joins(:album).select("albums.artist_id")).order(:id).pluck(:name, :id), [], Artist)
      when :albums
        detail_section(key, %i[album], Album.where(id: @filters.tracks.select(:album_id)).order(:id).pluck(:title, :id), [], Album)
      when :genres
        detail_section(key, %i[genre], Genre.where(id: @filters.tracks.select(:genre_id)).order(:id).pluck(:name, :id), [], Genre)
      when :employees, :support_representatives
        scope = key == :employees ? Employee.all : Employee.where(id: Customer.select(:support_rep_id))
        employee_detail(scope, key)
      when :users, :locked_accounts, :active_accounts
        ids = User.where.not(locked_at: nil).select(&:access_locked?).map(&:id)
        scope = key == :users ? User.all : (key == :locked_accounts ? User.where(id: ids) : User.where.not(id: ids))
        user_detail(scope, key)
      when :roles
        detail_section(key, %i[role], Role.order(:id).pluck(:name, :id), [], Role)
      when :permissions
        permission_detail
      when :activity, :demo_resets
        scope = key == :activity ? @filters.events : @filters.events.where(action: "reset", resource_type: "ChinookData")
        event_detail(scope, key)
      else
        invoice_detail(invoices, key)
      end
    end

    private

    def sold_lines
      @report == :music ? lines.where(track_id: @filters.tracks.select(:id)) : lines
    end

    def invoice_detail(scope, key = :revenue)
      if %i[overview sales].include?(@report)
        totals = InvoiceLine.where(invoice_id: scope.select(:id)).group(:invoice_id).sum(Arel.sql("invoice_lines.unit_price * invoice_lines.quantity"))
        rows = scope.order(:id).map do |invoice|
          items = totals.fetch(invoice.id, 0).to_d.round(2)
          [invoice.id, invoice.invoice_date.to_date.iso8601, invoice.billing_country, invoice.total, items, (invoice.total - items).round(2), invoice.id]
        end
        detail_section(key, %i[invoice_id invoice_date country revenue item_revenue revenue_difference], rows, [3, 4, 5], Invoice)
      else
        rows = scope.order(:id).map { |invoice| [invoice.id, invoice.invoice_date.to_date.iso8601, invoice.billing_country, invoice.total, invoice.id] }
        detail_section(key, %i[invoice_id invoice_date country revenue], rows, [3], Invoice)
      end
    end

    def line_detail(scope, key = :item_revenue)
      rows = scope.order(:id).includes(:track).map { |line| [line.id, line.invoice_id, line.track.name, line.quantity, line.total_price, line.id] }
      detail_section(key, %i[line_id invoice_id track quantity item_revenue], rows, [4], InvoiceLine)
    end

    def customer_detail(scope, key)
      counts = invoices.group(:customer_id).count
      spending = invoices.group(:customer_id).sum(:total)
      rows = scope.order(:id).map { |customer| [customer.full_name, counts.fetch(customer.id, 0), spending.fetch(customer.id, 0), customer.id] }
      detail_section(key, %i[customer invoices revenue], rows, [2], Customer)
    end

    def track_detail(scope, key = :tracks)
      rows = scope.order(:id).map { |track| [track.name, track.unit_price, (track.milliseconds / 1000.0).round(1), track.id] }
      detail_section(key, %i[track price duration_seconds], rows, [1], Track)
    end

    def playlist_detail(scope)
      rows = scope.order(:id).includes(:track).map { |record| [record.track.name, (record.track.milliseconds / 1000.0).round(1), record.id] }
      detail_section(:duration_seconds, %i[track duration_seconds], rows, [], PlaylistTrack)
    end

    def employee_detail(scope, key = :employees)
      detail_section(key, %i[employee job_title], scope.order(:id).map { |employee| [employee.full_name, employee.title, employee.id] }, [], Employee)
    end

    def user_detail(scope, key = :users)
      detail_section(key, %i[user role], scope.order(:id).pluck(:name, :role, :id), [], User)
    end

    def event_detail(scope, key = :activity)
      rows = scope.recent.includes(:user).map { |event| [event.created_at.utc.iso8601, event.user&.name, event.action, event.resource_type] }
      detail_section(key, %i[timestamp user action resource], rows, [], nil)
    end

    def permission_detail(role = nil)
      keys = role ? Permission::KEYS.select { |key| role.allows?(key) } : Permission.order(:key).pluck(:key)
      detail_section(:permissions, %i[permission], keys.map { |key| [key] }, [], nil)
    end

    def detail_section(key, columns, rows, currency, model)
      Query::Section.new(key:, columns:, rows: model ? rows.map { |row| row[0...-1] } : rows, currency:, chart: nil,
                  record_model: model, record_ids: model ? rows.map(&:last) : [])
    end
  end
end
