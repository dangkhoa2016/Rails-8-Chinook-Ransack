module WorkspaceHelper
  def workspace_model_label(model)
    model.model_name.human.pluralize(I18n.locale)
  end

  def workspace_query
    request.query_parameters.except("partial_only", "export", "return_query", "utf8", "commit")
  end

  def workspace_filter_label(model, key, value, filters)
    return value.to_s if key == "q"

    label = t("workspace.filter_fields.#{key}", default: model.human_attribute_name(key.delete_suffix("[]")))
    filter = Array(filters).find { |item| item[:field_name] == key }
    options = Array(filter&.dig(:field_props, :collection)).filter_map do |option|
      [option[1].to_s, option[0]] if option.is_a?(Array)
    end.to_h
    selections = Array(value).flat_map { |item| item.to_s.split(",") }
    names = selections.filter_map { |id| options[id] }
    names.any? ? "#{label}: #{names.join(', ')}" : label
  end

  def workspace_hidden_inputs(query)
    safe_join(URI.decode_www_form(query.to_query).map { |key, value| hidden_field_tag(key, value, id: nil) })
  end

  def workspace_path(model, query = {})
    path = polymorphic_path(model)
    query.present? ? "#{path}?#{query.to_query}" : path
  end

  def workspace_locale_path(locale)
    "#{request.path}?#{request.query_parameters.merge("locale" => locale).to_query}"
  end

  def workspace_return_path(model)
    query = Rack::Utils.parse_nested_query(params[:return_query].to_s.first(4000))
    workspace_path(model, query.except("partial_only", "export", "return_query"))
  rescue Rack::QueryParser::ParameterTypeError, Rack::QueryParser::InvalidParameterError
    workspace_path(model)
  end

  def workspace_mode(default)
    params[:mode].presence_in(%w[card table]) || default
  end

  def workspace_bulk_available?(model)
    policy(model).bulk_update? || policy(model).bulk_destroy?
  end

  def workspace_record_path(record)
    return polymorphic_path(record) unless action_name == "index"

    polymorphic_path(record, return_query: workspace_query.to_query.presence)
  end

  def workspace_table_columns(model)
    columns = {
      Album => %w[title artist display_tracks_count],
      Artist => %w[name display_albums_count],
      Track => %w[name artist album genre milliseconds unit_price],
      Customer => %w[full_name company city country],
      Invoice => %w[id invoice_date customer total],
      InvoiceLine => %w[id invoice track unit_price quantity],
      Employee => %w[full_name title city country],
      Playlist => %w[name display_tracks_count],
      PlaylistTrack => %w[playlist track]
    }

    columns.fetch(model, %w[name]).select { |column| model.method_defined?(column) || model.column_names.include?(column) }
  end

  def workspace_card_columns(model)
    return %w[display_tracks_count] if [Genre, MediaType].include?(model)

    workspace_table_columns(model).drop(1).first(3)
  end

  def workspace_card_icon(column)
    {
      "artist" => "person",
      "album" => "disc",
      "genre" => "tag",
      "track" => "music-note-beamed",
      "playlist" => "collection",
      "display_albums_count" => "disc",
      "display_tracks_count" => "music-note-list",
      "company" => "building",
      "city" => "geo-alt",
      "country" => "globe",
      "title" => "briefcase",
      "invoice_date" => "calendar-event",
      "customer" => "person",
      "invoice" => "hash",
      "total" => "cash",
      "unit_price" => "cash",
      "milliseconds" => "clock"
    }.fetch(column)
  end

  def workspace_sort_key(column)
    key = column.delete_prefix("display_")
    key if sortable_columns.include?(key)
  end

  def workspace_value(record, column)
    value = record.public_send(column)
    case value
    when ActiveSupport::TimeWithZone then l(value.to_date, format: :short)
    when ApplicationRecord then link_to(value.to_s, value)
    when Time, Date then l(value.to_date, format: :short)
    when NilClass then "—"
    else
      case column
      when "total", "unit_price" then number_to_currency(value, unit: "$", precision: 2)
      when "milliseconds" then "%d:%02d" % (value.to_i / 1000).divmod(60)
      else value
      end
    end
  end
end
