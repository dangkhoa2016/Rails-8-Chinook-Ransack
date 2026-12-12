class HomeController < ApplicationController
  def index
    skip_authorization

    @administration_stats = { users: User.count, roles: Role.count, activity: AuditEvent.count } if current_user.admin?

    @table_stats = dashboard_models
      .map { |model| build_table_stat(model) }
      .sort_by { |stat| [-stat[:count], stat[:label]] }
    @invoice_months = Invoice.where.not(invoice_date: nil)
      .group(Arel.sql("strftime('%Y-%m', invoice_date)")).order(Arel.sql("strftime('%Y-%m', invoice_date) DESC"))
      .limit(8).sum(:total).to_a.reverse
    @top_genres = Genre.left_joins(:tracks).group("genres.id")
      .order(Arel.sql("COUNT(tracks.id) DESC"), :name).limit(6)
      .pluck("genres.name", Arel.sql("COUNT(tracks.id)"), "genres.id")
  end

  private

  def dashboard_models
    [
      Artist,
      Album,
      Customer,
      Employee,
      Genre,
      Invoice,
      InvoiceLine,
      MediaType,
      Playlist,
      PlaylistTrack,
      Track
    ]
  end

  def build_table_stat(model)
    count = model.respond_to?(:cached_count) ? model.cached_count : model.count

    {
      model: model,
      label: model.model_name.human.pluralize(I18n.locale),
      count: count
    }
  end
end
